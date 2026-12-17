--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local BottomControlsBar = require("./BottomControlsBar")
local HudHelpers = require("./HudHelpers")

return {
	vide = Vide,
	controls = {
		upgradesOpen = false,
	},
	story = function(props: { controls: { [string]: any } })
		local view = Vide.source(MatchViewCodec.createMockView())
		local toggled = Vide.source(false)
		local upgradesOpen = Vide.derive(function(): boolean
			local fromControl = HudHelpers.readControl(props.controls.upgradesOpen, false)
			return fromControl or toggled()
		end)
		local moveMode = Vide.source(false)
		return BottomControlsBar({
			matchState = view,
			upgradesOpen = upgradesOpen,
			avatarMoveMode = moveMode,
			onSummon = function() end,
			onCastAvatarSkill = function() end,
			onToggleAvatarMoveMode = function()
				moveMode(not moveMode())
			end,
			onToggleUpgrades = function()
				toggled(not toggled())
			end,
		})
	end,
}
