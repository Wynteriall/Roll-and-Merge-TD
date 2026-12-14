--!strict
-- Server-authoritative Sky-Carrier Lobby world lifecycle & spawn orientation service.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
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
local LobbyWorldSelection =
	require("@game/ReplicatedStorage/Shared/Modules/Lobby/LobbyWorldSelection")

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

local function getSpawnCFrame(): CFrame
	local spawnMod = LobbyLayoutConfig.getModuleById("hq_spawn")
	local x = if spawnMod ~= nil then spawnMod.pos.x else 0
	local y = if spawnMod ~= nil then spawnMod.pos.y else 8
	local z = if spawnMod ~= nil then spawnMod.pos.z else 76
	return CFrame.lookAt(Vector3.new(x, y + 3.5, z), Vector3.new(x, y + 3.5, 0))
end

local function isPlayerInLobby(player: Player): boolean
	if sessionService == nil or type(sessionService.isPlayerInLobby) ~= "function" then
		return true
	end
	return sessionService.isPlayerInLobby(player) == true
end

function LobbyService.spawnPlayerAtHQ(player: Player): ()
	local character = player.Character
	if character == nil then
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
	end

	character:PivotTo(getSpawnCFrame())
end

local function onCharacterAdded(player: Player, character: Model): ()
	if not isPlayerInLobby(player) then
		return
	end
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		task.defer(function()
			if character.Parent ~= nil and isPlayerInLobby(player) then
				character:PivotTo(getSpawnCFrame())
			end
		end)
	end
end

local function onPlayerRemoving(player: Player): ()
	local trove = playerTroves[player]
	if trove ~= nil then
		trove:Clean()
		playerTroves[player] = nil
	end
end

local function onPlayerAdded(player: Player): ()
	onPlayerRemoving(player)
	local pTrove = serviceTrove:Extend()
	playerTroves[player] = pTrove
	pTrove:Connect(player.CharacterAdded, function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character ~= nil then
		onCharacterAdded(player, player.Character)
	end
end

local function buildWorld(): boolean
	local saved = LobbyWorldSelection.findSaved(Workspace, generatedWorld)
	if generatedWorld ~= nil then
		serviceTrove:Remove(generatedWorld)
		generatedWorld = nil
	end

	if saved then
		worldRoot = saved
	else
		local generated = LobbyWorldBuilder.buildServerWorld()
		serviceTrove:Add(generated)
		generatedWorld = generated
		worldRoot = generated
		generated.Parent = Workspace
	end
	LobbyWorldBuilder.applyTwilightLighting(Lighting)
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
	for _, inst in ipairs(CollectionService:GetTagged(LobbyInteractionCatalog.TAG_LAUNCH_PAD)) do
		local idAttr = inst:GetAttribute("LaunchPadId")
		if type(idAttr) == "string" then
			table.insert(padIds, idAttr)
		end
	end
	table.sort(padIds)

	local stationIds: { string } = {}
	for _, inst in ipairs(CollectionService:GetTagged(LobbyInteractionCatalog.TAG_STATION_PROMPT)) do
		local idAttr = inst:GetAttribute("StationId")
		if type(idAttr) == "string" then
			table.insert(stationIds, idAttr)
		end
	end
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
	buildWorld()
	started = true

	serviceTrove:Connect(Players.PlayerAdded, onPlayerAdded)
	serviceTrove:Connect(Players.PlayerRemoving, onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function LobbyService.Destroy(): ()
	serviceTrove:Clean()
	table.clear(playerTroves)
	launchSignal:DisconnectAll()
	worldRoot = nil
	generatedWorld = nil
	started = false
end

return LobbyService
