--!strict

local Vide = require("@packages/Vide")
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
		local view = HudHelpers.createMockView()
		view.wave = props.controls.wave or view.wave
		view.aliveMobs = props.controls.aliveMobs or view.aliveMobs
		view.gold = props.controls.gold or view.gold
		view.luckyStones = props.controls.luckyStones or view.luckyStones
		local stateSource = Vide.source(view)
		return TopStatusBar({
			matchState = stateSource,
		})
	end,
}
