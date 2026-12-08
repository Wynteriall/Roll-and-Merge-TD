--!strict
-- Authoritative Player Profile persistence service: configures DataService with the
-- PlayerProfile schema, credits MatchRewards, and syncs device-bucket PlayerSettings over Blink.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetServer = require("@game/ReplicatedStorage/Shared/Generated/Net/Server")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local MatchRewards = require("@game/ReplicatedStorage/Shared/Modules/MatchRewards")
local PlayerProfile = require("@game/ReplicatedStorage/Shared/Modules/PlayerProfile")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

local DataService = require("../Devkit/DataService")

type DeviceBucket = PlayerSettings.DeviceBucket
type MatchRewardBreakdown = MatchRewards.MatchRewardBreakdown
type MatchRewardCreditResult = PlayerProfile.MatchRewardCreditResult
type PlayerProfileData = PlayerProfile.PlayerProfileData

local SETTINGS_SAVE_MIN_INTERVAL = 0.05

local ProfileService = {}

local serviceTrove = Trove.new()
local initialized = false
local started = false

local deviceBucketByPlayer: { [Player]: DeviceBucket } = {}
local lastSettingsSaveClock: { [Player]: number } = {}

local function shouldUnlockAllForPlaytest(): boolean
	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		return PlayerProfile.STUDIO_UNLOCK_ALL_FOR_PLAYTEST
	end
	return false
end

local function getTypedProfile(player: Player): PlayerProfileData?
	local raw = DataService.getData(player)
	if raw == nil then
		return nil
	end
	return raw :: PlayerProfileData
end

local function pushSummaryToClient(player: Player, profile: PlayerProfileData): ()
	if player.Parent ~= Players then
		return
	end
	local summary = PlayerProfile.buildSummary(profile)
	local payload: NetTypes.ProfileSummaryPayload = PlayerProfile.toNetSummaryPayload(summary)
	NetServer.ProfileSummary.Fire(player, payload)
end

local function pushSettingsToClient(
	player: Player,
	profile: PlayerProfileData,
	bucket: DeviceBucket
): ()
	if player.Parent ~= Players then
		return
	end
	local resolved = PlayerProfile.getResolvedSettings(profile, bucket)
	local settingsPayload: NetTypes.PlayerSettingsPayload = PlayerSettings.toNetPayload(resolved)
	NetServer.PlayerSettingsSync.Fire(player, {
		DeviceBucket = bucket,
		Settings = settingsPayload,
	})
end

local function syncLoadedPlayer(player: Player, profile: PlayerProfileData): ()
	profile.lastSeenUtc = os.time()
	local bucket: DeviceBucket = deviceBucketByPlayer[player] or "Desktop"
	pushSummaryToClient(player, profile)
	pushSettingsToClient(player, profile, bucket)
end

function ProfileService.getProfile(player: Player): PlayerProfileData?
	return getTypedProfile(player)
end

function ProfileService.pushSummary(player: Player): ()
	local profile = getTypedProfile(player)
	if profile == nil then
		return
	end
	pushSummaryToClient(player, profile)
end

function ProfileService.creditMatchRewards(
	player: Player,
	rewards: MatchRewardBreakdown
): MatchRewardCreditResult?
	local profile = getTypedProfile(player)
	if profile == nil then
		return nil
	end
	local result = PlayerProfile.creditMatchRewards(profile, rewards, os.time())
	pushSummaryToClient(player, profile)
	return result
end

function ProfileService.resetProfile(player: Player): boolean
	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		return DataService.resetProfile(player)
	end
	return false
end

function ProfileService.Init(_registry: { [string]: any }?): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("ProfileService")

	local isStudio = RunService:IsStudio()
	local unlockAll = shouldUnlockAllForPlaytest()

	DataService.configure({
		storeName = PlayerProfile.getStoreName(isStudio),
		template = PlayerProfile.createTemplate({
			unlockAllForPlaytest = unlockAll,
			nowUtc = 0,
		}) :: { [string]: any },
		useLiveInStudio = false,
		migrate = function(raw: any): ({ [string]: any }, boolean)
			local migrated, didMigrate = PlayerProfile.migrate(raw, {
				unlockAllForPlaytest = unlockAll,
				nowUtc = os.time(),
			})
			return migrated :: { [string]: any }, didMigrate
		end,
		createFreshData = function(): { [string]: any }
			return PlayerProfile.createTemplate({
				unlockAllForPlaytest = unlockAll,
				nowUtc = os.time(),
			}) :: { [string]: any }
		end,
	})
end

function ProfileService.Start(): ()
	if started then
		return
	end
	started = true

	serviceTrove:Add(
		DataService.onProfileLoaded:Connect(function(player: Player, data: { [string]: any })
			syncLoadedPlayer(player, data :: PlayerProfileData)
		end)
	)

	serviceTrove:Connect(Players.PlayerRemoving, function(player: Player)
		deviceBucketByPlayer[player] = nil
		lastSettingsSaveClock[player] = nil
	end)

	serviceTrove:Add(
		NetServer.RequestProfileSync.On(
			function(player: Player, payload: NetTypes.DeviceBucketPayload)
				local bucket: DeviceBucket =
					PlayerSettings.sanitizeDeviceBucket(payload.DeviceBucket)
				deviceBucketByPlayer[player] = bucket

				local profile = getTypedProfile(player)
				if profile ~= nil then
					syncLoadedPlayer(player, profile)
				end
			end
		)
	)

	serviceTrove:Add(
		NetServer.SavePlayerSettings.On(
			function(player: Player, payload: NetTypes.SavePlayerSettingsPayload)
				local nowClock = os.clock()
				local lastClock = lastSettingsSaveClock[player]
				if lastClock ~= nil and (nowClock - lastClock) < SETTINGS_SAVE_MIN_INTERVAL then
					return
				end
				lastSettingsSaveClock[player] = nowClock

				local bucket: DeviceBucket =
					PlayerSettings.sanitizeDeviceBucket(payload.DeviceBucket)
				deviceBucketByPlayer[player] = bucket

				local profile = getTypedProfile(player)
				if profile == nil then
					return
				end

				local incoming = PlayerSettings.fromNetPayload(payload.Settings)
				PlayerProfile.applySettingsForDevice(profile, incoming, bucket)
				profile.lastSeenUtc = os.time()
			end
		)
	)

	for _, player in ipairs(Players:GetPlayers()) do
		local profile = getTypedProfile(player)
		if profile ~= nil then
			syncLoadedPlayer(player, profile)
		end
	end
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("ProfileService", ProfileService)
end

return ProfileService
