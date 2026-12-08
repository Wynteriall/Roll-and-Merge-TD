--!strict
-- Thin UI helpers: bridges ClientMatchView into shared MatchLogic queries,
-- provides reactive story control unwrapping (UI Labs + UiStoryMounter), and mock story data.

local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView
type MatchReadView = MatchTypes.MatchReadView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId

export type ChampionRecipeFlags = {
	hasLegendaryA: boolean,
	hasEpicA: boolean,
	hasCommonA: boolean,
	canCraft: boolean,
}

export type BoardSummary = {
	totalUnits: number,
	occupiedTiles: number,
	highestRarity: string,
	totalUpgradeLevels: number,
}

local RARITY_RANK: { [Rarity]: number } = {
	Common = 1,
	Rare = 2,
	Epic = 3,
	Legendary = 4,
	Champion = 5,
}

local HudHelpers = {}

function HudHelpers.asReadView(view: ClientMatchView): MatchReadView
	return view :: any
end

function HudHelpers.getChampionRecipeFlags(view: ClientMatchView): ChampionRecipeFlags
	local readView = HudHelpers.asReadView(view)
	local status = MatchLogic.getChampionRecipeStatus(readView)
	return {
		hasLegendaryA = status["LegendaryA" :: UnitId] == true,
		hasEpicA = status["EpicA" :: UnitId] == true,
		hasCommonA = status["CommonA" :: UnitId] == true,
		canCraft = MatchLogic.canCraftChampion(readView),
	}
end

function HudHelpers.summarizeBoard(view: ClientMatchView): BoardSummary
	local totalUnits = 0
	local occupiedTiles = 0
	local bestRank = 0
	local highestRarity = "None"

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = view.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			occupiedTiles += 1
			totalUnits += tile.count
			local unitId: UnitId = tile.unitId
			local rarity: Rarity = GameConfig.getUnitDef(unitId).rarity
			local rank = RARITY_RANK[rarity] or 0
			if rank > bestRank then
				bestRank = rank
				highestRarity = rarity
			end
		end
	end

	local upg = view.upgrades
	local upgradesBought = (upg.DiceGenerator - 1)
		+ (upg.SummonOdds - 1)
		+ (upg.BaseDamage - 1)
		+ (upg.HighTierDamage - 1)

	return {
		totalUnits = totalUnits,
		occupiedTiles = occupiedTiles,
		highestRarity = highestRarity,
		totalUpgradeLevels = math.max(0, upgradesBought),
	}
end

function HudHelpers.readControl<T>(control: any, fallback: T): T
	if type(control) == "function" then
		local value = control()
		if value ~= nil then
			return value :: T
		end
		return fallback
	end
	if control ~= nil then
		return control :: T
	end
	return fallback
end

function HudHelpers.createMockSettings(): PlayerSettingsData
	return PlayerSettings.createDefault()
end

function HudHelpers.createMockView(): ClientMatchView
	return {
		synced = true,
		status = "Active",
		endReason = "None",
		wave = 12,
		maxWaves = GameConfig.MAX_WAVES,
		elapsedSeconds = 185,
		nextWaveCountdown = 6.4,
		overflowCountdown = 0,
		gold = 145,
		dice = 32,
		diceGeneratorProgress = 0.65,
		upgrades = {
			DiceGenerator = 2,
			SummonOdds = 3,
			BaseDamage = 2,
			HighTierDamage = 1,
		},
		aliveMobs = 18,
		mobCap = GameConfig.MOB_CAP,
		boardUnits = 7,
		boardUnitCap = GameConfig.BOARD_UNIT_CAP,
		tiles = {
			[1] = { unitId = "CommonA", count = 3, attackCooldown = 0 },
			[2] = { unitId = "EpicA", count = 1, attackCooldown = 0 },
			[3] = { unitId = "LegendaryA", count = 1, attackCooldown = 0 },
			[8] = { unitId = "RareB", count = 2, attackCooldown = 0 },
		},
	}
end

return HudHelpers
