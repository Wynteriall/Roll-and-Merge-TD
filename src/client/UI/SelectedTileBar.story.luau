--!strict

local Vide = require("@packages/Vide")
local HudHelpers = require("./HudHelpers")
local SelectedTileBar = require("./SelectedTileBar")

return {
	vide = Vide,
	controls = {
		selectedTile = 1,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(HudHelpers.createMockView())
		local selected = Vide.source((props.controls.selectedTile or 1) :: number?)
		return SelectedTileBar({
			matchState = view,
			selectedTile = selected,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
		})
	end,
}
