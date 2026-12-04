--!strict

local Vide = require("@packages/Vide")
local HudHelpers = require("./HudHelpers")
local MatchHud = require("./MatchHud")

return {
	vide = Vide,
	controls = {
		lost = false,
		selectedTile = 1,
	},
	story = function(props: { controls: { [string]: any } })
		local mock = HudHelpers.createMockView()
		if props.controls.lost == true then
			mock.status = "Lost"
			mock.aliveMobs = mock.mobCap
		end
		local stateSource = Vide.source(mock)
		local selectedSource = Vide.source((props.controls.selectedTile or 1) :: number?)
		local scaleSource = Vide.source(1)
		return MatchHud({
			matchState = stateSource,
			selectedTile = selectedSource,
			viewportScale = scaleSource,
			onSummon = function() end,
			onCraftMythic = function() end,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
			onPurchaseUpgrade = function() end,
			onRestart = function() end,
		})
	end,
}
