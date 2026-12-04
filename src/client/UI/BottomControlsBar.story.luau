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
		local toggled = Vide.source(false)
		local upgradesOpen = Vide.derive(function(): boolean
			local fromControl = HudHelpers.readControl(props.controls.upgradesOpen, false)
			return fromControl or toggled()
		end)
		return BottomControlsBar({
			matchState = view,
			upgradesOpen = upgradesOpen,
			onSummon = function() end,
			onCraftMythic = function() end,
			onToggleUpgrades = function()
				toggled(not toggled())
			end,
		})
	end,
}
