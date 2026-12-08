--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local SettingsModal = require("./SettingsModal")

return {
	vide = Vide,
	controls = {
		visible = true,
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(PlayerSettings.createDefault())
		local visibleDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.visible, true)
		end)
		return SettingsModal({
			visible = visibleDerived,
			settings = settingsSource,
			onClose = function() end,
			onUpdateSetting = function(patch: { [string]: any })
				local merged = PlayerSettings.clone(settingsSource()) :: { [string]: any }
				for k, v in pairs(patch) do
					merged[k] = v
				end
				settingsSource(PlayerSettings.sanitize(merged))
			end,
			onApplyPreset = function(preset)
				settingsSource(PlayerSettings.applyPerformancePreset(settingsSource(), preset))
			end,
			onResetTab = function(tab)
				settingsSource(PlayerSettings.resetTab(settingsSource(), tab))
			end,
			onResetAll = function()
				settingsSource(PlayerSettings.createDefault())
			end,
		})
	end,
}
