--!strict
--#selene: allow(mixed_table)
-- Loss & Restart / Return-to-HQ overlay displayed when the 10s Mob Cap Overflow expires.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView

export type LossOverlayProps = {
	matchState: () -> ClientMatchView,
	onRestart: () -> (),
	onReturnToLobby: () -> (),
}

local create = Vide.create

local function LossOverlay(props: LossOverlayProps): Frame
	local matchState = props.matchState

	return create("Frame")({
		Name = "LossOverlay",
		Size = UDim2.fromScale(1, 1),
		Visible = function()
			return matchState().status == "Lost"
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 20,

		create("Frame")({
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(360, 256),
			BackgroundColor3 = Theme.Colors.Surface,
			BorderSizePixel = 0,

			create("UICorner")({
				CornerRadius = Theme.Radii.Large,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Danger,
				Thickness = 2,
			}),

			create("UIPadding")({
				PaddingLeft = UDim.new(0, Theme.Spacing.Lg),
				PaddingRight = UDim.new(0, Theme.Spacing.Lg),
				PaddingTop = UDim.new(0, Theme.Spacing.Lg),
				PaddingBottom = UDim.new(0, Theme.Spacing.Lg),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextLabel")({
				Name = "Title",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.TitleSize,
				TextColor3 = Theme.Colors.Danger,
				Text = "DEFEAT - MOB CAP OVERFLOW",
			}),

			create("TextLabel")({
				Name = "WaveSummary",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					local s = matchState()
					return string.format(
						"Final Wave Reached: %d (%d/%d Mobs)",
						s.wave,
						s.aliveMobs,
						s.mobCap
					)
				end,
			}),

			create("TextButton")({
				Name = "RestartButton",
				LayoutOrder = 3,
				Size = UDim2.new(0.86, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.Accent,
				BorderSizePixel = 0,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.Background,
				Text = "RESTART MATCH",
				Activated = function()
					props.onRestart()
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Medium,
				}),
			}),

			create("TextButton")({
				Name = "ReturnToHqButton",
				LayoutOrder = 4,
				Size = UDim2.new(0.86, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.SurfaceHover,
				BorderSizePixel = 0,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = "RETURN TO HQ",
				Activated = function()
					props.onReturnToLobby()
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Medium,
				}),

				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),
			}),
		}),
	})
end

return LossOverlay
