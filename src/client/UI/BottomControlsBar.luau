--!strict
--#selene: allow(mixed_table)
-- Bottom primary controls: Summon, Craft Mythic, and Upgrades toggle.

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
	onCraftMythic: () -> (),
	onToggleUpgrades: () -> (),
}

local create = Vide.create

local function BottomControlsBar(props: BottomControlsBarProps): Frame
	local matchState = props.matchState

	local function summonEnabled(): boolean
		return MatchLogic.canSummon(HudHelpers.asReadView(matchState()))
	end

	local function mythicEnabled(): boolean
		return MatchLogic.canCraftMythic(HudHelpers.asReadView(matchState()))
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
			Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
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
				local readView = HudHelpers.asReadView(matchState())
				if not MatchLogic.hasAnySummonSlot(readView) then
					return "SUMMON\n(Board Full)"
				end
				return string.format("SUMMON\n%d Stones", GameConfig.SUMMON_COST)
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
			Name = "CraftMythicButton",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(200, Theme.Touch.MinTargetPx),
			BackgroundColor3 = function()
				return if mythicEnabled() then Theme.Colors.Success else Theme.Colors.SurfaceHover
			end,
			BorderSizePixel = 0,
			AutoButtonColor = mythicEnabled,
			Active = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.CaptionSize,
			TextColor3 = function()
				return if mythicEnabled()
					then Theme.Colors.Background
					else Theme.Colors.TextSecondary
			end,
			TextWrapped = true,
			Text = function()
				local flags = HudHelpers.getMythicRecipeFlags(matchState())
				if flags.canCraft then
					return "CRAFT MYTHIC X\nREADY!"
				end
				local legMark = if flags.hasLegendaryA then "[OK]" else "[--]"
				local epicMark = if flags.hasEpicA then "[OK]" else "[--]"
				local comMark = if flags.hasCommonA then "[OK]" else "[--]"
				return string.format("MYTHIC X\nLegA%s EpiA%s ComA%s", legMark, epicMark, comMark)
			end,
			Activated = function()
				if mythicEnabled() then
					props.onCraftMythic()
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
			Name = "UpgradesToggleButton",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(140, Theme.Touch.MinTargetPx),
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
