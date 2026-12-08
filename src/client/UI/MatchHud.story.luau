--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local HudHelpers = require("./HudHelpers")
local MatchHud = require("./MatchHud")

return {
	vide = Vide,
	controls = {
		lost = false,
		selectedTile = 1,
		performanceMode = false,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local mock = HudHelpers.createMockView()
			if HudHelpers.readControl(props.controls.lost, false) then
				mock.status = "Lost"
				mock.aliveMobs = mock.mobCap
			end
			return mock
		end)
		local selectedDerived = Vide.derive(function(): number?
			return HudHelpers.readControl(props.controls.selectedTile, 1)
		end)
		local perfDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.performanceMode, false)
		end)
		local scaleSource = Vide.source(1)
		return MatchHud({
			matchState = stateDerived,
			selectedTile = selectedDerived,
			performanceMode = perfDerived,
			viewportScale = scaleSource,
			onSummon = function() end,
			onMerge = function() end,
			onPeelReroll = function() end,
			onSell = function() end,
			onPurchaseUpgrade = function() end,
			onRestart = function() end,
			onReturnToLobby = function() end,
			onTogglePerformanceMode = function() end,
		})
	end,
}
