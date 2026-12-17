--!strict
--#selene: allow(mixed_table)
-- Selected tile action bar: displays selected unit info + Merge, Peel-Reroll, and Sell buttons
-- with mobile-safe double-tap confirmation guards from PlayerSettings.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local KeywordRegistry = require("@game/ReplicatedStorage/Shared/Modules/KeywordRegistry")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local UnitCatalog = require("@game/ReplicatedStorage/Shared/Modules/UnitCatalog")
local KeywordChip = require("./KeywordChip")

type UnitId = MatchTypes.UnitId
type MatchView = MatchViewCodec.MatchView
type TileView = MatchViewCodec.TileView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type SelectedTileBarProps = {
	matchState: () -> MatchView,
	selectedTile: () -> number?,
	settings: () -> PlayerSettingsData,
	onInspectKeyword: ((string) -> ())?,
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
	accentColor: () -> Color3,
	onActivated: () -> ()
): TextButton
	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(124, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if enabledFn() then accentColor() else Theme.Colors.Surface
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

		create("UISizeConstraint")({
			MinSize = Vector2.new(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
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
	local settings = props.settings

	local confirmAction = Vide.source(nil :: ("Sell" | "Peel")?)
	local confirmTile = Vide.source(nil :: number?)

	local function clearConfirm(): ()
		confirmAction(nil)
		confirmTile(nil)
	end

	local function isConfirming(action: "Sell" | "Peel", tileIdx: number?): boolean
		return tileIdx ~= nil and confirmAction() == action and confirmTile() == tileIdx
	end

	local function getSelectedTileInfo(): (number?, TileView?)
		local idx = selectedTile()
		if idx == nil then
			return nil, nil
		end
		local tile = matchState().tiles[idx]
		return idx, tile
	end

	local selectedUnitKeywords = Vide.derive(function(): { string }
		local _, tile = getSelectedTileInfo()
		if tile == nil then
			return {}
		end
		return KeywordRegistry.getUnitKeywordIds(tile.unitId)
	end)

	return create("Frame")({
		Name = "SelectedTileBar",
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = function()
			local idx, tile = getSelectedTileInfo()
			return idx ~= nil and tile ~= nil and matchState().status == "Active"
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BorderSizePixel = 0,

		create("UISizeConstraint")({
			MinSize = Vector2.new(0, 68),
			MaxSize = Vector2.new(820, 140),
		}),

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
			Wraps = true,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "UnitSummary",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(162, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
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
				local tag = if settings().shapeBadges
					then PlayerSettings.getRarityShapeTag(def.rarity) .. " "
					else ""
				local kitTag = if def.skillName ~= nil
					then string.format(
						"%s (%d%%)",
						def.skillName,
						math.floor(tile.leadEnergyRatio * 100 + 0.5)
					)
					elseif def.passiveName ~= nil then def.passiveName
					else def.primarySpec
				return string.format(
					"%s%s x%d · %s\n%s · %s",
					tag,
					def.displayName,
					tile.count,
					def.damageType,
					def.faction,
					kitTag
				)
			end,
		}),

		if props.onInspectKeyword ~= nil
			then KeywordChip({
				keywordId = function()
					return selectedUnitKeywords()[1] or "Physical"
				end,
				settings = settings,
				onInspectKeyword = props.onInspectKeyword,
				layoutOrder = 10,
				useShortLabel = true,
				minWidth = 54,
			})
			else nil,

		if props.onInspectKeyword ~= nil
			then KeywordChip({
				keywordId = function()
					local ids = selectedUnitKeywords()
					return ids[3] or ids[2] or "Single"
				end,
				settings = settings,
				onInspectKeyword = props.onInspectKeyword,
				layoutOrder = 11,
				useShortLabel = true,
				minWidth = 54,
			})
			else nil,

		makeActionButton("MergeButton", 2, function()
			local _, tile = getSelectedTileInfo()
			if tile ~= nil then
				local def = GameConfig.getUnitDef(tile.unitId)
				local nextRarity: MatchTypes.Rarity? = GameConfig.NEXT_MERGE_RARITY[def.rarity]
				if nextRarity ~= nil and not UnitCatalog.hasRarityPool(nextRarity) then
					return "MERGE\n(Rare Soon)"
				end
			end
			return "MERGE\n(x3 -> Next)"
		end, function()
			local idx = selectedTile()
			return idx ~= nil and MatchLogic.canMergeTile(matchState(), idx)
		end, function()
			return Theme.Colors.Success
		end, function()
			local idx = selectedTile()
			clearConfirm()
			if idx ~= nil then
				props.onMerge(idx)
			end
		end),

		makeActionButton("PeelRerollButton", 3, function()
			local idx, tile = getSelectedTileInfo()
			if tile == nil then
				return "REROLL"
			end
			if isConfirming("Peel", idx) then
				return "TAP AGAIN\nCONFIRM REROLL"
			end
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local cost = GameConfig.PEEL_REROLL_COST_BY_RARITY[def.rarity]
			if cost == nil then
				return "REROLL\n(N/A)"
			end
			return string.format("PEEL REROLL\n-%d Dice", cost)
		end, function()
			local idx = selectedTile()
			return idx ~= nil and MatchLogic.canPeelRerollTile(matchState(), idx)
		end, function()
			local idx = selectedTile()
			return if isConfirming("Peel", idx) then Theme.Colors.Warning else Theme.Colors.Accent
		end, function()
			local idx, tile = getSelectedTileInfo()
			if idx == nil or tile == nil then
				return
			end
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			if
				PlayerSettings.requiresPeelConfirmation(settings(), def.rarity)
				and not isConfirming("Peel", idx)
			then
				confirmAction("Peel")
				confirmTile(idx)
				return
			end
			clearConfirm()
			props.onPeelReroll(idx)
		end),

		makeActionButton("SellButton", 4, function()
			local idx, tile = getSelectedTileInfo()
			if tile == nil then
				return "SELL"
			end
			if isConfirming("Sell", idx) then
				return "TAP AGAIN\nCONFIRM SELL"
			end
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local refund = GameConfig.SELL_REFUND_BY_RARITY[def.rarity]
			return string.format("SELL 1\n+%d Dice", refund)
		end, function()
			local idx, tile = getSelectedTileInfo()
			return idx ~= nil and tile ~= nil and matchState().status == "Active"
		end, function()
			local idx = selectedTile()
			return if isConfirming("Sell", idx) then Theme.Colors.Warning else Theme.Colors.Danger
		end, function()
			local idx, tile = getSelectedTileInfo()
			if idx == nil or tile == nil then
				return
			end
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			if
				PlayerSettings.requiresSellConfirmation(settings(), def.rarity)
				and not isConfirming("Sell", idx)
			then
				confirmAction("Sell")
				confirmTile(idx)
				return
			end
			clearConfirm()
			props.onSell(idx)
		end),
	})
end

return SelectedTileBar
