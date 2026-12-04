--!strict
-- Pure client-side HUD state queries derived from GameConfig and ClientMatchView.

local GameConfig = require("@shared/Modules/GameConfig")
local MatchTypes = require("@shared/Modules/MatchTypes")
local MatchStateController = require("../Controllers/MatchStateController")

type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type ClientMatchView = MatchStateController.ClientMatchView

export type MythicRecipeFlags = {
	hasLegendaryA: boolean,
	hasEpicA: boolean,
	hasCommonA: boolean,
	canCraft: boolean,
}

local HudHelpers = {}

function HudHelpers.isBoardFull(view: ClientMatchView): boolean
	for i = 1, GameConfig.GRID_SIZE do
		if view.tiles[i] == nil then
			return false
		end
	end
	return true
end

function HudHelpers.hasSummonSlot(view: ClientMatchView): boolean
	if not HudHelpers.isBoardFull(view) then
		return true
	end
	for i = 1, GameConfig.GRID_SIZE do
		local tile = view.tiles[i]
		if tile ~= nil then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			if def.rarity ~= "Mythic" and tile.count < def.maxStack then
				return true
			end
		end
	end
	return false
end

function HudHelpers.canSummon(view: ClientMatchView): boolean
	return view.status == "Active"
		and view.luckyStones >= GameConfig.SUMMON_COST
		and HudHelpers.hasSummonSlot(view)
end

function HudHelpers.canMergeTile(view: ClientMatchView, tileIdx: number): boolean
	if view.status ~= "Active" then
		return false
	end
	local tile = view.tiles[tileIdx]
	if tile == nil or tile.count ~= 3 then
		return false
	end
	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	return GameConfig.getNextMergeRarity(def.rarity) ~= nil
end

function HudHelpers.canPeelRerollTile(view: ClientMatchView, tileIdx: number): boolean
	if view.status ~= "Active" then
		return false
	end
	local tile = view.tiles[tileIdx]
	if tile == nil then
		return false
	end
	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	local cost = GameConfig.PEEL_REROLL_COST_BY_RARITY[def.rarity]
	if cost == nil or view.luckyStones < cost then
		return false
	end
	if tile.count >= 2 and HudHelpers.isBoardFull(view) then
		return false
	end
	return true
end

function HudHelpers.getMythicRecipeFlags(view: ClientMatchView): MythicRecipeFlags
	local hasLegendaryA = false
	local hasEpicA = false
	local hasCommonA = false
	for i = 1, GameConfig.GRID_SIZE do
		local tile = view.tiles[i]
		if tile ~= nil and tile.count >= 1 then
			if tile.unitId == "LegendaryA" then
				hasLegendaryA = true
			elseif tile.unitId == "EpicA" then
				hasEpicA = true
			elseif tile.unitId == "CommonA" then
				hasCommonA = true
			end
		end
	end
	return {
		hasLegendaryA = hasLegendaryA,
		hasEpicA = hasEpicA,
		hasCommonA = hasCommonA,
		canCraft = view.status == "Active" and hasLegendaryA and hasEpicA and hasCommonA,
	}
end

function HudHelpers.getUpgradeLevel(view: ClientMatchView, track: UpgradeTrack): number
	if track == "StoneGenerator" then
		return view.upgrades.StoneGenerator
	elseif track == "SummonOdds" then
		return view.upgrades.SummonOdds
	elseif track == "BaseDamage" then
		return view.upgrades.BaseDamage
	end
	return view.upgrades.HighTierDamage
end

function HudHelpers.canAffordUpgrade(view: ClientMatchView, track: UpgradeTrack): boolean
	if view.status ~= "Active" then
		return false
	end
	local level = HudHelpers.getUpgradeLevel(view, track)
	local cost = GameConfig.getUpgradeCost(track, level)
	if cost == nil then
		return false
	end
	local currency = GameConfig.UPGRADE_CURRENCY[track]
	if currency == "Gold" then
		return view.gold >= cost
	end
	return view.luckyStones >= cost
end

function HudHelpers.createMockView(): ClientMatchView
	return {
		synced = true,
		status = "Active",
		wave = 4,
		nextWaveCountdown = 6.4,
		gold = 145,
		luckyStones = 32,
		stoneGeneratorProgress = 0.65,
		upgrades = {
			StoneGenerator = 2,
			SummonOdds = 3,
			BaseDamage = 2,
			HighTierDamage = 1,
		},
		aliveMobs = 18,
		mobCap = GameConfig.MOB_CAP,
		tiles = {
			[1] = { unitId = "CommonA", count = 3 },
			[2] = { unitId = "EpicA", count = 1 },
			[3] = { unitId = "LegendaryA", count = 1 },
			[8] = { unitId = "RareB", count = 2 },
		},
	}
end

return HudHelpers
