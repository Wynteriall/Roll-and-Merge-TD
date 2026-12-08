--!strict
--#selene: allow(mixed_table)
-- Selected tile action bar: displays unit identity, faction/damage type, kit & Energy %,
-- plus Merge (auto-enabled when next rarity unlocks), Peel-Reroll, and Sell buttons.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local UnitCatalog = require("@game/ReplicatedStorage/Shared/Modules/UnitCatalog")
local MatchStateController = require("../Controllers/MatchStateController")
local HudHelpers = require("./HudHelpers")

type UnitId = MatchTypes.UnitId
type ClientMatchView = MatchStateController.ClientMatchView

export type SelectedTileBarProps = {
	matchState: () -> ClientMatchView,
	selectedTile: () -> number?,
	onMerge: (number) -> (),
	onPeelReroll: (number) -> (),
	onSell: (number) -> (),
}

local create = Vide.create

local function makeActionButton(
	name: string,
	layoutOrder: number,
	labelText: () -> string,
	enabledFn: () -> boolean,
	accentColor: Color3,
	onActivated: () -> ()
): TextButton
	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(118, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if enabledFn() then accentColor else Theme.Colors.Surface
		end,
		BorderSizePixel = 0,
		AutoButtonColor = function()
			return enabledFn()
		end,
		Active = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = function()
			return if enabledFn() then Theme.Colors.Background else Theme.Colors.TextSecondary
		end,
		TextWrapped = true,
		Text = labelText,
		Activated = function()
			if enabledFn() then
				onActivated()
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

local function SelectedTileBar(props: SelectedTileBarProps): Frame
	local matchState = props.matchState
	local selectedTile = props.selectedTile

	local function getSelectedTileInfo(): (number?, MatchStateController.ClientTileView?)
		local idx = selectedTile()
		if idx == nil then
			return nil, nil
		end
		local tile = matchState().tiles[idx]
		return idx, tile
	end

	return create("Frame")({
		Name = "SelectedTileBar",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 76),
		Visible = function()
			local idx, tile = getSelectedTileInfo()
			return idx ~= nil and tile ~= nil and matchState().status == "Active"
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Accent,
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

		create("TextLabel")({
			Name = "UnitSummary",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(220, 60),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.CaptionSize,
			TextColor3 = Theme.Colors.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = function()
				local _, tile = getSelectedTileInfo()
				if tile == nil then
					return ""
				end
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local kitTag = if def.skillName ~= nil
					then string.format(
						"%s (%d%%)",
						def.skillName,
						math.floor(tile.leadEnergyRatio * 100 + 0.5)
					)
					elseif def.passiveName ~= nil then def.passiveName
					else def.primarySpec
				return string.format(
					"%s x%d · %s\n%s · %s",
					def.displayName,
					tile.count,
					def.damageType,
					def.faction,
					kitTag
				)
			end,
		}),

		makeActionButton(
			"MergeButton",
			2,
			function()
				local _, tile = getSelectedTileInfo()
				if tile ~= nil then
					local def = GameConfig.getUnitDef(tile.unitId)
					local nextRarity: MatchTypes.Rarity? = GameConfig.NEXT_MERGE_RARITY[def.rarity]
					if nextRarity ~= nil and not UnitCatalog.hasRarityPool(nextRarity) then
						return "MERGE\n(Rare Soon)"
					end
				end
				return "MERGE\n(x3 -> Next)"
			end,
			function()
				local idx = selectedTile()
				return idx ~= nil
					and MatchLogic.canMergeTile(HudHelpers.asReadView(matchState()), idx)
			end,
			Theme.Colors.Success,
			function()
				local idx = selectedTile()
				if idx ~= nil then
					props.onMerge(idx)
				end
			end
		),

		makeActionButton(
			"PeelRerollButton",
			3,
			function()
				local _, tile = getSelectedTileInfo()
				if tile == nil then
					return "REROLL"
				end
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local cost = GameConfig.PEEL_REROLL_COST_BY_RARITY[def.rarity]
				if cost == nil then
					return "REROLL\n(N/A)"
				end
				return string.format("PEEL REROLL\n-%d Dice", cost)
			end,
			function()
				local idx = selectedTile()
				return idx ~= nil
					and MatchLogic.canPeelRerollTile(HudHelpers.asReadView(matchState()), idx)
			end,
			Theme.Colors.Accent,
			function()
				local idx = selectedTile()
				if idx ~= nil then
					props.onPeelReroll(idx)
				end
			end
		),

		makeActionButton(
			"SellButton",
			4,
			function()
				local _, tile = getSelectedTileInfo()
				if tile == nil then
					return "SELL"
				end
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local refund = GameConfig.SELL_REFUND_BY_RARITY[def.rarity]
				return string.format("SELL 1\n+%d Dice", refund)
			end,
			function()
				local idx, tile = getSelectedTileInfo()
				return idx ~= nil and tile ~= nil and matchState().status == "Active"
			end,
			Theme.Colors.Danger,
			function()
				local idx = selectedTile()
				if idx ~= nil then
					props.onSell(idx)
				end
			end
		),
	})
end

return SelectedTileBar
