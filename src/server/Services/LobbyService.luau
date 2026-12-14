--!strict
-- Server-authoritative Sky-Carrier Lobby world lifecycle & spawn orientation service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LemonSignal = require("@game/ReplicatedStorage/Packages/LemonSignal")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")
local LobbyWorldBuilder = require("@game/ReplicatedStorage/Shared/Modules/LobbyWorldBuilder")
local LobbyWorldSelection = require("../LobbyWorldSelection")

export type LaunchCallback = (player: Player, padId: string) -> ()

local LobbyService = {}

local serviceTrove = Trove.new()
local playerTroves: { [Player]: any } = {}
local initialized = false
local started = false
local worldRoot: Instance? = nil
local generatedWorld: Folder? = nil
local sessionService: any = nil
local launchSignal = LemonSignal.new()

local anchors: LobbyWorldSelection.Anchors? = nil
local bindingTrove = Trove.new()

-- Replicate references only after validating the whole ship. Never edit borrowed instances.
local function publishBindings(index: LobbyWorldSelection.Anchors): ()
	bindingTrove:Clean()
	local folder = Instance.new("Folder")
	folder.Name = LobbyInteractionCatalog.BINDINGS_FOLDER_NAME
	bindingTrove:Add(folder)
	local function bind(id: string, target: Instance)
		local reference = Instance.new("ObjectValue")
		reference.Name = id
		reference.Value = target
		reference:AddTag(LobbyInteractionCatalog.TAG_BINDING)
		reference.Parent = folder
	end
	for id, trigger in index.pads do
		bind(id, trigger)
		for _, piece in index.visuals[id] do
			bind(id, piece)
		end
	end
	for id, prompt in index.prompts do
		bind(id, prompt)
	end
	folder.Parent = ReplicatedStorage
end

function LobbyService.isPlayerOnPad(player: Player, padId: string): boolean
	local pad = if anchors then anchors.pads[padId] else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return pad ~= nil
		and pad:IsDescendantOf(Workspace)
		and root ~= nil
		and root:IsA("BasePart")
		and LobbyInteractionCatalog.containsPoint(pad.CFrame, pad.Size, root.Position)
end

local function isPlayerInLobby(player: Player): boolean
	if sessionService == nil or type(sessionService.isPlayerInLobby) ~= "function" then
		return true
	end
	return sessionService.isPlayerInLobby(player) == true
end

function LobbyService.spawnPlayerAtHQ(player: Player): ()
	local character = player.Character
	local index = anchors
	if character == nil or not index or not index.spawn:IsDescendantOf(Workspace) then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.WalkSpeed = 16
		humanoid.JumpPower = 50
		humanoid.AutoRotate = true
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		rootPart.Anchored = false
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
	end

	local clearance = if humanoid
			and rootPart
			and rootPart:IsA("BasePart")
		then math.max(3.5, humanoid.HipHeight + rootPart.Size.Y / 2)
		else 3.5
	character:PivotTo(LobbyWorldSelection.arrivalFrame(index.spawn, clearance))
end

local function onCharacterAdded(player: Player, character: Model): ()
	if not isPlayerInLobby(player) then
		return
	end
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		task.defer(function()
			if
				character.Parent ~= nil
				and player.Character == character
				and isPlayerInLobby(player)
			then
				LobbyService.spawnPlayerAtHQ(player)
			end
		end)
	end
end

local function onPlayerRemoving(player: Player): ()
	local trove = playerTroves[player]
	if trove ~= nil then
		serviceTrove:Remove(trove)
		playerTroves[player] = nil
	end
end

local function onPlayerAdded(player: Player): ()
	onPlayerRemoving(player)
	local pTrove = serviceTrove:Extend()
	playerTroves[player] = pTrove
	if anchors then
		local previous = player.RespawnLocation
		player.RespawnLocation = anchors.spawn
		pTrove:Add(function()
			if anchors and player.RespawnLocation == anchors.spawn then
				player.RespawnLocation = previous
			end
		end)
	end
	pTrove:Connect(player.CharacterAdded, function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character ~= nil then
		onCharacterAdded(player, player.Character)
	end
end

local function buildWorld(): boolean
	local saved = LobbyWorldSelection.findSaved(Workspace, LobbyLayoutConfig, generatedWorld)
	local root = saved or LobbyWorldBuilder.buildServerWorld()
	local index =
		LobbyWorldSelection.resolveInteractions(root, LobbyLayoutConfig, LobbyInteractionCatalog)
	if generatedWorld ~= nil then
		serviceTrove:Remove(generatedWorld)
		generatedWorld = nil
	end

	if root:IsA("Folder") and not saved then
		serviceTrove:Add(root)
		generatedWorld = root
		root.Parent = Workspace
	end
	worldRoot = root
	anchors = index
	publishBindings(index)
	for player in playerTroves do
		player.RespawnLocation = index.spawn
	end
	return true
end

function LobbyService.registerLaunchCallback(callback: LaunchCallback): () -> ()
	local conn = launchSignal:Connect(callback)
	return function()
		conn:Disconnect()
	end
end

function LobbyService.notifyLaunchStub(player: Player, padId: string): boolean
	if LobbyInteractionCatalog.getLaunchPad(padId) == nil then
		return false
	end
	launchSignal:Fire(player, padId)
	return true
end

function LobbyService.getInteractableSummary(): {
	launchPadCount: number,
	stationPromptCount: number,
	padIds: { string },
	stationIds: { string },
}
	local padIds: { string } = {}
	local stationIds: { string } = {}
	if anchors then
		for id in anchors.pads do
			table.insert(padIds, id)
		end
		for id in anchors.prompts do
			table.insert(stationIds, id)
		end
	end
	table.sort(padIds)
	table.sort(stationIds)

	return {
		launchPadCount = #padIds,
		stationPromptCount = #stationIds,
		padIds = padIds,
		stationIds = stationIds,
	}
end

function LobbyService.Init(registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("LobbyService")
	sessionService = registry.SessionService

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("LobbyService", {
			getSummary = function()
				local modulesFolder = if worldRoot ~= nil
					then worldRoot:FindFirstChild(LobbyWorldBuilder.MODULES_FOLDER_NAME)
					else nil
				return {
					started = started,
					worldExists = worldRoot ~= nil and worldRoot.Parent ~= nil,
					moduleCount = if modulesFolder ~= nil then #modulesFolder:GetChildren() else 0,
				}
			end,
			getInteractableSummary = function()
				return LobbyService.getInteractableSummary()
			end,
			rebuildWorld = buildWorld,
			rebuildGreybox = buildWorld,
		})
	end
end

function LobbyService.Start(): ()
	if started then
		return
	end
	assert(
		not ReplicatedStorage:FindFirstChild(LobbyInteractionCatalog.BINDINGS_FOLDER_NAME),
		"Remove the conflicting LobbyBindings folder before starting HQ"
	)
	buildWorld()
	started = true

	serviceTrove:Connect(Players.PlayerAdded, onPlayerAdded)
	serviceTrove:Connect(Players.PlayerRemoving, onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function LobbyService.Destroy(): ()
	bindingTrove:Clean()
	serviceTrove:Clean()
	anchors = nil
	table.clear(playerTroves)
	launchSignal:DisconnectAll()
	worldRoot = nil
	generatedWorld = nil
	started = false
end

return LobbyService
