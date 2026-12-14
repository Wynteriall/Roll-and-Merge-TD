--!strict
--#selene: allow(mixed_table)
-- Non-blocking searchable 4-section Field Manual (Codex) modal (`ZIndex = 25`) with inline
-- KeywordChip tags powered by KeywordRegistry.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local KeywordRegistry = require("@game/ReplicatedStorage/Shared/Modules/KeywordRegistry")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local KeywordChip = require("./KeywordChip")

type ManualEntry = KeywordRegistry.ManualEntry
type ManualSectionId = KeywordRegistry.ManualSectionId
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type FieldManualModalProps = {
	isOpen: () -> boolean,
	settings: () -> PlayerSettingsData,
	onClose: () -> (),
	onInspectKeyword: (string) -> (),
	initialSection: (() -> ManualSectionId)?,
}

type SectionTabSpec = {
	id: ManualSectionId,
	label: string,
}

local SECTION_TABS: { SectionTabSpec } = {
	{ id = "HowToPlay" :: ManualSectionId, label = "How To Play" },
	{ id = "Keywords" :: ManualSectionId, label = "Keywords" },
	{ id = "Bestiary" :: ManualSectionId, label = "Bestiary" },
	{ id = "RecipesOdds" :: ManualSectionId, label = "Recipes & Odds" },
}

local create = Vide.create

local function renderManualCard(
	entry: ManualEntry,
	order: () -> number,
	props: FieldManualModalProps
): Frame
	local children: { any } = {
		Name = "ManualEntry_" .. entry.id,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		ZIndex = 27,

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Border,
			Thickness = 1,
		}),

		create("UIPadding")({
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
			PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "EntryHeader",
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 28,
			Font = Theme.Typography.HeadingFont,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(props.settings())
			end,
			TextColor3 = Theme.Colors.TextPrimary,
			Text = entry.title .. "  ·  " .. entry.subtitle,
		}),

		create("TextLabel")({
			Name = "EntryBody",
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 28,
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
			Text = entry.body,
		}),

		create("TextLabel")({
			Name = "EntryFormula",
			LayoutOrder = 3,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 28,
			Font = Theme.Typography.MonoFont,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = function()
				return Theme.Typography.CaptionSize
					+ PlayerSettings.getTextSizeDelta(props.settings())
			end,
			TextColor3 = Theme.Colors.Accent,
			Text = entry.formula,
		}),
	}

	if #entry.keywordIds > 0 then
		local chipRowChildren: { any } = {
			Name = "KeywordChipRow",
			LayoutOrder = 4,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 28,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				Wraps = true,
				Padding = UDim.new(0, Theme.Spacing.Xs),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		}
		for k = 1, math.min(4, #entry.keywordIds) do
			local kwId = entry.keywordIds[k]
			table.insert(
				chipRowChildren,
				KeywordChip({
					keywordId = function()
						return kwId
					end,
					settings = props.settings,
					onInspectKeyword = props.onInspectKeyword,
					layoutOrder = k,
					useShortLabel = false,
				})
			)
		end
		table.insert(children, create("Frame")(chipRowChildren))
	end

	return create("Frame")(children)
end

local function FieldManualModal(props: FieldManualModalProps): Frame
	local activeSection = HudHelpers.createManualSectionSource(
		if props.initialSection ~= nil then props.initialSection() else "HowToPlay"
	)
	local searchQuery = Vide.source("")

	local searchBoxRef: TextBox? = nil

	Vide.effect(function()
		if props.isOpen() and props.initialSection ~= nil then
			activeSection(props.initialSection())
		end
	end)

	local visibleEntries = Vide.derive(function(): { ManualEntry }
		local q = searchQuery()
		local sec: ManualSectionId? = if q ~= "" then nil else activeSection()
		return KeywordRegistry.searchManual(q, sec)
	end)

	return create("Frame")({
		Name = "FieldManualBackdrop",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 25,
		Active = true,
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.4,
		Visible = props.isOpen,

		create("Frame")({
			Name = "ManualPanel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.92, 0.84),
			Active = true,
			ZIndex = 26,
			BackgroundColor3 = Theme.Colors.Background,
			BorderSizePixel = 0,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(720, 560),
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Medium,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Accent,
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
				ZIndex = 27,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Sm),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("TextLabel")({
					Name = "Title",
					LayoutOrder = 1,
					Size = UDim2.fromOffset(0, Theme.Touch.MinTargetPx),
					BackgroundTransparency = 1,
					ZIndex = 27,
					Font = Theme.Typography.HeadingFont,
					TextSize = function()
						return Theme.Typography.TitleSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = Theme.Colors.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = "FIELD MANUAL (CODEX)",

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
				}),

				create("TextButton")({
					Name = "CloseButton",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.Surface,
					BorderSizePixel = 0,
					ZIndex = 27,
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

			create("Frame")({
				Name = "SearchRow",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,
				ZIndex = 27,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),

				create("UIPadding")({
					PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
					PaddingRight = UDim.new(0, Theme.Spacing.Sm),
				}),

				create("TextBox")({
					Name = "SearchBox",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 28,
					ClearTextOnFocus = false,
					Font = Theme.Typography.BodyFont,
					TextSize = function()
						return Theme.Typography.BodySize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					PlaceholderColor3 = function()
						return HudHelpers.getMutedTextColor(props.settings())
					end,
					PlaceholderText = "Search keywords, debuffs, bugs, bosses, or odds...",
					TextColor3 = Theme.Colors.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = "",

					Vide.action(function(instance: Instance)
						if instance:IsA("TextBox") then
							searchBoxRef = instance
						end
					end),

					Vide.changed("Text", function(nextText: string)
						searchQuery(nextText)
					end),
				}),
			}),

			create("Frame")({
				Name = "SectionTabRow",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,
				ZIndex = 27,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				Vide.values(function()
					return SECTION_TABS
				end, function(tab: SectionTabSpec, index: () -> number)
					local tabId: ManualSectionId = tab.id
					return create("TextButton")({
						Name = "SectionTab_" .. tabId,
						LayoutOrder = index,
						Size = UDim2.fromOffset(96, Theme.Touch.MinTargetPx),
						BackgroundColor3 = function()
							return if activeSection() == tabId and searchQuery() == ""
								then Theme.Colors.Accent
								else Theme.Colors.Surface
						end,
						BorderSizePixel = 0,
						ZIndex = 27,
						Active = true,
						AutoButtonColor = true,
						Font = Theme.Typography.HeadingFont,
						TextSize = function()
							return Theme.Typography.CaptionSize
								+ PlayerSettings.getTextSizeDelta(props.settings())
						end,
						TextColor3 = function()
							return if activeSection() == tabId and searchQuery() == ""
								then Theme.Colors.Background
								else Theme.Colors.TextPrimary
						end,
						Text = tab.label,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Activated = function()
							if searchBoxRef ~= nil then
								searchBoxRef.Text = ""
							end
							searchQuery("")
							activeSection(tabId)
						end,

						create("UIFlexItem")({
							FlexMode = Enum.UIFlexMode.Fill,
						}),

						create("UICorner")({
							CornerRadius = Theme.Radii.Small,
						}),
					})
				end),
			}),

			create("ScrollingFrame")({
				Name = "EntriesScroll",
				LayoutOrder = 4,
				Size = UDim2.fromScale(1, 0),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				CanvasSize = UDim2.fromOffset(0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ZIndex = 27,
				Active = true,

				create("UIFlexItem")({
					FlexMode = Enum.UIFlexMode.Fill,
				}),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Vertical,
					Padding = UDim.new(0, Theme.Spacing.Sm),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				Vide.values(visibleEntries, function(entry: ManualEntry, idx: () -> number)
					return renderManualCard(entry, idx, props)
				end),
			}),
		}),
	})
end

return FieldManualModal
