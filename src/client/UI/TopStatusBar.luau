--!strict
--#selene: allow(mixed_table)
-- Top HUD bar: Wave & clock, Alive Mobs / Cap (+ Overflow Countdown), Board Units / Cap,
-- Gold, Dice + Generator fill bar, Settings button, and optional FPS/Ping & Visual Audio Cue banners.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchRewards = require("@game/ReplicatedStorage/Shared/Modules/MatchRewards")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type TopStatusBarProps = {
	matchState: () -> MatchView,
	settings: () -> PlayerSettingsData,
	fpsPingText: () -> string,
	onToggleSettings: () -> (),
	onOpenManual: (() -> ())?,
	onReturnToLobby: (() -> ())?,
}

local create = Vide.create

local function makeStatCard(
	name: string,
	layoutOrder: number,
	title: string,
	settings: () -> PlayerSettingsData,
	valueText: () -> string,
	valueColor: (() -> Color3)?,
	progressRatio: (() -> number)?
): Frame
	return create("Frame")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(124, 58),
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
			Color = function()
				return if settings().highContrastText
					then Theme.Colors.TextPrimary
					else Theme.Colors.Border
			end,
			Thickness = function()
				return if settings().highContrastText then 2 else 1
			end,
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
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "Caption",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundTransparency = 1,
			Font = Theme.Typography.BodyFont,
			TextSize = function()
				return Theme.Typography.CaptionSize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = function()
				return if settings().highContrastText
					then Theme.Colors.TextPrimary
					else Theme.Colors.TextSecondary
			end,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = title,
		}),

		create("TextLabel")({
			Name = "Value",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = if valueColor ~= nil then valueColor else Theme.Colors.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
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
	local settings = props.settings

	return create("Frame")({
		Name = "TopStatusContainer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Spacing.Sm),
		Size = UDim2.fromScale(0.96, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,

		create("UISizeConstraint")({
			MaxSize = Vector2.new(940, 148),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("Frame")({
			Name = "TopStatusBar",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			makeStatCard("WaveCard", 1, "WAVE", settings, function()
				local s = matchState()
				local cfg = settings()
				if cfg.bannerDensity == "Compact" then
					return string.format("W%d/%d", s.wave, s.maxWaves)
				end
				if s.wave >= s.maxWaves then
					return string.format(
						"W%d/%d (%s)",
						s.wave,
						s.maxWaves,
						MatchRewards.formatDuration(s.elapsedSeconds)
					)
				end
				return string.format(
					"W%d/%d (%.1fs)",
					s.wave,
					s.maxWaves,
					math.max(0, s.nextWaveCountdown)
				)
			end, nil, nil),

			makeStatCard("MobCard", 2, "MOBS", settings, function()
				local s = matchState()
				if s.overflowCountdown > 0 then
					return string.format(
						"%d/%d (%.1fs!)",
						s.aliveMobs,
						s.mobCap,
						s.overflowCountdown
					)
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

			makeStatCard("UnitsCard", 3, "UNITS", settings, function()
				local s = matchState()
				return string.format("%d / %d", s.boardUnits, s.boardUnitCap)
			end, function()
				local s = matchState()
				if s.boardUnits >= s.boardUnitCap then
					return Theme.Colors.Danger
				elseif s.boardUnits >= s.boardUnitCap - 2 then
					return Theme.Colors.Warning
				end
				return Theme.Colors.TextPrimary
			end, nil),

			makeStatCard("GoldCard", 4, "GOLD", settings, function()
				return tostring(matchState().gold)
			end, function()
				return Theme.Colors.Warning
			end, nil),

			makeStatCard("DiceCard", 5, "DICE", settings, function()
				return tostring(matchState().dice)
			end, function()
				return Theme.Colors.Accent
			end, function()
				return matchState().diceGeneratorProgress
			end),

			if props.onOpenManual ~= nil
				then create("TextButton")({
					Name = "GuideButton",
					LayoutOrder = 6,
					Size = UDim2.fromOffset(58, 58),
					BackgroundColor3 = Theme.Colors.Surface,
					BorderSizePixel = 0,
					Active = true,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.Accent,
					TextWrapped = true,
					Text = "GUIDE\n[?]",
					Activated = function()
						if props.onOpenManual ~= nil then
							props.onOpenManual()
						end
					end,

					create("UICorner")({
						CornerRadius = Theme.Radii.Medium,
					}),

					create("UIStroke")({
						Color = Theme.Colors.Accent,
						Thickness = 1,
					}),
				})
				else nil,

			create("TextButton")({
				Name = "SettingsButton",
				LayoutOrder = 7,
				Size = UDim2.fromOffset(60, 58),
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,
				Active = true,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.CaptionSize,
				TextColor3 = Theme.Colors.TextPrimary,
				TextWrapped = true,
				Text = "SET\n[=]",
				Activated = function()
					props.onToggleSettings()
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Medium,
				}),

				create("UIStroke")({
					Color = function()
						return if settings().highContrastText
							then Theme.Colors.TextPrimary
							else Theme.Colors.Border
					end,
					Thickness = function()
						return if settings().highContrastText then 2 else 1
					end,
				}),
			}),

			if props.onReturnToLobby ~= nil
				then create("TextButton")({
					Name = "ReturnHqButton",
					LayoutOrder = 8,
					Size = UDim2.fromOffset(52, 58),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					Active = true,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.TextPrimary,
					Text = "HQ",
					Activated = function()
						if props.onReturnToLobby ~= nil then
							props.onReturnToLobby()
						end
					end,

					create("UICorner")({
						CornerRadius = Theme.Radii.Medium,
					}),

					create("UIStroke")({
						Color = Theme.Colors.Border,
						Thickness = 1,
					}),
				})
				else nil,
		}),

		-- Overflow Countdown alert banner (also serves as Visual Audio Cue)
		create("Frame")({
			Name = "OverflowAlertBanner",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 32),
			Visible = function()
				local s = matchState()
				return s.status == "Active" and s.overflowCountdown > 0
			end,
			BackgroundColor3 = Theme.Colors.Danger,
			BackgroundTransparency = function()
				return if settings().reducedMotion then 0.25 else 0.1
			end,
			BorderSizePixel = 0,

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),

			create("TextLabel")({
				Name = "AlertText",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Font = Theme.Typography.HeadingFont,
				TextSize = function()
					return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
				end,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					local s = matchState()
					local prefix = if settings().visualAudioCues then "[ALARM] " else ""
					return string.format(
						"%sMOB CAP OVERFLOW — CLEAR BELOW %d IN %.1fs!",
						prefix,
						s.mobCap,
						math.max(0, s.overflowCountdown)
					)
				end,
			}),
		}),

		-- Optional lightweight FPS / Ping telemetry strip
		create("Frame")({
			Name = "FpsPingRow",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 22),
			Visible = function()
				return settings().showFpsPing
			end,
			BackgroundTransparency = 1,

			create("TextLabel")({
				Name = "FpsPingLabel",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(150, 22),
				BackgroundColor3 = Theme.Colors.Surface,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Font = Theme.Typography.MonoFont,
				TextSize = Theme.Typography.CaptionSize,
				TextColor3 = Theme.Colors.Accent,
				Text = props.fpsPingText,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),
			}),
		}),
	})
end

return TopStatusBar
