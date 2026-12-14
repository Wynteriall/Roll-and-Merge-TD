--!strict
--#selene: allow(mixed_table)
-- Lightweight floating popover card explaining any canonical keyword with plain-English copy,
-- live config-bound formula text, related Defender quick links, and 48px touch close target.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local KeywordRegistry = require("@game/ReplicatedStorage/Shared/Modules/KeywordRegistry")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")

type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type KeywordPopoverProps = {
	keywordId: () -> string?,
	settings: () -> PlayerSettingsData,
	onClose: () -> (),
	onSelectKeyword: ((string) -> ())?,
	onOpenManual: (() -> ())?,
}

local create = Vide.create

local function getRelatedUnitsSummary(entry: KeywordRegistry.KeywordEntry): string
	local resolved = KeywordRegistry.getRelatedUnitNames(entry)
	if #resolved == 0 then
		return "Applies globally across all Defenders."
	end
	local shown: { string } = {}
	for i = 1, math.min(5, #resolved) do
		table.insert(shown, resolved[i])
	end
	return "Units / Counters: " .. table.concat(shown, ", ")
end

local function KeywordPopover(props: KeywordPopoverProps): Frame
	local function getEntry(): KeywordRegistry.KeywordEntry?
		local id = props.keywordId()
		if id == nil then
			return nil
		end
		return KeywordRegistry.getKeyword(id)
	end

	local function getAccentColor(): Color3
		local entry = getEntry()
		if entry == nil then
			return Theme.Colors.Accent
		end
		return HudHelpers.getKeywordAccentColor(entry.accent, props.settings())
	end

	return create("Frame")({
		Name = "KeywordPopoverBackdrop",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
		Active = true,
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		Visible = function()
			return getEntry() ~= nil
		end,

		create("TextButton")({
			Name = "DismissArea",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 40,
			Active = true,
			Activated = props.onClose,
		}),

		create("Frame")({
			Name = "PopoverCard",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = 41,
			Active = true,
			BackgroundColor3 = Theme.Colors.Background,
			BorderSizePixel = 0,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(340, 420),
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Medium,
			}),

			create("UIStroke")({
				Color = getAccentColor,
				Thickness = 2,
			}),

			create("UIPadding")({
				PaddingTop = UDim.new(0, Theme.Spacing.Md),
				PaddingBottom = UDim.new(0, Theme.Spacing.Md),
				PaddingLeft = UDim.new(0, Theme.Spacing.Md),
				PaddingRight = UDim.new(0, Theme.Spacing.Md),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("Frame")({
				Name = "HeaderRow",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,
				ZIndex = 42,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("TextLabel")({
					Name = "CategoryBadge",
					LayoutOrder = 1,
					Size = UDim2.fromOffset(72, 28),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Theme.Colors.Surface,
					ZIndex = 42,
					Font = Theme.Typography.MonoFont,
					TextSize = function()
						return Theme.Typography.CaptionSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = getAccentColor,
					Text = function()
						local entry = getEntry()
						return if entry ~= nil then entry.category else ""
					end,

					create("UIPadding")({
						PaddingLeft = UDim.new(0, Theme.Spacing.Xs),
						PaddingRight = UDim.new(0, Theme.Spacing.Xs),
					}),

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),

				create("TextLabel")({
					Name = "KeywordTitle",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(0, Theme.Touch.MinTargetPx),
					BackgroundTransparency = 1,
					ZIndex = 42,
					Font = Theme.Typography.HeadingFont,
					TextSize = function()
						return Theme.Typography.TitleSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = Theme.Colors.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = function()
						local entry = getEntry()
						return if entry ~= nil then entry.title else ""
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
				}),

				create("TextButton")({
					Name = "CloseButton",
					LayoutOrder = 3,
					Size = UDim2.fromOffset(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.Surface,
					BorderSizePixel = 0,
					ZIndex = 42,
					Active = true,
					AutoButtonColor = true,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = Theme.Colors.TextPrimary,
					Text = "X",
					Activated = props.onClose,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			}),

			create("TextLabel")({
				Name = "PlainRule",
				LayoutOrder = 2,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 42,
				Font = Theme.Typography.BodyFont,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextSize = function()
					return Theme.Typography.BodySize
						+ PlayerSettings.getTextSizeDelta(props.settings())
				end,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					local entry = getEntry()
					return if entry ~= nil then entry.summary else ""
				end,
			}),

			create("Frame")({
				Name = "FormulaBox",
				LayoutOrder = 3,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,
				ZIndex = 42,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("UIStroke")({
					Color = getAccentColor,
					Thickness = 1,
				}),

				create("UIPadding")({
					PaddingTop = UDim.new(0, Theme.Spacing.Sm),
					PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
					PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
					PaddingRight = UDim.new(0, Theme.Spacing.Sm),
				}),

				create("TextLabel")({
					Name = "FormulaText",
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					ZIndex = 43,
					Font = Theme.Typography.MonoFont,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextSize = function()
						return Theme.Typography.CaptionSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = getAccentColor,
					Text = function()
						local entry = getEntry()
						return if entry ~= nil then entry.formula else ""
					end,
				}),
			}),

			create("TextLabel")({
				Name = "RelatedUnitsLabel",
				LayoutOrder = 4,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 42,
				Font = Theme.Typography.BodyFont,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextSize = function()
					return Theme.Typography.CaptionSize
						+ PlayerSettings.getTextSizeDelta(props.settings())
				end,
				TextColor3 = function()
					return HudHelpers.getMutedTextColor(props.settings())
				end,
				Text = function()
					local entry = getEntry()
					return if entry ~= nil then getRelatedUnitsSummary(entry) else ""
				end,
			}),

			if props.onOpenManual ~= nil
				then create("TextButton")({
					Name = "OpenManualButton",
					LayoutOrder = 5,
					Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					ZIndex = 42,
					Active = true,
					AutoButtonColor = true,
					Font = Theme.Typography.HeadingFont,
					TextSize = function()
						return Theme.Typography.BodySize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = Theme.Colors.Accent,
					Text = "Open Field Manual (Codex)",
					Activated = function()
						local openFn = props.onOpenManual
						props.onClose()
						if openFn ~= nil then
							openFn()
						end
					end,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),

					create("UIStroke")({
						Color = Theme.Colors.Accent,
						Thickness = 1,
					}),
				})
				else nil,
		}),
	})
end

return KeywordPopover
