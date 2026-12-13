--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local BountyMissionBar = require("./BountyMissionBar")
local HudHelpers = require("./HudHelpers")

return {
	vide = Vide,
	controls = {
		bountyActive = false,
		bountyCooldown = 0,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local mock = MatchViewCodec.createMockView()
			mock.bountyActive = HudHelpers.readControl(props.controls.bountyActive, false)
			mock.bountyTimerRemaining = if mock.bountyActive then 14.2 else 0
			mock.bountyCooldown = HudHelpers.readControl(props.controls.bountyCooldown, 0)
			return mock
		end)
		return BountyMissionBar({
			matchState = stateDerived,
			onTriggerBounty = function() end,
		})
	end,
}
