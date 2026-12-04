--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local HudHelpers = require("./HudHelpers")
local SelectedTileBar = require("./SelectedTileBar")

return {
	vide = Vide,
	controls = {
		selectedTile = 1,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(HudHelpers.createMockView())
		local selected = Vide.derive(function(): number?
			return HudHelpers.readControl(props.controls.selectedTile, 1)
		end)
		return SelectedTileBar({
			matchState = view,
			selectedTile = selected,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
		})
	end,
}
