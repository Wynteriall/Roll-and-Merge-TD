--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local HudHelpers = require("./HudHelpers")
local PostBossDraftModal = require("./PostBossDraftModal")

return {
	vide = Vide,
	controls = {
		remainingSeconds = 12,
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(HudHelpers.createMockSettings())
		local stateDerived = Vide.derive(function()
			local mock = MatchViewCodec.createMockView()
			mock.draftActive = true
			mock.draftRemainingSeconds = HudHelpers.readControl(props.controls.remainingSeconds, 12)
			mock.draftChoices = { "C2_Marksman", "C4_Scatter", "C6_Coolant" }
			return mock
		end)
		return PostBossDraftModal({
			matchState = stateDerived,
			settings = settingsSource,
			onSelectDraftPick = function(_idx: number) end,
			onInspectKeyword = function(_kwId: string) end,
		})
	end,
}
