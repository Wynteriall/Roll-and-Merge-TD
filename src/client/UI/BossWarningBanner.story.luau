--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local BossWarningBanner = require("./BossWarningBanner")
local HudHelpers = require("./HudHelpers")

return {
	vide = Vide,
	controls = {
		bossActive = false,
		timerRemaining = 28.5,
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function()
			local mock = HudHelpers.createMockView()
			if HudHelpers.readControl(props.controls.bossActive, false) then
				mock.bossTimerMax = 45
				mock.bossTimerRemaining =
					HudHelpers.readControl(props.controls.timerRemaining, 28.5)
			end
			return mock
		end)
		return BossWarningBanner({
			matchState = stateDerived,
		})
	end,
}
