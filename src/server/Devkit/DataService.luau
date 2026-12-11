--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ProfileStore = require("@game/ServerScriptService/ServerPackages/ProfileStore")
local LemonSignal = require("@game/ReplicatedStorage/Packages/LemonSignal")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")

export type DataStoreConfig = {
	storeName: string,
	template: { [string]: any },
	useLiveInStudio: boolean?,
	migrate: ((raw: any) -> ({ [string]: any }, boolean))?,
	createFreshData: (() -> { [string]: any })?,
}

local DataService = {}

DataService.onProfileLoaded = LemonSignal.new()

local serviceTrove = Trove.new()
local initialized = false
local started = false
local usingMock = false

local config: DataStoreConfig = {
	storeName = "PlayerData_v1",
	template = {
		Version = 1,
	},
	useLiveInStudio = false,
	migrate = nil,
	createFreshData = nil,
}

local activeStore: any = nil
local profilesByPlayer: { [Player]: any } = {}

local function getStore(): any
	if activeStore then
		return activeStore
	end
	local baseStore = ProfileStore.New(config.storeName, config.template)
	if RunService:IsStudio() and not config.useLiveInStudio then
		usingMock = true
		activeStore = baseStore.Mock
	else
		usingMock = false
		activeStore = baseStore
	end
	return activeStore
end

local function loadPlayerProfile(player: Player): ()
	if profilesByPlayer[player] then
		return
	end
	local store = getStore()
	local profileKey = "Player_" .. tostring(player.UserId)
	local profile = store:StartSessionAsync(profileKey, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if not profile then
		if player.Parent == Players then
			player:Kick("Failed to load player data. Please rejoin.")
		end
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	if config.migrate ~= nil then
		local migratedData = config.migrate(profile.Data)
		if type(migratedData) == "table" then
			profile.Data = migratedData
		end
	end
	profile.OnSessionEnd:Connect(function()
		profilesByPlayer[player] = nil
		if player.Parent == Players then
			player:Kick("Data session ended on another server.")
		end
	end)

	if player.Parent == Players then
		profilesByPlayer[player] = profile
		DataService.onProfileLoaded:Fire(player, profile.Data)
	else
		profile:EndSession()
	end
end

local function releasePlayerProfile(player: Player): ()
	local profile = profilesByPlayer[player]
	if profile then
		profilesByPlayer[player] = nil
		profile:EndSession()
	end
end

function DataService.configure(nextConfig: DataStoreConfig): ()
	if activeStore then
		warn("[DataService] configure() called after store creation; ignoring")
		return
	end
	config = nextConfig
end

function DataService.getStoreName(): string
	return config.storeName
end

function DataService.isUsingMock(): boolean
	return usingMock
end

function DataService.getProfile(player: Player): any?
	return profilesByPlayer[player]
end

function DataService.getData(player: Player): { [string]: any }?
	local profile = profilesByPlayer[player]
	if profile and profile:IsActive() then
		return profile.Data
	end
	return nil
end

function DataService.resetProfile(player: Player): boolean
	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		local profile = profilesByPlayer[player]
		if profile == nil or not profile:IsActive() then
			return false
		end
		local freshData: { [string]: any } = if config.createFreshData ~= nil
			then config.createFreshData()
			else table.clone(config.template)
		profile.Data = freshData
		DataService.onProfileLoaded:Fire(player, profile.Data)
		return true
	end
	return false
end

function DataService.waitForData(player: Player, timeoutSec: number?): { [string]: any }?
	local existing = DataService.getData(player)
	if existing ~= nil then
		return existing
	end
	if player.Parent ~= Players then
		return nil
	end

	local thread = coroutine.running()
	local settled = false
	local loadedConn: LemonSignal.Connection? = nil
	local removingConn: RBXScriptConnection? = nil
	local timeoutThread: thread? = nil

	local function cleanup(): ()
		if loadedConn ~= nil then
			loadedConn:Disconnect()
			loadedConn = nil
		end
		if removingConn ~= nil then
			removingConn:Disconnect()
			removingConn = nil
		end
		if timeoutThread ~= nil then
			pcall(task.cancel, timeoutThread)
			timeoutThread = nil
		end
	end

	local function finish(result: { [string]: any }?): ()
		if settled then
			return
		end
		settled = true
		cleanup()
		task.spawn(thread, result)
	end

	loadedConn = DataService.onProfileLoaded:Connect(
		function(loadedPlayer: Player, data: { [string]: any })
			if loadedPlayer == player then
				finish(data)
			end
		end
	)
	removingConn = Players.PlayerRemoving:Connect(function(removingPlayer: Player)
		if removingPlayer == player then
			finish(nil)
		end
	end)

	local ready = DataService.getData(player)
	if ready ~= nil then
		settled = true
		cleanup()
		return ready
	end
	if player.Parent ~= Players then
		settled = true
		cleanup()
		return nil
	end

	timeoutThread = task.delay(timeoutSec or 10, function()
		timeoutThread = nil
		finish(nil)
	end)
	return coroutine.yield()
end

function DataService.Init(_registry: { [string]: any }?): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("DataService")
	getStore()
end

function DataService.Start(): ()
	if started then
		return
	end
	started = true

	serviceTrove:Connect(Players.PlayerAdded, function(player: Player)
		task.spawn(loadPlayerProfile, player)
	end)
	serviceTrove:Connect(Players.PlayerRemoving, releasePlayerProfile)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayerProfile, player)
	end
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("DataService", DataService)
end

return DataService
