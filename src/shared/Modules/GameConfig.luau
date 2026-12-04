--!strict
-- Centralized placeholder balance numbers, unit definitions, upgrade curves,
-- and wave/combat constants for the Level 0 Roll & Merge TD MVP.

local MatchTypes = require("./MatchTypes")

type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type UpgradeCurrency = MatchTypes.UpgradeCurrency
type UnitDefinition = MatchTypes.UnitDefinition

export type SummonWeightRow = {
	Common: number,
	Rare: number,
	Epic: number,
	Legendary: number,
}

local GameConfig = {}

GameConfig.GRID_COLS = 6
GameConfig.GRID_ROWS = 3
GameConfig.GRID_SIZE = GameConfig.GRID_COLS * GameConfig.GRID_ROWS

GameConfig.STARTING_LUCKY_STONES = 40
GameConfig.STARTING_GOLD = 0
GameConfig.SUMMON_COST = 10

GameConfig.MAX_UPGRADE_LEVEL = 10

GameConfig.INITIAL_WAVE_PREP_SECONDS = 3
GameConfig.WAVE_INTERVAL_SECONDS = 10
GameConfig.ENEMIES_PER_WAVE = 10
GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS = 0.5
GameConfig.MOB_CAP = 60

GameConfig.WAVE_SPAWN_GOLD_BASE = 20
GameConfig.WAVE_SPAWN_GOLD_PER_WAVE = 5
GameConfig.KILL_GOLD_BASE = 3
GameConfig.KILL_GOLD_PER_WAVE = 0.5
GameConfig.ENEMY_BASE_HP = 45
GameConfig.ENEMY_HP_GROWTH = 1.22
GameConfig.ENEMY_BASE_SPEED = 14

local RARITY_ORDER: { Rarity } = {
	"Common",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
}
GameConfig.RARITY_ORDER = RARITY_ORDER

local RARITY_COLORS: { [Rarity]: MatchTypes.RgbColor } = {
	Common = { r = 170, g = 180, b = 195 },
	Rare = { r = 74, g = 158, b = 255 },
	Epic = { r = 178, g = 92, b = 245 },
	Legendary = { r = 248, g = 186, b = 52 },
	Mythic = { r = 242, g = 76, b = 108 },
}
GameConfig.RARITY_COLORS = RARITY_COLORS

local MAX_STACK_BY_RARITY: { [Rarity]: number } = {
	Common = 3,
	Rare = 3,
	Epic = 3,
	Legendary = 1,
	Mythic = 1,
}
GameConfig.MAX_STACK_BY_RARITY = MAX_STACK_BY_RARITY

local SELL_REFUND_BY_RARITY: { [Rarity]: number } = {
	Common = 2,
	Rare = 4,
	Epic = 6,
	Legendary = 8,
	Mythic = 10,
}
GameConfig.SELL_REFUND_BY_RARITY = SELL_REFUND_BY_RARITY

local PEEL_REROLL_COST_BY_RARITY: { [Rarity]: number } = {
	Common = 3,
	Rare = 5,
	Epic = 8,
	Legendary = 12,
}
GameConfig.PEEL_REROLL_COST_BY_RARITY = PEEL_REROLL_COST_BY_RARITY

local NEXT_MERGE_RARITY: { [Rarity]: Rarity? } = {
	Common = "Rare",
	Rare = "Epic",
	Epic = "Legendary",
}
GameConfig.NEXT_MERGE_RARITY = NEXT_MERGE_RARITY

local UNITS_BY_RARITY: { [Rarity]: { UnitId } } = {
	Common = { "CommonA", "CommonB", "CommonC" },
	Rare = { "RareA", "RareB", "RareC" },
	Epic = { "EpicA", "EpicB", "EpicC" },
	Legendary = { "LegendaryA", "LegendaryB", "LegendaryC" },
	Mythic = { "MythicX" },
}
GameConfig.UNITS_BY_RARITY = UNITS_BY_RARITY

local MYTHIC_RESULT_UNIT: UnitId = "MythicX"
GameConfig.MYTHIC_RESULT_UNIT = MYTHIC_RESULT_UNIT

local MYTHIC_RECIPE: { UnitId } = {
	"LegendaryA",
	"EpicA",
	"CommonA",
}
GameConfig.MYTHIC_RECIPE = MYTHIC_RECIPE

local UNITS: { [UnitId]: UnitDefinition } = {
	CommonA = {
		id = "CommonA",
		rarity = "Common",
		maxStack = 3,
		damage = 10,
		attackRate = 1.0,
		range = 18,
		color = { r = 178, g = 190, b = 205 },
	},
	CommonB = {
		id = "CommonB",
		rarity = "Common",
		maxStack = 3,
		damage = 8,
		attackRate = 1.25,
		range = 20,
		color = { r = 148, g = 165, b = 185 },
	},
	CommonC = {
		id = "CommonC",
		rarity = "Common",
		maxStack = 3,
		damage = 12,
		attackRate = 0.85,
		range = 16,
		color = { r = 200, g = 205, b = 185 },
	},
	RareA = {
		id = "RareA",
		rarity = "Rare",
		maxStack = 3,
		damage = 24,
		attackRate = 1.1,
		range = 20,
		color = { r = 68, g = 152, b = 250 },
	},
	RareB = {
		id = "RareB",
		rarity = "Rare",
		maxStack = 3,
		damage = 20,
		attackRate = 1.35,
		range = 22,
		color = { r = 52, g = 196, b = 235 },
	},
	RareC = {
		id = "RareC",
		rarity = "Rare",
		maxStack = 3,
		damage = 28,
		attackRate = 0.95,
		range = 18,
		color = { r = 84, g = 118, b = 245 },
	},
	EpicA = {
		id = "EpicA",
		rarity = "Epic",
		maxStack = 3,
		damage = 58,
		attackRate = 1.2,
		range = 22,
		color = { r = 176, g = 88, b = 245 },
	},
	EpicB = {
		id = "EpicB",
		rarity = "Epic",
		maxStack = 3,
		damage = 48,
		attackRate = 1.45,
		range = 24,
		color = { r = 212, g = 84, b = 220 },
	},
	EpicC = {
		id = "EpicC",
		rarity = "Epic",
		maxStack = 3,
		damage = 68,
		attackRate = 1.0,
		range = 20,
		color = { r = 132, g = 86, b = 240 },
	},
	LegendaryA = {
		id = "LegendaryA",
		rarity = "Legendary",
		maxStack = 1,
		damage = 150,
		attackRate = 1.35,
		range = 25,
		color = { r = 248, g = 186, b = 52 },
	},
	LegendaryB = {
		id = "LegendaryB",
		rarity = "Legendary",
		maxStack = 1,
		damage = 130,
		attackRate = 1.6,
		range = 27,
		color = { r = 252, g = 142, b = 46 },
	},
	LegendaryC = {
		id = "LegendaryC",
		rarity = "Legendary",
		maxStack = 1,
		damage = 175,
		attackRate = 1.15,
		range = 23,
		color = { r = 245, g = 222, b = 78 },
	},
	MythicX = {
		id = "MythicX",
		rarity = "Mythic",
		maxStack = 1,
		damage = 420,
		attackRate = 1.6,
		range = 30,
		color = { r = 242, g = 66, b = 104 },
	},
}
GameConfig.UNITS = UNITS

local UPGRADE_CURRENCY: { [UpgradeTrack]: UpgradeCurrency } = {
	StoneGenerator = "Gold",
	SummonOdds = "Gold",
	BaseDamage = "Gold",
	HighTierDamage = "LuckyStones",
}
GameConfig.UPGRADE_CURRENCY = UPGRADE_CURRENCY

-- Costs indexed by current level (1..9 -> cost to reach level + 1).
local UPGRADE_COSTS: { [UpgradeTrack]: { number } } = {
	StoneGenerator = { 30, 50, 80, 120, 170, 230, 300, 390, 500 },
	SummonOdds = { 40, 70, 110, 160, 220, 300, 400, 520, 660 },
	BaseDamage = { 25, 45, 70, 100, 140, 190, 250, 320, 400 },
	HighTierDamage = { 15, 25, 40, 60, 85, 115, 150, 190, 240 },
}
GameConfig.UPGRADE_COSTS = UPGRADE_COSTS

-- Stones per second indexed by StoneGenerator level (1..10).
GameConfig.STONE_GENERATOR_RATES = {
	0.5,
	0.7,
	0.9,
	1.15,
	1.4,
	1.7,
	2.0,
	2.4,
	2.8,
	3.3,
}

-- Pull rarity weights indexed by SummonOdds level (1..10). Each row sums to 100.
GameConfig.SUMMON_ODDS_WEIGHTS = {
	{ Common = 75.0, Rare = 20.0, Epic = 4.5, Legendary = 0.5 },
	{ Common = 68.0, Rare = 24.0, Epic = 7.0, Legendary = 1.0 },
	{ Common = 61.0, Rare = 27.0, Epic = 10.0, Legendary = 2.0 },
	{ Common = 54.0, Rare = 30.0, Epic = 13.0, Legendary = 3.0 },
	{ Common = 47.0, Rare = 32.0, Epic = 16.5, Legendary = 4.5 },
	{ Common = 40.0, Rare = 34.0, Epic = 20.0, Legendary = 6.0 },
	{ Common = 34.0, Rare = 35.0, Epic = 23.0, Legendary = 8.0 },
	{ Common = 28.0, Rare = 35.0, Epic = 26.0, Legendary = 11.0 },
	{ Common = 22.0, Rare = 34.0, Epic = 29.0, Legendary = 15.0 },
	{ Common = 16.0, Rare = 32.0, Epic = 32.0, Legendary = 20.0 },
} :: { SummonWeightRow }

GameConfig.BASE_DAMAGE_STEP = 0.25
GameConfig.HIGH_TIER_DAMAGE_STEP = 0.30

function GameConfig.getUnitDef(unitId: UnitId): UnitDefinition
	return GameConfig.UNITS[unitId]
end

function GameConfig.getMythicRecipe(): { UnitId }
	return MYTHIC_RECIPE
end

function GameConfig.getMythicResultUnit(): UnitId
	return MYTHIC_RESULT_UNIT
end

function GameConfig.getUnitsInRarity(rarity: Rarity): { UnitId }
	return UNITS_BY_RARITY[rarity]
end

function GameConfig.getNextMergeRarity(rarity: Rarity): Rarity?
	return NEXT_MERGE_RARITY[rarity]
end

function GameConfig.getStoneGeneratorRate(level: number): number
	local clamped = math.clamp(math.floor(level), 1, GameConfig.MAX_UPGRADE_LEVEL)
	return GameConfig.STONE_GENERATOR_RATES[clamped]
end

function GameConfig.getSummonWeights(level: number): SummonWeightRow
	local clamped = math.clamp(math.floor(level), 1, GameConfig.MAX_UPGRADE_LEVEL)
	return GameConfig.SUMMON_ODDS_WEIGHTS[clamped]
end

function GameConfig.getBaseDamageMultiplier(level: number): number
	local clamped = math.clamp(math.floor(level), 1, GameConfig.MAX_UPGRADE_LEVEL)
	return 1 + (clamped - 1) * GameConfig.BASE_DAMAGE_STEP
end

function GameConfig.getHighTierDamageMultiplier(level: number): number
	local clamped = math.clamp(math.floor(level), 1, GameConfig.MAX_UPGRADE_LEVEL)
	return 1 + (clamped - 1) * GameConfig.HIGH_TIER_DAMAGE_STEP
end

function GameConfig.getDamageMultiplierForRarity(
	rarity: Rarity,
	baseLevel: number,
	highTierLevel: number
): number
	if rarity == "Legendary" or rarity == "Mythic" then
		return GameConfig.getHighTierDamageMultiplier(highTierLevel)
	end
	return GameConfig.getBaseDamageMultiplier(baseLevel)
end

function GameConfig.getUpgradeCost(track: UpgradeTrack, currentLevel: number): number?
	if currentLevel >= GameConfig.MAX_UPGRADE_LEVEL or currentLevel < 1 then
		return nil
	end
	local costs = GameConfig.UPGRADE_COSTS[track]
	return costs[math.floor(currentLevel)]
end

function GameConfig.getWaveEnemyHp(wave: number): number
	local clampedWave = math.max(1, math.floor(wave))
	return math.floor(GameConfig.ENEMY_BASE_HP * (GameConfig.ENEMY_HP_GROWTH ^ (clampedWave - 1)))
end

function GameConfig.getWaveSpawnGold(wave: number): number
	local clampedWave = math.max(1, math.floor(wave))
	return GameConfig.WAVE_SPAWN_GOLD_BASE + clampedWave * GameConfig.WAVE_SPAWN_GOLD_PER_WAVE
end

function GameConfig.getEnemyKillGold(wave: number): number
	local clampedWave = math.max(1, math.floor(wave))
	return math.floor(GameConfig.KILL_GOLD_BASE + (clampedWave - 1) * GameConfig.KILL_GOLD_PER_WAVE)
end

table.freeze(GameConfig)

return GameConfig
