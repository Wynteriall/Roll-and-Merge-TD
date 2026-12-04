--!strict
--#selene: allow(mixed_table)
-- Top HUD bar: Wave & countdown, Alive Mobs / Cap, Gold, Lucky Stones + Stone Generator fill bar.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView

export type TopStatusBarProps = {
	matchState: () -> ClientMatchView,
}

local create = Vide.create

local function makeStatCard(
	name: string,
	layoutOrder: number,
	title: string,
	valueText: () -> string,
	valueColor: (() -> Color3)?,
	progressRatio: (() -> number)?
): Frame
	return create("Frame")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(148, 56),
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Border,
			Thickness = 1,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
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
			Name = "Caption",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundTransparency = 1,
			Font = Theme.Typography.BodyFont,
			TextSize = Theme.Typography.CaptionSize,
			TextColor3 = Theme.Colors.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = title,
		}),

		create("TextLabel")({
			Name = "Value",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextColor3 = if valueColor ~= nil then valueColor else Theme.Colors.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = valueText,
		}),

		if progressRatio ~= nil
			then create("Frame")({
				Name = "GenTrack",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, 6),
				BackgroundColor3 = Theme.Colors.Background,
				BorderSizePixel = 0,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("Frame")({
					Name = "GenFill",
					Size = function()
						return UDim2.fromScale(math.clamp(progressRatio(), 0, 1), 1)
					end,
					BackgroundColor3 = Theme.Colors.Accent,
					BorderSizePixel = 0,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			})
			else nil,
	})
end

local function TopStatusBar(props: TopStatusBarProps): Frame
	local matchState = props.matchState

	return create("Frame")({
		Name = "TopStatusBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Spacing.Sm),
		Size = UDim2.new(0.96, 0, 0, 64),
		BackgroundTransparency = 1,

		create("UISizeConstraint")({
			MaxSize = Vector2.new(780, 72),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		makeStatCard("WaveCard", 1, "WAVE", function()
			local s = matchState()
			return string.format("W%d (%.1fs)", s.wave, math.max(0, s.nextWaveCountdown))
		end, nil, nil),

		makeStatCard("MobCard", 2, "MOBS", function()
			local s = matchState()
			return string.format("%d / %d", s.aliveMobs, s.mobCap)
		end, function()
			local s = matchState()
			local ratio = if s.mobCap > 0 then s.aliveMobs / s.mobCap else 0
			if ratio >= 0.85 then
				return Theme.Colors.Danger
			elseif ratio >= 0.65 then
				return Theme.Colors.Warning
			end
			return Theme.Colors.TextPrimary
		end, nil),

		makeStatCard("GoldCard", 3, "GOLD", function()
			return tostring(matchState().gold)
		end, function()
			return Theme.Colors.Warning
		end, nil),

		makeStatCard("StoneCard", 4, "LUCKY STONES", function()
			return tostring(matchState().luckyStones)
		end, function()
			return Theme.Colors.Accent
		end, function()
			return matchState().stoneGeneratorProgress
		end),
	})
end

return TopStatusBar
