--!strict
--#selene: allow(mixed_table)
-- Compact 4-track Upgrades panel: Dice Generator, Summon Odds, Base Damage, High-Tier Damage.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchStateController = require("../Controllers/MatchStateController")
local HudHelpers = require("./HudHelpers")

type UpgradeTrack = MatchTypes.UpgradeTrack
type ClientMatchView = MatchStateController.ClientMatchView

export type UpgradesPanelProps = {
	matchState: () -> ClientMatchView,
	visible: () -> boolean,
	onPurchaseUpgrade: (UpgradeTrack) -> (),
}

local create = Vide.create

local function makeUpgradeButton(
	name: string,
	layoutOrder: number,
	track: UpgradeTrack,
	title: string,
	matchState: () -> ClientMatchView,
	statFormatter: (number) -> string,
	onPurchase: (UpgradeTrack) -> ()
): TextButton
	local currency = GameConfig.UPGRADE_CURRENCY[track]
	local currencyLabel = if currency == "Gold" then "Gold" else "Dice"
	local activeColor = if currency == "Gold" then Theme.Colors.Warning else Theme.Colors.Accent

	local function isEnabled(): boolean
		return MatchLogic.canPurchaseUpgrade(HudHelpers.asReadView(matchState()), track)
	end

	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(156, 62),
		BackgroundColor3 = function()
			return if isEnabled() then activeColor else Theme.Colors.SurfaceHover
		end,
		BorderSizePixel = 0,
		AutoButtonColor = isEnabled,
		Active = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = function()
			return if isEnabled() then Theme.Colors.Background else Theme.Colors.TextSecondary
		end,
		TextWrapped = true,
		Text = function()
			if not MatchLogic.isUpgradeTrackUnlocked(track) then
				local lockNote = if track == "SummonOdds" then "Rare Soon" else "Leg+ Soon"
				return string.format("%s\n(%s)", title, lockNote)
			end
			local readView = HudHelpers.asReadView(matchState())
			local level = MatchLogic.getUpgradeLevel(readView, track) or 1
			local cost = GameConfig.getUpgradeCost(track, level)
			local statText = statFormatter(level)
			if cost == nil then
				return string.format("%s\nLv%d MAX (%s)", title, level, statText)
			end
			return string.format("%s Lv%d\n%s | %d %s", title, level, statText, cost, currencyLabel)
		end,
		Activated = function()
			if isEnabled() then
				onPurchase(track)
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
	})
end

local function UpgradesPanel(props: UpgradesPanelProps): Frame
	local matchState = props.matchState

	return create("Frame")({
		Name = "UpgradesPanel",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 78),
		Visible = props.visible,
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

		makeUpgradeButton(
			"DiceGenUpgrade",
			1,
			"DiceGenerator",
			"Dice Gen",
			matchState,
			function(level: number): string
				return string.format("%.2f/s", GameConfig.getDiceGeneratorRate(level))
			end,
			props.onPurchaseUpgrade
		),

		makeUpgradeButton(
			"SummonOddsUpgrade",
			2,
			"SummonOdds",
			"Summon Odds",
			matchState,
			function(level: number): string
				local w = GameConfig.getSummonWeights(level)
				return string.format("L %.1f%%", w.Legendary)
			end,
			props.onPurchaseUpgrade
		),

		makeUpgradeButton(
			"BaseDamageUpgrade",
			3,
			"BaseDamage",
			"Base DMG",
			matchState,
			function(level: number): string
				return string.format("x%.2f C/R/E", GameConfig.getBaseDamageMultiplier(level))
			end,
			props.onPurchaseUpgrade
		),

		makeUpgradeButton(
			"HighTierDamageUpgrade",
			4,
			"HighTierDamage",
			"High DMG",
			matchState,
			function(level: number): string
				return string.format("x%.2f L/Ch", GameConfig.getHighTierDamageMultiplier(level))
			end,
			props.onPurchaseUpgrade
		),
	})
end

return UpgradesPanel
