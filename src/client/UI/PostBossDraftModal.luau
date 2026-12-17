--!strict
--#selene: allow(mixed_table)
-- Non-blocking Defender-only Post-Boss Draft picker modal (>= 48x48 mobile touch targets).

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local ChapterLogic = require("@game/ReplicatedStorage/Shared/Modules/ChapterLogic")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local KeywordChip = require("./KeywordChip")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type UnitId = MatchTypes.UnitId

export type PostBossDraftModalProps = {
	matchState: () -> MatchView,
	settings: (() -> PlayerSettingsData)?,
	onSelectDraftPick: (number) -> (),
	onInspectKeyword: ((string) -> ())?,
}

local create = Vide.create

local function makeChoiceButton(
	index: number,
	matchState: () -> MatchView,
	onSelect: (number) -> ()
): TextButton
	return create("TextButton")({
		Name = string.format("DraftChoice_%d", index),
		LayoutOrder = index,
		Size = UDim2.fromOffset(140, 76),
		BackgroundColor3 = Theme.Colors.SurfaceHover,
		BorderSizePixel = 0,
		Active = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.BodySize,
		TextColor3 = Theme.Colors.TextPrimary,
		TextWrapped = true,
		Visible = function()
			return matchState().draftChoices[index] ~= nil
		end,
		Text = function()
			local uid: UnitId? = matchState().draftChoices[index]
			if uid == nil then
				return ""
			end
			local def = GameConfig.getUnitDef(uid)
			return string.format("%s\n[%s | %s]", def.displayName, def.damageType, def.primarySpec)
		end,
		Activated = function()
			onSelect(index)
		end,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Accent,
			Thickness = 1.5,
		}),
	})
end

local function PostBossDraftModal(props: PostBossDraftModalProps): Frame
	local matchState = props.matchState

	return create("Frame")({
		Name = "PostBossDraftModal",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 184),
		Size = UDim2.fromScale(0.92, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 20,
		Visible = function()
			local s = matchState()
			return s.status == "Active" and s.draftActive and #s.draftChoices > 0
		end,

		create("UISizeConstraint")({
			MinSize = Vector2.new(0, 152),
			MaxSize = Vector2.new(640, 240),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Warning,
			Thickness = 2,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "Header",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextColor3 = Theme.Colors.Warning,
			Text = function()
				local s = matchState()
				return string.format(
					"POST-BOSS DRAFT — Auto-pick in %.0fs",
					math.ceil(s.draftRemainingSeconds)
				)
			end,
		}),

		create("Frame")({
			Name = "NextBossRow",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextLabel")({
				Name = "NextBossTeaser",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = Theme.Typography.CaptionSize,
				TextColor3 = Theme.Colors.TextSecondary,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = function()
					local s = matchState()
					return string.format(
						"Next Boss: %s — %s",
						ChapterLogic.getBossTitle(s.upcomingBossArchetype),
						ChapterLogic.getCounterHint(s.upcomingBossArchetype)
					)
				end,

				create("UIFlexItem")({
					FlexMode = Enum.UIFlexMode.Fill,
				}),
			}),

			if props.onInspectKeyword ~= nil
				then KeywordChip({
					keywordId = function()
						return HudHelpers.getBossKeywordId(matchState().upcomingBossArchetype)
					end,
					settings = function()
						return HudHelpers.resolveSettings(props.settings)
					end,
					onInspectKeyword = props.onInspectKeyword,
					layoutOrder = 2,
					useShortLabel = false,
					minWidth = 84,
				})
				else nil,
		}),

		create("Frame")({
			Name = "ChoicesRow",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 82),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			makeChoiceButton(1, matchState, props.onSelectDraftPick),
			makeChoiceButton(2, matchState, props.onSelectDraftPick),
			makeChoiceButton(3, matchState, props.onSelectDraftPick),
		}),
	})
end

return PostBossDraftModal
