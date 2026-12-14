--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local HudHelpers = require("./HudHelpers")
local TopStatusBar = require("./TopStatusBar")

return {
	vide = Vide,
	controls = {
		wave = 12,
		aliveMobs = 48,
		overflowCountdown = 0,
		boardUnits = 14,
		gold = 220,
		dice = 35,
		showFpsPing = true,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local view = MatchViewCodec.createMockView()
			view.wave = HudHelpers.readControl(props.controls.wave, view.wave)
			view.aliveMobs = HudHelpers.readControl(props.controls.aliveMobs, view.aliveMobs)
			view.overflowCountdown =
				HudHelpers.readControl(props.controls.overflowCountdown, view.overflowCountdown)
			view.boardUnits = HudHelpers.readControl(props.controls.boardUnits, view.boardUnits)
			view.gold = HudHelpers.readControl(props.controls.gold, view.gold)
			view.dice = HudHelpers.readControl(props.controls.dice, view.dice)
			return view
		end)
		local settingsDerived = Vide.derive(function()
			local cfg = HudHelpers.createMockSettings()
			cfg.showFpsPing = HudHelpers.readControl(props.controls.showFpsPing, true)
			return cfg
		end)
		local fpsText = Vide.source("60 FPS | 38 ms")
		return TopStatusBar({
			matchState = stateDerived,
			settings = settingsDerived,
			fpsPingText = fpsText,
			onToggleSettings = function() end,
			onOpenManual = function() end,
		})
	end,
}
