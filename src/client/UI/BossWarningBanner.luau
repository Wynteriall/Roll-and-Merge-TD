--!strict
--#selene: allow(mixed_table)
-- Compact mobile-safe Boss Chapter announcement banner + active Chapter Boss lethal countdown bar.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local ChapterLogic = require("@game/ReplicatedStorage/Shared/Modules/ChapterLogic")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")
local KeywordChip = require("./KeywordChip")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type BossWarningBannerProps = {
	matchState: () -> MatchView,
	settings: (() -> PlayerSettingsData)?,
	onInspectKeyword: ((string) -> ())?,
}

local create = Vide.create

local function BossWarningBanner(props: BossWarningBannerProps): Frame
	local matchState = props.matchState

	local function getSettings(): PlayerSettingsData
		return HudHelpers.resolveSettings(props.settings)
	end

	return create("Frame")({
		Name = "BossWarningBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.fromScale(0.92, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Active = true,
		BackgroundColor3 = function()
			return if matchState().bossTimerRemaining > 0
				then Theme.Colors.Danger
				else Theme.Colors.Surface
		end,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = function()
			local s = matchState()
			return s.status == "Active" and s.upcomingBossArchetype ~= "None"
		end,

		create("UISizeConstraint")({
			MinSize = Vector2.new(0, 56),
			MaxSize = Vector2.new(680, 84),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIStroke")({
			Color = function()
				return if matchState().bossTimerRemaining > 0
					then Theme.Colors.Warning
					else Theme.Colors.Border
			end,
			Thickness = 1.5,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
			PaddingTop = UDim.new(0, Theme.Spacing.Xs),
			PaddingBottom = UDim.new(0, Theme.Spacing.Xs),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("Frame")({
			Name = "InfoStack",
			LayoutOrder = 1,
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,

			create("UIFlexItem")({
				FlexMode = Enum.UIFlexMode.Fill,
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Xs),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextLabel")({
				Name = "TitleLabel",
				LayoutOrder = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					local s = matchState()
					local title = ChapterLogic.getBossTitle(s.upcomingBossArchetype)
					if s.bossTimerRemaining > 0 then
						return string.format(
							"CHAPTER %d BOSS ACTIVE: %s — %.1fs LEFT",
							s.chapter,
							title,
							s.bossTimerRemaining
						)
					end
					return string.format(
						"CH %d BOSS @ WAVE %d: %s (%s)",
						s.chapter,
						s.upcomingBossWave,
						title,
						s.upcomingBossArchetype
					)
				end,
			}),

			create("TextLabel")({
				Name = "HintLabel",
				LayoutOrder = 2,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = Theme.Typography.CaptionSize,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				TextColor3 = Theme.Colors.TextSecondary,
				Text = function()
					return ChapterLogic.getCounterHint(matchState().upcomingBossArchetype)
				end,
			}),
		}),

		if props.onInspectKeyword ~= nil
			then KeywordChip({
				keywordId = function()
					return HudHelpers.getBossKeywordId(matchState().upcomingBossArchetype)
				end,
				settings = getSettings,
				onInspectKeyword = props.onInspectKeyword,
				layoutOrder = 2,
				useShortLabel = true,
				minWidth = 72,
			})
			else nil,
	})
end

return BossWarningBanner
