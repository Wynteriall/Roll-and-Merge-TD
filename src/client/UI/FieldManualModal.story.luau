--!strict
--#selene: allow(mixed_table)

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local KeywordRegistry = require("@game/ReplicatedStorage/Shared/Modules/KeywordRegistry")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local FieldManualModal = require("./FieldManualModal")
local HudHelpers = require("./HudHelpers")
local KeywordPopover = require("./KeywordPopover")

return {
	vide = Vide,
	controls = {
		isOpen = true,
		section = "HowToPlay",
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(PlayerSettings.createDefault())
		local openSource = Vide.source(HudHelpers.readControl(props.controls.isOpen, true))
		local inspectedKeyword = Vide.source(nil :: string?)

		Vide.effect(function()
			openSource(HudHelpers.readControl(props.controls.isOpen, true))
		end)

		local function sectionDerived(): KeywordRegistry.ManualSectionId
			return HudHelpers.parseManualSection(
				HudHelpers.readControl(props.controls.section, "HowToPlay"),
				"HowToPlay"
			)
		end

		return Vide.create("Frame")({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			Vide.create("UIScale")({
				Scale = 1,
			}),

			Vide.show(openSource, function()
				return FieldManualModal({
					isOpen = openSource,
					settings = settingsSource,
					initialSection = sectionDerived,
					onClose = function()
						openSource(false)
					end,
					onInspectKeyword = function(kwId)
						inspectedKeyword(kwId)
					end,
				})
			end),

			Vide.show(function()
				return inspectedKeyword() ~= nil
			end, function()
				return KeywordPopover({
					keywordId = inspectedKeyword,
					settings = settingsSource,
					onClose = function()
						inspectedKeyword(nil)
					end,
				})
			end),
		})
	end,
}
