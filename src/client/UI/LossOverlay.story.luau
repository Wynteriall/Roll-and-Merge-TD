--!strict

local Vide = require("@packages/Vide")
local HudHelpers = require("./HudHelpers")
local LossOverlay = require("./LossOverlay")

return {
	vide = Vide,
	controls = {
		wave = 12,
	},
	story = function(props: { controls: { [string]: any } })
		local view = HudHelpers.createMockView()
		view.status = "Lost"
		view.wave = props.controls.wave or 12
		view.aliveMobs = view.mobCap
		local stateSource = Vide.source(view)
		return LossOverlay({
			matchState = stateSource,
			onRestart = function() end,
		})
	end,
}
