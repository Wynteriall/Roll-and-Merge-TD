--!strict
-- Client-side Player Settings & Accessibility store (Charm atoms) + live Lighting hook.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

export type PlayerSettingsData = PlayerSettings.PlayerSettingsData
export type SettingsTab = PlayerSettings.SettingsTab
export type PerformancePreset = PlayerSettings.PerformancePreset

local SettingsController = {}

local controllerTrove = Trove.new()
local started = false

SettingsController.settingsAtom = Charm.atom(PlayerSettings.createDefault())
SettingsController.settingsOpenAtom = Charm.atom(false)

function SettingsController.getSettings(): PlayerSettingsData
	return SettingsController.settingsAtom()
end

function SettingsController.setSettings(nextSettings: PlayerSettingsData): ()
	SettingsController.settingsAtom(PlayerSettings.sanitize(nextSettings))
end

function SettingsController.updateSetting(patch: { [string]: any }): ()
	local merged = PlayerSettings.clone(SettingsController.settingsAtom()) :: { [string]: any }
	for key, value in pairs(patch) do
		merged[key] = value
	end
	SettingsController.settingsAtom(PlayerSettings.sanitize(merged))
end

function SettingsController.applyPerformancePreset(preset: PerformancePreset): ()
	local current = SettingsController.settingsAtom()
	SettingsController.settingsAtom(PlayerSettings.applyPerformancePreset(current, preset))
end

function SettingsController.resetTab(tab: SettingsTab): ()
	local current = SettingsController.settingsAtom()
	SettingsController.settingsAtom(PlayerSettings.resetTab(current, tab))
end

function SettingsController.resetAll(): ()
	SettingsController.settingsAtom(PlayerSettings.createDefault())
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

	controllerTrove:Add(Charm.effect(function()
		local settings = SettingsController.settingsAtom()
		if Lighting.GlobalShadows ~= settings.shadowsAndPostFx then
			Lighting.GlobalShadows = settings.shadowsAndPostFx
		end
	end))
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.expose("SettingsController", {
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
