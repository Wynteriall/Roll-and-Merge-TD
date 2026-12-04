--!strict

local Vide = require("@packages/Vide")
local BottomControlsBar = require("./BottomControlsBar")
local HudHelpers = require("./HudHelpers")

return {
	vide = Vide,
	controls = {
		upgradesOpen = false,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(HudHelpers.createMockView())
		local upgradesOpen = Vide.source(props.controls.upgradesOpen == true)
		return BottomControlsBar({
			matchState = view,
			upgradesOpen = upgradesOpen,
			onSummon = function() end,
			onCraftMythic = function() end,
			onToggleUpgrades = function()
				upgradesOpen(not upgradesOpen())
			end,
		})
	end,
}
