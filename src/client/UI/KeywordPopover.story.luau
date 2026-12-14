--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local KeywordPopover = require("./KeywordPopover")

return {
	vide = Vide,
	controls = {
		keywordId = "Wounded",
		colorblindMode = "Off",
		highContrast = false,
	},
	story = function(props: { controls: { [string]: any } })
		local activeId =
			Vide.source(HudHelpers.readControl(props.controls.keywordId, "Wounded") :: string?)
		Vide.effect(function()
			local nextId = HudHelpers.readControl(props.controls.keywordId, "Wounded")
			activeId(if type(nextId) == "string" and nextId ~= "" then nextId else nil)
		end)
		local settingsDerived = Vide.derive(function()
			local base = PlayerSettings.createDefault()
			base.highContrastText = HudHelpers.readControl(props.controls.highContrast, false)
			local cb = HudHelpers.readControl(props.controls.colorblindMode, "Off")
			base.colorblindMode = if cb == "Deuteranopia"
					or cb == "Protanopia"
					or cb == "Tritanopia"
				then cb
				else "Off"
			return base
		end)
		return KeywordPopover({
			keywordId = activeId,
			settings = settingsDerived,
			onClose = function()
				activeId(nil)
			end,
			onOpenManual = function() end,
		})
	end,
}
