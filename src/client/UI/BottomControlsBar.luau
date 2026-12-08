--!strict
--#selene: allow(mixed_table)
-- Bottom primary controls: Summon (Dice), Champions status slot, and Upgrades toggle.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchStateController = require("../Controllers/MatchStateController")
local HudHelpers = require("./HudHelpers")

type ClientMatchView = MatchStateController.ClientMatchView

export type BottomControlsBarProps = {
	matchState: () -> ClientMatchView,
	upgradesOpen: () -> boolean,
	onSummon: () -> (),
	onToggleUpgrades: () -> (),
}

local create = Vide.create

local function BottomControlsBar(props: BottomControlsBarProps): Frame
	local matchState = props.matchState

	local function summonEnabled(): boolean
		return MatchLogic.canSummon(HudHelpers.asReadView(matchState()))
	end

	return create("Frame")({
		Name = "BottomControlsBar",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 68),
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,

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
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextButton")({
			Name = "SummonButton",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(200, Theme.Touch.MinTargetPx),
			BackgroundColor3 = function()
				return if summonEnabled() then Theme.Colors.Accent else Theme.Colors.SurfaceHover
			end,
			BorderSizePixel = 0,
			AutoButtonColor = summonEnabled,
			Active = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextColor3 = function()
				return if summonEnabled()
					then Theme.Colors.Background
					else Theme.Colors.TextSecondary
			end,
			TextWrapped = true,
			Text = function()
				local s = matchState()
				if s.boardUnitCount >= s.boardUnitCap then
					return string.format("SUMMON\n(Cap %d/%d)", s.boardUnitCount, s.boardUnitCap)
				end
				local readView = HudHelpers.asReadView(s)
				if not MatchLogic.hasAnySummonSlot(readView) then
					return "SUMMON\n(Board Full)"
				end
				return string.format("SUMMON\n%d Dice", GameConfig.SUMMON_COST)
			end,
			Activated = function()
				if summonEnabled() then
					props.onSummon()
				end
			end,

			create("UIFlexItem")({
				FlexMode = Enum.UIFlexMode.Fill,
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Border,
				Thickness = 1,
			}),
		}),

		create("TextButton")({
			Name = "ChampionsSoonButton",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
			BackgroundColor3 = Theme.Colors.SurfaceHover,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Active = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.CaptionSize,
			TextColor3 = Theme.Colors.TextSecondary,
			TextWrapped = true,
			Text = "CHAMPIONS\n(Coming Soon)",

			create("UIFlexItem")({
				FlexMode = Enum.UIFlexMode.Fill,
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Border,
				Thickness = 1,
			}),
		}),

		create("TextButton")({
			Name = "UpgradesToggleButton",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(148, Theme.Touch.MinTargetPx),
			BackgroundColor3 = function()
				return if props.upgradesOpen()
					then Theme.Colors.Warning
					else Theme.Colors.SurfaceHover
			end,
			BorderSizePixel = 0,
			Active = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextColor3 = function()
				return if props.upgradesOpen()
					then Theme.Colors.Background
					else Theme.Colors.TextPrimary
			end,
			Text = function()
				return if props.upgradesOpen() then "UPGRADES v" else "UPGRADES ^"
			end,
			Activated = function()
				props.onToggleUpgrades()
			end,

			create("UIFlexItem")({
				FlexMode = Enum.UIFlexMode.Fill,
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Border,
				Thickness = 1,
			}),
		}),
	})
end

return BottomControlsBar
