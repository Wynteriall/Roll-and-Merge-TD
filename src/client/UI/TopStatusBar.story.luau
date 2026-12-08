--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local HudHelpers = require("./HudHelpers")
local TopStatusBar = require("./TopStatusBar")

return {
	vide = Vide,
	controls = {
		wave = 4,
		aliveMobs = 48,
		gold = 220,
		dice = 35,
		performanceMode = false,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local view = HudHelpers.createMockView()
			view.wave = HudHelpers.readControl(props.controls.wave, view.wave)
			view.aliveMobs = HudHelpers.readControl(props.controls.aliveMobs, view.aliveMobs)
			view.gold = HudHelpers.readControl(props.controls.gold, view.gold)
			view.dice = HudHelpers.readControl(props.controls.dice, view.dice)
			return view
		end)
		local perfDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.performanceMode, false)
		end)
		return TopStatusBar({
			matchState = stateDerived,
			performanceMode = perfDerived,
			onTogglePerformanceMode = function() end,
			onReturnToLobby = function() end,
		})
	end,
}
