--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local HudHelpers = require("./HudHelpers")
local MatchEndOverlay = require("./MatchEndOverlay")

return {
	vide = Vide,
	controls = {
		victory = false,
		wave = 24,
		doubleRewards = true,
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(HudHelpers.createMockSettings())
		local telemetrySource = Vide.source(CombatTelemetry.createMockSnapshot("FullMatch", "Mine"))
		local doubleDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.doubleRewards, true)
		end)
		local stateDerived = Vide.derive(function()
			local view = MatchViewCodec.createMockView()
			local isWin = HudHelpers.readControl(props.controls.victory, false)
			if isWin then
				view.status = "Won"
				view.endReason = "VictoryWave50"
				view.wave = 50
				view.elapsedSeconds = 645
				view.aliveMobs = 0
			else
				view.status = "Lost"
				view.endReason = "OverflowCountdown"
				view.wave = HudHelpers.readControl(props.controls.wave, 24)
				view.elapsedSeconds = 310
				view.aliveMobs = view.mobCap
			end
			return view
		end)
		return MatchEndOverlay({
			matchState = stateDerived,
			settings = settingsSource,
			telemetry = telemetrySource,
			doubleRewards = doubleDerived,
			onRestart = function() end,
		})
	end,
}
