--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local HudHelpers = require("./HudHelpers")
local SelectedTileBar = require("./SelectedTileBar")

return {
	vide = Vide,
	controls = {
		selectedTile = 3,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(MatchViewCodec.createMockView())
		local settings = Vide.source(HudHelpers.createMockSettings())
		local selected = Vide.derive(function(): number?
			return HudHelpers.readControl(props.controls.selectedTile, 3)
		end)
		return SelectedTileBar({
			matchState = view,
			selectedTile = selected,
			settings = settings,
			onInspectKeyword = function(_kwId: string) end,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
		})
	end,
}
