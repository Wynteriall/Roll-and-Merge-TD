--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local MatchHud = require("./MatchHud")

return {
	vide = Vide,
	controls = {
		won = false,
		lost = false,
		settingsOpen = false,
		selectedTile = 1,
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(PlayerSettings.createDefault())
		local localOpen = Vide.source(false)
		local stateDerived = Vide.derive(function()
			local mock = HudHelpers.createMockView()
			if HudHelpers.readControl(props.controls.won, false) then
				mock.status = "Won"
				mock.endReason = "VictoryWave50"
				mock.wave = 50
				mock.aliveMobs = 0
			elseif HudHelpers.readControl(props.controls.lost, false) then
				mock.status = "Lost"
				mock.endReason = "OverflowCountdown"
				mock.aliveMobs = mock.mobCap
			end
			return mock
		end)
		local selectedDerived = Vide.derive(function(): number?
			return HudHelpers.readControl(props.controls.selectedTile, 1)
		end)
		local settingsOpenDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.settingsOpen, false) or localOpen()
		end)
		local scaleSource = Vide.source(1)
		local fpsSource = Vide.source("60 FPS | 32 ms")
		local avatarMoveModeSource = Vide.source(false)
		return MatchHud({
			matchState = stateDerived,
			selectedTile = selectedDerived,
			avatarMoveMode = avatarMoveModeSource,
			settings = settingsSource,
			settingsOpen = settingsOpenDerived,
			viewportScale = scaleSource,
			fpsPingText = fpsSource,
			onSummon = function() end,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
			onPurchaseUpgrade = function() end,
			onSelectDraftPick = function() end,
			onTriggerBounty = function() end,
			onCastAvatarSkill = function() end,
			onToggleAvatarMoveMode = function()
				avatarMoveModeSource(not avatarMoveModeSource())
			end,
			onRestart = function() end,
			onReturnToLobby = function() end,
			onToggleSettings = function()
				localOpen(not localOpen())
			end,
			onCloseSettings = function()
				localOpen(false)
			end,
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
			onResetSettingsTab = function(tab)
				settingsSource(PlayerSettings.resetTab(settingsSource(), tab))
			end,
			onResetAllSettings = function()
				settingsSource(PlayerSettings.createDefault())
			end,
		})
	end,
}
