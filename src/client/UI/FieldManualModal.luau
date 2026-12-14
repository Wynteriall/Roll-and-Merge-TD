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

local EMPTY_ENTRIES: { ManualEntry } = table.freeze({})

local create = Vide.create

local function trimWhitespace(value: string): string
	local trimmed = string.gsub(value, "^%s*(.-)%s*$", "%1")
	return trimmed
end

local function makeCardChip(
	keywordIds: { string },
	index: number,
	props: FieldManualModalProps
): TextButton?
	local kwId = keywordIds[index]
	if kwId == nil then
		return nil
	end
	return KeywordChip({
		keywordId = function()
			return kwId
		end,
		settings = props.settings,
		onInspectKeyword = props.onInspectKeyword,
		layoutOrder = index,
		useShortLabel = false,
	})
end

local function makeSectionTab(
	tab: SectionTabSpec,
	layoutOrder: number,
	props: FieldManualModalProps,
	activeSection: (ManualSectionId?) -> ManualSectionId,
	trimmedQuery: () -> string,
	onSelectTab: (ManualSectionId) -> ()
): TextButton
	local tabId: ManualSectionId = tab.id
	return create("TextButton")({
		Name = "SectionTab_" .. tabId,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(96, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if activeSection() == tabId and trimmedQuery() == ""
				then Theme.Colors.Accent
				else Theme.Colors.Surface
		end,
		BorderSizePixel = 0,
		ZIndex = 27,
		Active = true,
		AutoButtonColor = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = function()
			return Theme.Typography.CaptionSize + PlayerSettings.getTextSizeDelta(props.settings())
		end,
		TextColor3 = function()
			return if activeSection() == tabId and trimmedQuery() == ""
				then Theme.Colors.Background
				else Theme.Colors.TextPrimary
		end,
		Text = tab.label,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Activated = function()
			onSelectTab(tabId)
		end,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),
	})
end

local function renderManualCard(
	entry: ManualEntry,
	order: () -> number,
	props: FieldManualModalProps
): Frame
	return create("Frame")({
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
			Thickness = function()
				return if props.settings().highContrastText then 2 else 1
			end,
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

		if #entry.keywordIds > 0
			then create("Frame")({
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

				makeCardChip(entry.keywordIds, 1, props),
				makeCardChip(entry.keywordIds, 2, props),
				makeCardChip(entry.keywordIds, 3, props),
				makeCardChip(entry.keywordIds, 4, props),
				makeCardChip(entry.keywordIds, 5, props),
				makeCardChip(entry.keywordIds, 6, props),
			})
			else nil,
	})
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

	local trimmedQuery = Vide.derive(function(): string
		return trimWhitespace(searchQuery())
	end)

	local visibleEntries = Vide.derive(function(): { ManualEntry }
		if not props.isOpen() then
			return EMPTY_ENTRIES
		end
		local q = trimmedQuery()
		local sec: ManualSectionId? = if q ~= "" then nil else activeSection()
		return KeywordRegistry.searchManual(q, sec)
	end)

	local function selectTab(tabId: ManualSectionId): ()
		if searchBoxRef ~= nil then
			searchBoxRef.Text = ""
		end
		searchQuery("")
		activeSection(tabId)
	end

	return create("Frame")({
		Name = "FieldManualBackdrop",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 25,
		Active = true,
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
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
				Thickness = function()
					return if props.settings().highContrastText then 3 else 2
				end,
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
					Thickness = function()
						return if props.settings().highContrastText then 2 else 1
					end,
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

				makeSectionTab(SECTION_TABS[1], 1, props, activeSection, trimmedQuery, selectTab),
				makeSectionTab(SECTION_TABS[2], 2, props, activeSection, trimmedQuery, selectTab),
				makeSectionTab(SECTION_TABS[3], 3, props, activeSection, trimmedQuery, selectTab),
				makeSectionTab(SECTION_TABS[4], 4, props, activeSection, trimmedQuery, selectTab),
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
