--!strict
--#selene: allow(mixed_table)
-- Compact mobile-safe Boss Chapter announcement banner + active Chapter Boss lethal countdown bar.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local ChapterLogic = require("@game/ReplicatedStorage/Shared/Modules/ChapterLogic")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView

export type BossWarningBannerProps = {
	matchState: () -> ClientMatchView,
}

local create = Vide.create

local function BossWarningBanner(props: BossWarningBannerProps): Frame
	local matchState = props.matchState

	return create("Frame")({
		Name = "BossWarningBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.new(0.92, 0, 0, 44),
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
			MaxSize = Vector2.new(640, 48),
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
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
			PaddingTop = UDim.new(0, Theme.Spacing.Xs),
			PaddingBottom = UDim.new(0, Theme.Spacing.Xs),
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
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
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
			Size = UDim2.new(1, 0, 0, 16),
			BackgroundTransparency = 1,
			Font = Theme.Typography.BodyFont,
			TextSize = Theme.Typography.CaptionSize,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = Theme.Colors.TextSecondary,
			Text = function()
				return ChapterLogic.getCounterHint(matchState().upcomingBossArchetype)
			end,
		}),
	})
end

return BossWarningBanner
