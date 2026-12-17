--!strict
--#selene: allow(mixed_table)

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local KeywordChip = require("./KeywordChip")
local KeywordPopover = require("./KeywordPopover")

type PlayerSettingsData = PlayerSettings.PlayerSettingsData

return {
	vide = Vide,
	controls = {
		keywordId = "Wounded",
		tooltipMode = "Tap",
		useShortLabel = false,
		highContrast = false,
		colorblindMode = "Off",
	},
	story = function(props: { controls: { [string]: any } })
		local inspectedKeyword = Vide.source(nil :: string?)

		local settingsDerived = Vide.derive(function(): PlayerSettingsData
			local base = PlayerSettings.createDefault()
			local mode = HudHelpers.readControl(props.controls.tooltipMode, "Tap")
			if mode == "Tap" or mode == "Hold" or mode == "Off" then
				base.keywordTooltips = mode
			end
			base.highContrastText = HudHelpers.readControl(props.controls.highContrast, false)
			local cb = HudHelpers.readControl(props.controls.colorblindMode, "Off")
			base.colorblindMode = if cb == "Deuteranopia"
					or cb == "Protanopia"
					or cb == "Tritanopia"
				then cb
				else "Off"
			return base
		end)

		local useShort = HudHelpers.readControl(props.controls.useShortLabel, false)
		local function inspectKeyword(kwId: string): ()
			inspectedKeyword(kwId)
		end

		return Vide.create("Frame")({
			Name = "KeywordChipStoryRoot",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			Vide.create("UIScale")({
				Scale = 1,
			}),

			Vide.create("Frame")({
				Name = "ChipPreviewCard",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.88, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,

				Vide.create("UISizeConstraint")({
					MaxSize = Vector2.new(480, 320),
				}),

				Vide.create("UICorner")({
					CornerRadius = Theme.Radii.Medium,
				}),

				Vide.create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),

				Vide.create("UIPadding")({
					PaddingTop = UDim.new(0, Theme.Spacing.Md),
					PaddingBottom = UDim.new(0, Theme.Spacing.Md),
					PaddingLeft = UDim.new(0, Theme.Spacing.Md),
					PaddingRight = UDim.new(0, Theme.Spacing.Md),
				}),

				Vide.create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					Wraps = true,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Sm),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				KeywordChip({
					keywordId = function()
						return HudHelpers.readControl(props.controls.keywordId, "Wounded")
					end,
					settings = settingsDerived,
					onInspectKeyword = inspectKeyword,
					layoutOrder = 1,
					useShortLabel = useShort,
				}),

				KeywordChip({
					keywordId = function()
						return "EMP"
					end,
					settings = settingsDerived,
					onInspectKeyword = inspectKeyword,
					layoutOrder = 2,
					useShortLabel = useShort,
				}),

				KeywordChip({
					keywordId = function()
						return "ChillFreeze"
					end,
					settings = settingsDerived,
					onInspectKeyword = inspectKeyword,
					layoutOrder = 3,
					useShortLabel = useShort,
				}),

				KeywordChip({
					keywordId = function()
						return "Disruptor"
					end,
					settings = settingsDerived,
					onInspectKeyword = inspectKeyword,
					layoutOrder = 4,
					useShortLabel = useShort,
				}),
			}),

			Vide.show(function()
				return inspectedKeyword() ~= nil
			end, function()
				return KeywordPopover({
					keywordId = inspectedKeyword,
					settings = settingsDerived,
					onClose = function()
						inspectedKeyword(nil)
					end,
				})
			end),
		})
	end,
}
