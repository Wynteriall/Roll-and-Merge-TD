--!strict
-- Client-side Player Settings & Accessibility store (Charm atoms) + live Lighting hook
-- + cross-session device-bucket persistence via MatchStateController / Blink.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

local MatchStateController = require("./MatchStateController")

export type PlayerSettingsData = PlayerSettings.PlayerSettingsData
export type SettingsTab = PlayerSettings.SettingsTab
export type PerformancePreset = PlayerSettings.PerformancePreset
export type DeviceBucket = PlayerSettings.DeviceBucket

local SAVE_DEBOUNCE_SECONDS = 0.25

local SettingsController = {}

local controllerTrove = Trove.new()
local started = false
local syncedFromServer = false
local pendingSaveThread: thread? = nil

local function detectInitialDeviceBucket(): DeviceBucket
	local lastInputName: string? = nil
	local ok, lastInput = pcall(function(): Enum.UserInputType
		return UserInputService:GetLastInputType()
	end)
	if ok and lastInput ~= nil then
		lastInputName = lastInput.Name
	end
	return PlayerSettings.resolveDeviceBucket(
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled,
		UserInputService.GamepadEnabled,
		lastInputName
	)
end

SettingsController.deviceBucketAtom = (
	Charm.atom(detectInitialDeviceBucket()) :: any
) :: Charm.Atom<DeviceBucket>
SettingsController.settingsAtom = Charm.atom(PlayerSettings.createDefault())
SettingsController.settingsOpenAtom = Charm.atom(false)

local function cancelPendingSave(): ()
	if pendingSaveThread ~= nil then
		task.cancel(pendingSaveThread)
		pendingSaveThread = nil
	end
end

local function scheduleSave(nextSettings: PlayerSettingsData): ()
	if not started then
		return
	end
	cancelPendingSave()
	local bucket: DeviceBucket = SettingsController.deviceBucketAtom()
	pendingSaveThread = task.delay(SAVE_DEBOUNCE_SECONDS, function()
		pendingSaveThread = nil
		MatchStateController.savePlayerSettings(bucket, nextSettings)
	end)
end

local function commitLocalSettings(nextSettings: PlayerSettingsData): ()
	local sanitized = PlayerSettings.sanitize(nextSettings)
	local current = SettingsController.settingsAtom()
	if PlayerSettings.areEqual(current, sanitized) then
		return
	end
	SettingsController.settingsAtom(sanitized)
	scheduleSave(sanitized)
end

function SettingsController.getDeviceBucket(): DeviceBucket
	return SettingsController.deviceBucketAtom()
end

function SettingsController.isSyncedFromServer(): boolean
	return syncedFromServer
end

function SettingsController.getSettings(): PlayerSettingsData
	return SettingsController.settingsAtom()
end

function SettingsController.setSettings(nextSettings: PlayerSettingsData): ()
	commitLocalSettings(nextSettings)
end

function SettingsController.updateSetting(patch: { [string]: any }): ()
	local merged = PlayerSettings.clone(SettingsController.settingsAtom()) :: { [string]: any }
	for key, value in pairs(patch) do
		merged[key] = value
	end
	commitLocalSettings(PlayerSettings.sanitize(merged))
end

function SettingsController.applyPerformancePreset(preset: PerformancePreset): ()
	local current = SettingsController.settingsAtom()
	commitLocalSettings(PlayerSettings.applyPerformancePreset(current, preset))
end

function SettingsController.resetTab(tab: SettingsTab): ()
	local current = SettingsController.settingsAtom()
	commitLocalSettings(PlayerSettings.resetTab(current, tab))
end

function SettingsController.resetAll(): ()
	commitLocalSettings(PlayerSettings.createDefault())
end

function SettingsController.setOpen(open: boolean): ()
	SettingsController.settingsOpenAtom(open)
end

function SettingsController.toggleOpen(): ()
	SettingsController.settingsOpenAtom(not SettingsController.settingsOpenAtom())
end

function SettingsController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("SettingsController")
end

function SettingsController.Start(): ()
	if started then
		return
	end
	started = true

	controllerTrove:Add(cancelPendingSave)

	controllerTrove:Add(Charm.effect(function()
		local settings = SettingsController.settingsAtom()
		if Lighting.GlobalShadows ~= settings.shadowsAndPostFx then
			Lighting.GlobalShadows = settings.shadowsAndPostFx
		end
	end))

	controllerTrove:Add(
		MatchStateController.onPlayerSettingsSync:Connect(
			function(bucket: DeviceBucket, serverSettings: PlayerSettingsData)
				cancelPendingSave()
				syncedFromServer = true
				SettingsController.deviceBucketAtom(bucket)
				SettingsController.settingsAtom(PlayerSettings.sanitize(serverSettings))
			end
		)
	)

	MatchStateController.requestProfileSync(SettingsController.deviceBucketAtom())
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.expose("SettingsController", {
		getDeviceBucket = SettingsController.getDeviceBucket,
		isSyncedFromServer = SettingsController.isSyncedFromServer,
		getSettings = SettingsController.getSettings,
		updateSetting = SettingsController.updateSetting,
		applyPerformancePreset = SettingsController.applyPerformancePreset,
		resetTab = SettingsController.resetTab,
		resetAll = SettingsController.resetAll,
		setOpen = SettingsController.setOpen,
		toggleOpen = SettingsController.toggleOpen,
	})
end

return SettingsController
