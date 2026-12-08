--!strict
--#selene: allow(mixed_table)
-- Top HUD bar: Wave & countdown, Alive Mobs / Cap (+10s Overflow warning), Board Cap, Gold, Dice,
-- Performance Mode toggle, and Return-to-HQ button.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView

export type TopStatusBarProps = {
	matchState: () -> ClientMatchView,
	performanceMode: () -> boolean,
	onTogglePerformanceMode: () -> (),
	onReturnToLobby: () -> (),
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
		Size = UDim2.fromOffset(124, 56),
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

local function makeUtilityButton(
	name: string,
	layoutOrder: number,
	textFn: () -> string,
	bgColorFn: () -> Color3,
	textColorFn: () -> Color3,
	onActivated: () -> ()
): TextButton
	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(64, 56),
		Active = true,
		BackgroundColor3 = bgColorFn,
		BorderSizePixel = 0,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = textColorFn,
		TextWrapped = true,
		Text = textFn,
		Activated = onActivated,

		create("UISizeConstraint")({
			MinSize = Vector2.new(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Border,
			Thickness = 1,
		}),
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
			MaxSize = Vector2.new(860, 72),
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
			if s.overflowCountdown > 0 then
				return string.format("OVERFLOW %.1fs!", s.overflowCountdown)
			end
			return string.format("%d / %d", s.aliveMobs, s.mobCap)
		end, function()
			local s = matchState()
			if s.overflowCountdown > 0 then
				return Theme.Colors.Danger
			end
			local ratio = if s.mobCap > 0 then s.aliveMobs / s.mobCap else 0
			if ratio >= 0.85 then
				return Theme.Colors.Danger
			elseif ratio >= 0.65 then
				return Theme.Colors.Warning
			end
			return Theme.Colors.TextPrimary
		end, nil),

		makeStatCard("UnitsCard", 3, "UNITS", function()
			local s = matchState()
			return string.format("%d / %d", s.boardUnitCount, s.boardUnitCap)
		end, function()
			local s = matchState()
			return if s.boardUnitCount >= s.boardUnitCap
				then Theme.Colors.Warning
				else Theme.Colors.TextPrimary
		end, nil),

		makeStatCard("GoldCard", 4, "GOLD", function()
			return tostring(matchState().gold)
		end, function()
			return Theme.Colors.Warning
		end, nil),

		makeStatCard("DiceCard", 5, "DICE", function()
			return tostring(matchState().dice)
		end, function()
			return Theme.Colors.Accent
		end, function()
			return matchState().diceGeneratorProgress
		end),

		makeUtilityButton("PerfModeButton", 6, function()
			return if props.performanceMode() then "PERF\nON" else "3D\nRIGS"
		end, function()
			return if props.performanceMode() then Theme.Colors.Accent else Theme.Colors.Surface
		end, function()
			return if props.performanceMode()
				then Theme.Colors.Background
				else Theme.Colors.TextPrimary
		end, props.onTogglePerformanceMode),

		makeUtilityButton("ReturnHqButton", 7, function()
			return "HQ"
		end, function()
			return Theme.Colors.SurfaceHover
		end, function()
			return Theme.Colors.TextPrimary
		end, props.onReturnToLobby),
	})
end

return TopStatusBar
