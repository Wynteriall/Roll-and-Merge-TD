--!strict
-- Client-side Sky-Carrier Lobby interaction controller:
-- discovers walk-on launch pads and walk-up ProximityPrompts via CollectionService,
-- drives visual ready feedback, exposes stub matchmaking/station callbacks, and owns a Charm atom.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local LemonSignal = require("@game/ReplicatedStorage/Packages/LemonSignal")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local LobbyBuildKit = require("@game/ReplicatedStorage/Shared/Modules/Lobby/LobbyBuildKit")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")

local SessionController = require("./SessionController")

export type LobbyInteractionView = LobbyInteractionCatalog.LobbyInteractionView
export type LaunchPadEventKind = "enter" | "leave" | "launch"
export type LaunchPadCallback = (padId: string, event: LaunchPadEventKind) -> ()
export type StationCallback = (stationId: string, actionLabel: string?) -> ()

type PadVisualEntry = {
	part: BasePart,
	baseColor: Color3,
}

local PAD_POLL_INTERVAL_SEC = 0.1
local READY_HIGHLIGHT_COLOR = LobbyBuildKit.hexColor3(LobbyInteractionCatalog.READY_HIGHLIGHT_HEX)

local LobbyInteractionController = {}

local stateAtom = Charm.atom(LobbyInteractionCatalog.createInitialView())
LobbyInteractionController.stateAtom = stateAtom

local controllerTrove = Trove.new()
local initialized = false
local started = false

local padParts: { BasePart } = {}
local padVisualsById: { [string]: { PadVisualEntry } } = {}
local promptTroves: { [ProximityPrompt]: any } = {}
local launchPadSignal: LemonSignal.Signal<string, LaunchPadEventKind> = LemonSignal.new() :: any
local stationSignal: LemonSignal.Signal<string, string?> = LemonSignal.new() :: any
local activePadIdCached: string? = nil
local pollAccum = 0

local function fireLaunchCallbacks(padId: string, event: LaunchPadEventKind): ()
	launchPadSignal:Fire(padId, event)
end

local function fireStationCallbacks(stationId: string, actionLabel: string?): ()
	stationSignal:Fire(stationId, actionLabel)
end

local function setPadVisualReady(padId: string, isReady: boolean): ()
	local entries = padVisualsById[padId]
	if entries == nil then
		return
	end
	for _, entry in ipairs(entries) do
		if entry.part.Parent ~= nil then
			entry.part.Color = if isReady then READY_HIGHLIGHT_COLOR else entry.baseColor
		end
	end
end

local function trackLaunchPad(inst: Instance): ()
	if not inst:IsA("BasePart") then
		return
	end
	if table.find(padParts, inst) == nil then
		table.insert(padParts, inst)
	end
end

local function untrackLaunchPad(inst: Instance): ()
	if not inst:IsA("BasePart") then
		return
	end
	local idx = table.find(padParts, inst)
	if idx ~= nil then
		table.remove(padParts, idx)
	end
end

local function trackLaunchPadVisual(inst: Instance): ()
	if not inst:IsA("BasePart") then
		return
	end
	local padId = inst:GetAttribute("LaunchPadId")
	if type(padId) ~= "string" or padId == "" then
		return
	end
	local list = padVisualsById[padId]
	if list == nil then
		list = {}
		padVisualsById[padId] = list
	end
	for _, existing in ipairs(list) do
		if existing.part == inst then
			return
		end
	end
	local baseHex = inst:GetAttribute("BaseColorHex")
	local baseColor = if type(baseHex) == "string" and #baseHex > 0
		then LobbyBuildKit.hexColor3(baseHex)
		else inst.Color
	table.insert(list, {
		part = inst,
		baseColor = baseColor,
	})
	if activePadIdCached == padId then
		inst.Color = READY_HIGHLIGHT_COLOR
	end
end

local function untrackLaunchPadVisual(inst: Instance): ()
	if not inst:IsA("BasePart") then
		return
	end
	for _, list in pairs(padVisualsById) do
		for idx = #list, 1, -1 do
			if list[idx].part == inst then
				table.remove(list, idx)
			end
		end
	end
end

local function trackStationPrompt(inst: Instance): ()
	if not inst:IsA("ProximityPrompt") then
		return
	end
	if promptTroves[inst] ~= nil then
		return
	end
	local stationIdAttr = inst:GetAttribute("StationId")
	if type(stationIdAttr) ~= "string" or stationIdAttr == "" then
		return
	end
	local stationId = stationIdAttr
	local subTrove = controllerTrove:Extend()
	promptTroves[inst] = subTrove
	subTrove:Connect(inst.Triggered, function()
		LobbyInteractionController.openStation(stationId)
	end)
end

local function untrackStationPrompt(inst: Instance): ()
	if not inst:IsA("ProximityPrompt") then
		return
	end
	local subTrove = promptTroves[inst]
	if subTrove ~= nil then
		promptTroves[inst] = nil
		subTrove:Destroy()
	end
end

local function findOccupiedPadId(worldPos: Vector3): string?
	for i = 1, #padParts do
		local pad = padParts[i]
		if pad.Parent ~= nil then
			local rel = pad.CFrame:PointToObjectSpace(worldPos)
			local half = pad.Size * 0.5
			if
				math.abs(rel.X) <= half.X
				and math.abs(rel.Y) <= half.Y
				and math.abs(rel.Z) <= half.Z
			then
				local padId = pad:GetAttribute("LaunchPadId")
				if type(padId) == "string" and padId ~= "" then
					return padId
				end
			end
		end
	end
	return nil
end

local function updatePadOccupancy(): ()
	local localPlayer = Players.LocalPlayer
	local character = if localPlayer ~= nil then localPlayer.Character else nil
	local rootPart = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	local detectedPadId: string? = nil
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		detectedPadId = findOccupiedPadId(rootPart.Position)
	end

	if detectedPadId == activePadIdCached then
		return
	end

	local prevPadId = activePadIdCached
	activePadIdCached = detectedPadId

	if prevPadId ~= nil then
		setPadVisualReady(prevPadId, false)
		stateAtom(LobbyInteractionCatalog.leaveLaunchPad(stateAtom(), prevPadId))
		fireLaunchCallbacks(prevPadId, "leave")
	end

	if detectedPadId ~= nil then
		setPadVisualReady(detectedPadId, true)
		stateAtom(LobbyInteractionCatalog.enterLaunchPad(stateAtom(), detectedPadId))
		fireLaunchCallbacks(detectedPadId, "enter")
	end
end

function LobbyInteractionController.openStation(stationId: string): ()
	local prev = stateAtom()
	local nextView = LobbyInteractionCatalog.openStation(prev, stationId)
	if nextView ~= prev then
		stateAtom(nextView)
		fireStationCallbacks(stationId, nil)
	end
end

function LobbyInteractionController.toggleStation(stationId: string): ()
	local prev = stateAtom()
	local nextView = LobbyInteractionCatalog.toggleStation(prev, stationId)
	if nextView ~= prev then
		stateAtom(nextView)
		if nextView.activeStationId ~= nil then
			fireStationCallbacks(nextView.activeStationId, nil)
		end
	end
end

function LobbyInteractionController.closeStation(): ()
	local prev = stateAtom()
	local nextView = LobbyInteractionCatalog.closeStation(prev)
	if nextView ~= prev then
		stateAtom(nextView)
	end
end

function LobbyInteractionController.triggerStationAction(stationId: string, actionLabel: string): ()
	local prev = stateAtom()
	local nextView = LobbyInteractionCatalog.triggerStationAction(prev, stationId, actionLabel)
	if nextView ~= prev then
		stateAtom(nextView)
		fireStationCallbacks(stationId, actionLabel)
	end
end

function LobbyInteractionController.triggerLaunchStub(padIdOverride: string?): ()
	local current = stateAtom()
	local targetPadId = padIdOverride or current.activePadId
	if targetPadId == nil then
		return
	end
	if padIdOverride ~= nil and activePadIdCached ~= targetPadId then
		if activePadIdCached ~= nil then
			setPadVisualReady(activePadIdCached, false)
		end
		activePadIdCached = targetPadId
		setPadVisualReady(targetPadId, true)
	end
	if current.activePadId ~= targetPadId then
		current = LobbyInteractionCatalog.enterLaunchPad(current, targetPadId)
	end
	local nextView = LobbyInteractionCatalog.triggerLaunchStub(current)
	stateAtom(nextView)
	fireLaunchCallbacks(targetPadId, "launch")
	SessionController.requestLaunch(targetPadId)
end

function LobbyInteractionController.registerLaunchPadCallback(cb: LaunchPadCallback): () -> ()
	local conn = launchPadSignal:Connect(cb)
	return function()
		conn:Disconnect()
	end
end

function LobbyInteractionController.registerStationCallback(cb: StationCallback): () -> ()
	local conn = stationSignal:Connect(cb)
	return function()
		conn:Disconnect()
	end
end

function LobbyInteractionController.getSummary(): {
	started: boolean,
	activeStationId: string?,
	activePadId: string?,
	padStatus: string,
	lastStubMessage: string?,
	cachedPadCount: number,
	cachedPromptCount: number,
}
	local promptCount = 0
	for _ in pairs(promptTroves) do
		promptCount += 1
	end
	local view = stateAtom()
	return {
		started = started,
		activeStationId = view.activeStationId,
		activePadId = view.activePadId,
		padStatus = view.padStatus,
		lastStubMessage = view.lastStubMessage,
		cachedPadCount = #padParts,
		cachedPromptCount = promptCount,
	}
end

function LobbyInteractionController.Init(_registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("LobbyInteractionController")

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("LobbyInteractionController", {
			getSummary = LobbyInteractionController.getSummary,
			openStation = LobbyInteractionController.openStation,
			toggleStation = LobbyInteractionController.toggleStation,
			closeStation = LobbyInteractionController.closeStation,
			triggerStationAction = LobbyInteractionController.triggerStationAction,
			triggerLaunchStub = LobbyInteractionController.triggerLaunchStub,
			getVisualRingColor = function(padId: string): Color3?
				local entries = padVisualsById[padId]
				if entries ~= nil and #entries > 0 then
					return entries[1].part.Color
				end
				return nil
			end,
		})
	end
end

function LobbyInteractionController.Start(): ()
	if started then
		return
	end
	started = true

	local padTag = LobbyInteractionCatalog.TAG_LAUNCH_PAD
	for _, inst in ipairs(CollectionService:GetTagged(padTag)) do
		trackLaunchPad(inst)
	end
	controllerTrove:Connect(CollectionService:GetInstanceAddedSignal(padTag), trackLaunchPad)
	controllerTrove:Connect(CollectionService:GetInstanceRemovedSignal(padTag), untrackLaunchPad)

	local visualTag = LobbyInteractionCatalog.TAG_LAUNCH_PAD_VISUAL
	for _, inst in ipairs(CollectionService:GetTagged(visualTag)) do
		trackLaunchPadVisual(inst)
	end
	controllerTrove:Connect(
		CollectionService:GetInstanceAddedSignal(visualTag),
		trackLaunchPadVisual
	)
	controllerTrove:Connect(
		CollectionService:GetInstanceRemovedSignal(visualTag),
		untrackLaunchPadVisual
	)

	local promptTag = LobbyInteractionCatalog.TAG_STATION_PROMPT
	for _, inst in ipairs(CollectionService:GetTagged(promptTag)) do
		trackStationPrompt(inst)
	end
	controllerTrove:Connect(CollectionService:GetInstanceAddedSignal(promptTag), trackStationPrompt)
	controllerTrove:Connect(
		CollectionService:GetInstanceRemovedSignal(promptTag),
		untrackStationPrompt
	)

	controllerTrove:Add(
		Charm.subscribe(
			SessionController.sessionAtom,
			function(session: SessionController.ClientSessionView)
				if session.mode == "Match" then
					LobbyInteractionController.closeStation()
					if activePadIdCached ~= nil then
						local prevPad = activePadIdCached
						activePadIdCached = nil
						setPadVisualReady(prevPad, false)
						stateAtom(LobbyInteractionCatalog.leaveLaunchPad(stateAtom(), prevPad))
					end
					return
				end

				if session.lastMessage ~= nil and session.lastMessage ~= "" then
					local prev = stateAtom()
					local nextStatus = if prev.padStatus == "Queued"
						then (if prev.activePadId ~= nil then "Ready" else "Idle")
						else prev.padStatus
					stateAtom(table.freeze({
						activeStationId = prev.activeStationId,
						activePadId = prev.activePadId,
						padStatus = nextStatus :: LobbyInteractionCatalog.PadReadyStatus,
						lastStubMessage = session.lastMessage,
					}))
				end
			end
		)
	)

	pollAccum = 0
	controllerTrove:Connect(
		RunService.Heartbeat,
		PerfMonitor.wrapDt("LobbyPadOverlap", function(dt: number)
			if SessionController.sessionAtom().mode ~= "Lobby" then
				return
			end
			pollAccum += dt
			if pollAccum < PAD_POLL_INTERVAL_SEC then
				return
			end
			pollAccum = 0
			updatePadOccupancy()
		end)
	)
end

function LobbyInteractionController.Destroy(): ()
	if activePadIdCached ~= nil then
		setPadVisualReady(activePadIdCached, false)
	end
	controllerTrove:Clean()
	table.clear(padParts)
	table.clear(padVisualsById)
	table.clear(promptTroves)
	launchPadSignal:DisconnectAll()
	stationSignal:DisconnectAll()
	activePadIdCached = nil
	pollAccum = 0
	stateAtom(LobbyInteractionCatalog.createInitialView())
	started = false
end

return LobbyInteractionController
