--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local HudHelpers = require("./HudHelpers")
local UpgradesPanel = require("./UpgradesPanel")

return {
	vide = Vide,
	controls = {
		visible = true,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(MatchViewCodec.createMockView())
		local visible = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.visible, true)
		end)
		return UpgradesPanel({
			matchState = view,
			visible = visible,
			onPurchaseUpgrade = function() end,
		})
	end,
}
