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
		luckyStones = 35,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local view = HudHelpers.createMockView()
			view.wave = HudHelpers.readControl(props.controls.wave, view.wave)
			view.aliveMobs = HudHelpers.readControl(props.controls.aliveMobs, view.aliveMobs)
			view.gold = HudHelpers.readControl(props.controls.gold, view.gold)
			view.luckyStones = HudHelpers.readControl(props.controls.luckyStones, view.luckyStones)
			return view
		end)
		return TopStatusBar({
			matchState = stateDerived,
		})
	end,
}
