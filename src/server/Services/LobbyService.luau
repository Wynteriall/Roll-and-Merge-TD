--!strict
-- Server-authoritative Sky-Carrier Lobby world lifecycle & spawn orientation service.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")
local LobbyWorldBuilder = require("@game/ReplicatedStorage/Shared/Modules/LobbyWorldBuilder")

export type LaunchCallback = (player: Player, padId: string) -> ()

local LobbyService = {}

local serviceTrove = Trove.new()
local initialized = false
local started = false
local worldFolder: Folder? = nil
local launchCallbacks: { LaunchCallback } = {}

local function getSpawnCFrame(): CFrame
	local spawnMod = LobbyLayoutConfig.getModuleById("hq_spawn")
	local x = if spawnMod ~= nil then spawnMod.pos.x else 0
	local y = if spawnMod ~= nil then spawnMod.pos.y else 8
	local z = if spawnMod ~= nil then spawnMod.pos.z else 76
	return CFrame.lookAt(Vector3.new(x, y + 3.5, z), Vector3.new(x, y + 3.5, 0))
end

local function onCharacterAdded(character: Model): ()
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart ~= nil and rootPart:IsA("BasePart") then
		task.defer(function()
			if character.Parent ~= nil then
				character:PivotTo(getSpawnCFrame())
			end
		end)
	end
end

local function onPlayerAdded(player: Player): ()
	serviceTrove:Connect(player.CharacterAdded, onCharacterAdded)
	if player.Character ~= nil then
		onCharacterAdded(player.Character)
	end
end

local function buildWorld(): Folder
	worldFolder = LobbyWorldBuilder.buildServerWorld(Workspace, Lighting, serviceTrove)
	return worldFolder :: Folder
end

function LobbyService.registerLaunchCallback(callback: LaunchCallback): () -> ()
	table.insert(launchCallbacks, callback)
	return function()
		local idx = table.find(launchCallbacks, callback)
		if idx ~= nil then
			table.remove(launchCallbacks, idx)
		end
	end
end

function LobbyService.notifyLaunchStub(player: Player, padId: string): boolean
	if LobbyInteractionCatalog.getLaunchPad(padId) == nil then
		return false
	end
	for _, cb in ipairs(launchCallbacks) do
		cb(player, padId)
	end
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

function LobbyService.Init(_registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("LobbyService")

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("LobbyService", {
			getSummary = function()
				local modulesFolder = if worldFolder ~= nil
					then worldFolder:FindFirstChild(LobbyWorldBuilder.MODULES_FOLDER_NAME)
					else nil
				return {
					started = started,
					worldExists = worldFolder ~= nil and worldFolder.Parent ~= nil,
					moduleCount = if modulesFolder ~= nil then #modulesFolder:GetChildren() else 0,
				}
			end,
			getInteractableSummary = function()
				return LobbyService.getInteractableSummary()
			end,
			rebuildWorld = function()
				buildWorld()
				return true
			end,
			rebuildGreybox = function()
				buildWorld()
				return true
			end,
		})
	end
end

function LobbyService.Start(): ()
	if started then
		return
	end
	started = true

	buildWorld()

	serviceTrove:Connect(Players.PlayerAdded, onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function LobbyService.Destroy(): ()
	serviceTrove:Clean()
	table.clear(launchCallbacks)
	worldFolder = nil
	started = false
end

return LobbyService
