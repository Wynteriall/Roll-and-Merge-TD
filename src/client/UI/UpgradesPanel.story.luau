--!strict

local Vide = require("@packages/Vide")
local HudHelpers = require("./HudHelpers")
local UpgradesPanel = require("./UpgradesPanel")

return {
	vide = Vide,
	controls = {
		visible = true,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(HudHelpers.createMockView())
		local visible =
			Vide.source(if props.controls.visible ~= nil then props.controls.visible else true)
		return UpgradesPanel({
			matchState = view,
			visible = visible,
			onPurchaseUpgrade = function() end,
		})
	end,
}
