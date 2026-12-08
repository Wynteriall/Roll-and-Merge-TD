--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local HudHelpers = require("./HudHelpers")
local LossOverlay = require("./LossOverlay")

return {
	vide = Vide,
	controls = {
		wave = 12,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local view = HudHelpers.createMockView()
			view.status = "Lost"
			view.wave = HudHelpers.readControl(props.controls.wave, 12)
			view.aliveMobs = view.mobCap
			return view
		end)
		return LossOverlay({
			matchState = stateDerived,
			onRestart = function() end,
			onReturnToLobby = function() end,
		})
	end,
}
