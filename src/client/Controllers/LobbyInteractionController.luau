--!strict
-- Bind only the interaction references published for the validated HQ.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local PAD_POLL_INTERVAL_SEC = 0.1
local READY_HIGHLIGHT_COLOR = LobbyBuildKit.hexColor3(LobbyInteractionCatalog.READY_HIGHLIGHT_HEX)

local LobbyInteractionController = {}

local stateAtom = Charm.atom(LobbyInteractionCatalog.createInitialView())
LobbyInteractionController.stateAtom = stateAtom

local controllerTrove = Trove.new()
local initialized = false
local started = false

local padParts: { [string]: BasePart } = {}
local padVisualsById: { [string]: { [BasePart]: Color3 } } = {}
local prompts: { [string]: ProximityPrompt } = {}
local bindings: { [ObjectValue]: any } = {}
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
	for part, baseColor in entries do
		if part.Parent ~= nil then
			part.Color = if isReady then READY_HIGHLIGHT_COLOR else baseColor
		end
	end
end

local function trackBinding(inst: Instance): ()
	local folder = inst.Parent
	if
		not inst:IsA("ObjectValue")
		or bindings[inst]
		or not folder
		or folder.Parent ~= ReplicatedStorage
		or folder.Name ~= LobbyInteractionCatalog.BINDINGS_FOLDER_NAME
	then
		return
	end
	local id = inst.Name
	local trove = controllerTrove:Extend()
	bindings[inst] = trove
	local target = trove:Extend()

	-- ObjectValue.Value can arrive later and change as the target streams in or out.
	local function refresh()
		target:Clean()
		local item = inst.Value
		if not item then
			return
		end
		if item:IsA("ProximityPrompt") then
			if
				prompts[id]
				or item:GetAttribute("StationId") ~= id
				or not item:HasTag(LobbyInteractionCatalog.TAG_STATION_PROMPT)
			then
				warn("Invalid or duplicate lobby prompt binding for " .. id)
				return
			end
			prompts[id] = item
			target:Connect(item.Triggered, function()
				if prompts[id] == item and not SessionController.isMatchMode() then
					LobbyInteractionController.openStation(id)
				end
			end)
			target:Add(function()
				if prompts[id] == item then
					prompts[id] = nil
				end
			end)
		elseif not item:IsA("BasePart") or item:GetAttribute("LaunchPadId") ~= id then
			warn("Invalid lobby pad binding for " .. id)
		elseif item:HasTag(LobbyInteractionCatalog.TAG_LAUNCH_PAD) then
			if padParts[id] then
				warn("Duplicate lobby pad binding for " .. id)
				return
			end
			padParts[id] = item
			target:Add(function()
				if padParts[id] == item then
					padParts[id] = nil
				end
			end)
		elseif item:HasTag(LobbyInteractionCatalog.TAG_LAUNCH_PAD_VISUAL) then
			local pieces = padVisualsById[id] or {}
			padVisualsById[id] = pieces
			local hex = item:GetAttribute("BaseColorHex")
			local base = if type(hex) == "string" then LobbyBuildKit.hexColor3(hex) else item.Color
			pieces[item] = base
			if activePadIdCached == id then
				item.Color = READY_HIGHLIGHT_COLOR
			end
			target:Add(function()
				pieces[item] = nil
				if
					item.Parent
					and activePadIdCached == id
					and item.Color == READY_HIGHLIGHT_COLOR
				then
					item.Color = base
				end
			end)
		end
	end
	trove:Connect(inst:GetPropertyChangedSignal("Value"), refresh)
	refresh()
end

local function untrackBinding(inst: Instance): ()
	if inst:IsA("ObjectValue") and bindings[inst] then
		controllerTrove:Remove(bindings[inst])
		bindings[inst] = nil
	end
end

local function findOccupiedPadId(worldPos: Vector3): string?
	for id, pad in padParts do
		if pad.Parent and LobbyInteractionCatalog.containsPoint(pad.CFrame, pad.Size, worldPos) then
			return id
		end
	end
	return nil
end

local function setOccupiedPad(detectedPadId: string?): ()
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

local function updatePadOccupancy(): ()
	local localPlayer = Players.LocalPlayer
	local character = if localPlayer ~= nil then localPlayer.Character else nil
	local rootPart = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	local detectedPadId: string? = nil
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		detectedPadId = findOccupiedPadId(rootPart.Position)
	end
	setOccupiedPad(detectedPadId)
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
	if SessionController.isMatchMode() then
		return
	end
	updatePadOccupancy()
	local current = stateAtom()
	local targetPadId = current.activePadId
	if
		not targetPadId
		or (padIdOverride and padIdOverride ~= targetPadId)
		or current.padStatus ~= "Ready"
	then
		return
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
	local padCount = 0
	for _ in padParts do
		padCount += 1
	end
	for _ in prompts do
		promptCount += 1
	end
	local view = stateAtom()
	return {
		started = started,
		activeStationId = view.activeStationId,
		activePadId = view.activePadId,
		padStatus = view.padStatus,
		lastStubMessage = view.lastStubMessage,
		cachedPadCount = padCount,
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
				if entries then
					for part in entries do
						return part.Color
					end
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

	local tag = LobbyInteractionCatalog.TAG_BINDING
	controllerTrove:Connect(CollectionService:GetInstanceAddedSignal(tag), trackBinding)
	controllerTrove:Connect(CollectionService:GetInstanceRemovedSignal(tag), untrackBinding)
	for _, inst in CollectionService:GetTagged(tag) do
		trackBinding(inst)
	end

	controllerTrove:Add(
		Charm.subscribe(
			SessionController.sessionAtom,
			function(session: SessionController.ClientSessionView)
				if session.mode == "Match" then
					LobbyInteractionController.closeStation()
					setOccupiedPad(nil)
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
	table.clear(prompts)
	table.clear(bindings)
	launchPadSignal:DisconnectAll()
	stationSignal:DisconnectAll()
	activePadIdCached = nil
	pollAccum = 0
	stateAtom(LobbyInteractionCatalog.createInitialView())
	started = false
end

return LobbyInteractionController
