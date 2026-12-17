--!strict
-- Centralized balance constants, upgrade curves, wave/enemy scaling, and combat tuning
-- for all 24 Launch Defenders of Roll & Merge TD.

local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type UpgradeCurrency = MatchTypes.UpgradeCurrency
type UpgradeLevels = MatchTypes.UpgradeLevels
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
GameConfig.BOARD_UNIT_CAP = 20

GameConfig.STARTING_DICE = 40
GameConfig.STARTING_GOLD = 0
GameConfig.SUMMON_COST = 10
GameConfig.MAX_UPGRADE_LEVEL = 10

-- Wave and enemy constants
GameConfig.MAX_WAVES = 50
GameConfig.INITIAL_WAVE_PREP_SECONDS = 3
GameConfig.WAVE_INTERVAL_SECONDS = 10
GameConfig.ENEMIES_PER_WAVE = 10
GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS = 0.5
GameConfig.MOB_CAP = 60
GameConfig.MOB_CAP_OVERFLOW_SECONDS = 10

GameConfig.WAVE_SPAWN_GOLD_BASE = 20
GameConfig.WAVE_SPAWN_GOLD_PER_WAVE = 5
GameConfig.KILL_GOLD_BASE = 3
GameConfig.KILL_GOLD_PER_WAVE = 0.5
GameConfig.ENEMY_BASE_HP = 36
GameConfig.ENEMY_HP_GROWTH = 1.19
GameConfig.ENEMY_BASE_SPEED = 14
GameConfig.SHIELD_START_WAVE = 3
GameConfig.SHIELD_HP_RATIO = 0.45
GameConfig.BOSS_WAVE_INTERVAL = 5
GameConfig.BOSS_HP_MULT = 3.2
GameConfig.BOSS_SHIELD_RATIO = 0.6

-- Boss Chapter & Post-Boss Draft constants
GameConfig.CHAPTER_SIZE = 10
GameConfig.CHAPTER_BOSS_TIMER_SECONDS = 45
GameConfig.POST_BOSS_DRAFT_TIMEOUT_SECONDS = 15
GameConfig.POST_BOSS_DRAFT_CHOICES = 3
GameConfig.CHAPTER_BOSS_KILL_GOLD_BASE = 80
GameConfig.CHAPTER_BOSS_KILL_DICE_BASE = 15
GameConfig.DISRUPTOR_SILENCE_INTERVAL = 5.0
GameConfig.DISRUPTOR_SILENCE_DURATION = 2.5
GameConfig.SWARM_BOSS_ADD_COUNT = 3
GameConfig.FRONT_ROW_INDEX = GameConfig.GRID_ROWS
GameConfig.ELITE_HP_MULT = 1.45
GameConfig.SPLIT_BROODLING_STAGGER_STUDS = 1.4
GameConfig.OVERCHARGE_SHIELD_REGEN_DELAY = 2.5
GameConfig.JAMMER_INITIAL_COOLDOWN = 2.0
GameConfig.JAMMER_PULSE_INTERVAL = 6.0
GameConfig.JAMMER_TELEGRAPH_SECONDS = 1.5
GameConfig.JAMMER_EFFECT_DURATION = 3.0
GameConfig.JAMMER_SLOW_AMOUNT = 0.35
GameConfig.JAMMER_MAX_CONCURRENT_PULSES = 2
GameConfig.JAMMER_MAX_DISRUPTED_TILES = 3
GameConfig.AVATAR_CLEANSE_IMMUNITY_SECONDS = 4.0

local CHAPTER_ARCHETYPES: { MatchTypes.BossArchetype } = {
	"Colossus",
	"Blitz",
	"Swarm",
	"Disruptor",
	"Colossus",
}
table.freeze(CHAPTER_ARCHETYPES)
GameConfig.CHAPTER_ARCHETYPES = CHAPTER_ARCHETYPES

GameConfig.BOSS_ARCHETYPE_STATS = table.freeze({
	Colossus = table.freeze({
		title = "Colossus Dreadnought",
		hpMult = 4.8,
		speedMult = 0.85,
		shieldRatio = 0.70,
		timerSeconds = 45,
		counterHint = "Counter: Boss Killers, Wounded & Acid shred",
	}),
	Blitz = table.freeze({
		title = "Blitz Stalker",
		hpMult = 2.8,
		speedMult = 1.55,
		shieldRatio = 0.40,
		timerSeconds = 40,
		counterHint = "Counter: Cryo Chill/Freeze, Stun & Root",
	}),
	Swarm = table.freeze({
		title = "Swarm Broodmother",
		hpMult = 3.5,
		speedMult = 1.0,
		shieldRatio = 0.55,
		timerSeconds = 45,
		counterHint = "Counter: Splash AoE & high Attack Speed",
	}),
	Disruptor = table.freeze({
		title = "Disruptor Nullifier",
		hpMult = 3.8,
		speedMult = 1.0,
		shieldRatio = 0.65,
		timerSeconds = 45,
		counterHint = "Counter: Zero-Energy units & Avatar cleanse",
	}),
})

export type BountyTierConfig = {
	tier: number,
	hp: number,
	shield: number,
	timerSeconds: number,
	cooldownSeconds: number,
	goldReward: number,
	diceReward: number,
}

export type InMatchMissionConfig = {
	id: string,
	bit: number,
	title: string,
	description: string,
	goldReward: number,
	diceReward: number,
}

GameConfig.BOUNTY_TIERS = table.freeze({
	table.freeze({
		tier = 1,
		hp = 320,
		shield = 120,
		timerSeconds = 20,
		cooldownSeconds = 25,
		goldReward = 45,
		diceReward = 10,
	}),
	table.freeze({
		tier = 2,
		hp = 950,
		shield = 380,
		timerSeconds = 20,
		cooldownSeconds = 25,
		goldReward = 85,
		diceReward = 16,
	}),
	table.freeze({
		tier = 3,
		hp = 2600,
		shield = 1000,
		timerSeconds = 22,
		cooldownSeconds = 25,
		goldReward = 140,
		diceReward = 24,
	}),
	table.freeze({
		tier = 4,
		hp = 6800,
		shield = 2600,
		timerSeconds = 24,
		cooldownSeconds = 25,
		goldReward = 220,
		diceReward = 34,
	}),
	table.freeze({
		tier = 5,
		hp = 16500,
		shield = 6400,
		timerSeconds = 25,
		cooldownSeconds = 25,
		goldReward = 340,
		diceReward = 50,
	}),
}) :: { BountyTierConfig }

GameConfig.IN_MATCH_MISSIONS = table.freeze({
	table.freeze({
		id = "collect_all_commons",
		bit = 1,
		title = "Full Squad",
		description = "Have all 6 Common Defenders on board",
		goldReward = 60,
		diceReward = 15,
	}),
	table.freeze({
		id = "triple_stack",
		bit = 2,
		title = "Trio Ready",
		description = "Stack any Defender to x3",
		goldReward = 40,
		diceReward = 10,
	}),
	table.freeze({
		id = "two_triples",
		bit = 4,
		title = "Double Trio",
		description = "Hold two x3 stacks at once",
		goldReward = 80,
		diceReward = 20,
	}),
	table.freeze({
		id = "bad_luck_pity",
		bit = 8,
		title = "Supply Drop",
		description = "6 Common summons in a row (Pity)",
		goldReward = 0,
		diceReward = 15,
	}),
}) :: { InMatchMissionConfig }

export type ClassConfig = {
	id: MatchTypes.ClassId,
	displayName: string,
	passiveName: string,
	activeName: string,
	cooldownSeconds: number,
	rangeBonus: number,
	bossDamageBonus: number,
	attackSpeedBonus: number,
	controlProcBonus: number,
	economyProcBonus: number,
	accentColor: MatchTypes.RgbColor,
}

GameConfig.AVATAR_DEFAULT_TILE = 15
GameConfig.AVATAR_SKILL_COOLDOWN = 18
GameConfig.TACTICIAN_PUSHBACK_STUDS = 10
GameConfig.TACTICIAN_ROOT_DURATION = 1.2
GameConfig.BREAKER_SHIELD_CRACK_RATIO = 0.35
GameConfig.BREAKER_WOUNDED_STACKS = 2
GameConfig.BREAKER_WOUNDED_DURATION = 6.0
GameConfig.BROKER_ZONE_RADIUS = 8.5
GameConfig.BROKER_ZONE_DURATION = 6.0
GameConfig.BROKER_ZONE_BONUS_GOLD = 5
GameConfig.BROKER_ZONE_BONUS_DICE = 1

local CLASS_DEFS: { [MatchTypes.ClassId]: ClassConfig } = table.freeze({
	Tactician = table.freeze({
		id = "Tactician" :: MatchTypes.ClassId,
		displayName = "Tactician",
		passiveName = "Tactical Sightline",
		activeName = "Repulse Pulse",
		cooldownSeconds = GameConfig.AVATAR_SKILL_COOLDOWN,
		rangeBonus = 4.5,
		bossDamageBonus = 0,
		attackSpeedBonus = 0,
		controlProcBonus = 0.12,
		economyProcBonus = 0,
		accentColor = table.freeze({ r = 56, g = 189, b = 248 }),
	}),
	Breaker = table.freeze({
		id = "Breaker" :: MatchTypes.ClassId,
		displayName = "Breaker",
		passiveName = "Siege Captain",
		activeName = "Shield Crack",
		cooldownSeconds = GameConfig.AVATAR_SKILL_COOLDOWN,
		rangeBonus = 0,
		bossDamageBonus = 0.35,
		attackSpeedBonus = 0,
		controlProcBonus = 0,
		economyProcBonus = 0,
		accentColor = table.freeze({ r = 239, g = 68, b = 68 }),
	}),
	Broker = table.freeze({
		id = "Broker" :: MatchTypes.ClassId,
		displayName = "Broker",
		passiveName = "Overclocked Ledger",
		activeName = "Bounty Zone",
		cooldownSeconds = GameConfig.AVATAR_SKILL_COOLDOWN,
		rangeBonus = 0,
		bossDamageBonus = 0,
		attackSpeedBonus = 0.20,
		controlProcBonus = 0,
		economyProcBonus = 0.15,
		accentColor = table.freeze({ r = 250, g = 204, b = 21 }),
	}),
})
GameConfig.CLASS_DEFS = CLASS_DEFS

function GameConfig.getClassDef(classId: MatchTypes.ClassId): ClassConfig
	return CLASS_DEFS[classId] or CLASS_DEFS["Tactician" :: MatchTypes.ClassId]
end

-- Combat constants
GameConfig.EMP_SHIELD_BONUS_DEFAULT = 2.0
GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK = 0.15
GameConfig.WOUNDED_MAX_STACKS = 3
GameConfig.ACID_ALL_AMP_PER_STACK = 0.12
GameConfig.ACID_MAX_STACKS = 3
GameConfig.ACID_BASE_DURATION = 4.0
GameConfig.ACID_BASE_DPS = 4.0
GameConfig.BURN_BASE_DURATION = 3.0
GameConfig.BURN_SPREAD_RADIUS = 6.0
GameConfig.CHILL_FREEZE_THRESHOLD = 3
GameConfig.FREEZE_DURATION = 1.6
GameConfig.SHATTER_BASE_DAMAGE = 24
GameConfig.EARLY_SHATTER_MULT = 1.5
GameConfig.POST_SHATTER_CHILL_SLOW = 0.22
GameConfig.POST_SHATTER_CHILL_DURATION = 2.5
GameConfig.BOSS_CC_DR_STEPS = table.freeze({ 1.0, 0.6, 0.3, 0.15 })
GameConfig.BOSS_CC_DR_MIN = 0.15
GameConfig.MAX_ATTACK_SPEED_BONUS = 1.5
GameConfig.MAX_ENERGY_RECHARGE_BONUS = 2.0
GameConfig.MAX_CRIT_CHANCE = 0.95
GameConfig.DEFAULT_LINE_WIDTH = 3.0
GameConfig.DEFAULT_CHAIN_TARGETS = 3
GameConfig.DEFAULT_CHAIN_RADIUS = 8.0
GameConfig.DEFAULT_CHAIN_FALLOFF = 0.85
GameConfig.DEFAULT_MULTI_TARGET_COUNT = 3
GameConfig.AURA_IN_RANGE_MAX_STUDS = 21.0
GameConfig.MAX_TRACK_ZONES = 24
GameConfig.MAX_BURN_POP_DEPTH = 3
GameConfig.CONTRACT_MARK_BASE_DICE = 3
GameConfig.CONTRACT_MARK_HP_STEP = 0.25
GameConfig.CONTRACT_MARK_LV12_ENERGY_REFUND = 20

local RARITY_ORDER: { Rarity } = {
	"Common",
	"Rare",
	"Epic",
	"Legendary",
	"Champion",
}
table.freeze(RARITY_ORDER)
GameConfig.RARITY_ORDER = RARITY_ORDER

local RARITY_COLORS: { [Rarity]: MatchTypes.RgbColor } = table.freeze({
	Common = table.freeze({ r = 170, g = 180, b = 195 }),
	Rare = table.freeze({ r = 74, g = 158, b = 255 }),
	Epic = table.freeze({ r = 178, g = 92, b = 245 }),
	Legendary = table.freeze({ r = 248, g = 186, b = 52 }),
	Champion = table.freeze({ r = 242, g = 76, b = 108 }),
})
GameConfig.RARITY_COLORS = RARITY_COLORS

local MAX_STACK_BY_RARITY: { [Rarity]: number } = table.freeze({
	Common = 3,
	Rare = 3,
	Epic = 3,
	Legendary = 1,
	Champion = 1,
})
GameConfig.MAX_STACK_BY_RARITY = MAX_STACK_BY_RARITY

local SELL_REFUND_BY_RARITY: { [Rarity]: number } = table.freeze({
	Common = 2,
	Rare = 4,
	Epic = 6,
	Legendary = 8,
	Champion = 10,
})
GameConfig.SELL_REFUND_BY_RARITY = SELL_REFUND_BY_RARITY

local PEEL_REROLL_COST_BY_RARITY: { [Rarity]: number } = table.freeze({
	Common = 3,
	Rare = 5,
	Epic = 8,
	Legendary = 12,
})
GameConfig.PEEL_REROLL_COST_BY_RARITY = PEEL_REROLL_COST_BY_RARITY

local NEXT_MERGE_RARITY: { [Rarity]: Rarity? } = {
	Common = "Rare",
	Rare = "Epic",
	Epic = "Legendary",
}
table.freeze(NEXT_MERGE_RARITY)
GameConfig.NEXT_MERGE_RARITY = NEXT_MERGE_RARITY

local UNITS_BY_RARITY: { [Rarity]: { UnitId } } = table.freeze({
	Common = UnitCatalog.getIdsByRarity("Common"),
	Rare = UnitCatalog.getIdsByRarity("Rare"),
	Epic = UnitCatalog.getIdsByRarity("Epic"),
	Legendary = UnitCatalog.getIdsByRarity("Legendary"),
	Champion = UnitCatalog.getIdsByRarity("Champion"),
})
GameConfig.UNITS_BY_RARITY = UNITS_BY_RARITY

local UPGRADE_CURRENCY: { [UpgradeTrack]: UpgradeCurrency } = table.freeze({
	DiceGenerator = "Gold" :: UpgradeCurrency,
	SummonOdds = "Gold" :: UpgradeCurrency,
	BaseDamage = "Gold" :: UpgradeCurrency,
	HighTierDamage = "Dice" :: UpgradeCurrency,
})
GameConfig.UPGRADE_CURRENCY = UPGRADE_CURRENCY

-- Costs indexed by current level (1..9 -> cost to reach level + 1).
local UPGRADE_COSTS: { [UpgradeTrack]: { number } } = table.freeze({
	DiceGenerator = table.freeze({ 30, 50, 80, 120, 170, 230, 300, 390, 500 }),
	SummonOdds = table.freeze({ 40, 70, 110, 160, 220, 300, 400, 520, 660 }),
	BaseDamage = table.freeze({ 25, 45, 70, 100, 140, 190, 250, 320, 400 }),
	HighTierDamage = table.freeze({ 15, 25, 40, 60, 85, 115, 150, 190, 240 }),
})
GameConfig.UPGRADE_COSTS = UPGRADE_COSTS

-- Dice per second indexed by DiceGenerator level (1..10).
GameConfig.DICE_GENERATOR_RATES = table.freeze({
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
})

-- Pull rarity weights indexed by SummonOdds level (1..10). Each row sums to 100.
GameConfig.SUMMON_ODDS_WEIGHTS = table.freeze({
	table.freeze({ Common = 75.0, Rare = 20.0, Epic = 4.5, Legendary = 0.5 }),
	table.freeze({ Common = 68.0, Rare = 24.0, Epic = 7.0, Legendary = 1.0 }),
	table.freeze({ Common = 61.0, Rare = 27.0, Epic = 10.0, Legendary = 2.0 }),
	table.freeze({ Common = 54.0, Rare = 30.0, Epic = 13.0, Legendary = 3.0 }),
	table.freeze({ Common = 47.0, Rare = 32.0, Epic = 16.5, Legendary = 4.5 }),
	table.freeze({ Common = 40.0, Rare = 34.0, Epic = 20.0, Legendary = 6.0 }),
	table.freeze({ Common = 34.0, Rare = 35.0, Epic = 23.0, Legendary = 8.0 }),
	table.freeze({ Common = 28.0, Rare = 35.0, Epic = 26.0, Legendary = 11.0 }),
	table.freeze({ Common = 22.0, Rare = 34.0, Epic = 29.0, Legendary = 15.0 }),
	table.freeze({ Common = 16.0, Rare = 32.0, Epic = 32.0, Legendary = 20.0 }),
}) :: { SummonWeightRow }

GameConfig.BASE_DAMAGE_STEP = 0.25
GameConfig.HIGH_TIER_DAMAGE_STEP = 0.30

function GameConfig.getUnitDef(unitId: UnitId): UnitDefinition
	return UnitCatalog.get(unitId)
end

function GameConfig.getNextMergeRarity(rarity: Rarity): Rarity?
	return NEXT_MERGE_RARITY[rarity]
end

function GameConfig.getUpgradeCost(track: UpgradeTrack, currentLevel: number): number?
	if currentLevel >= GameConfig.MAX_UPGRADE_LEVEL or currentLevel < 1 then
		return nil
	end
	local costs = GameConfig.UPGRADE_COSTS[track]
	return costs[math.floor(currentLevel)]
end

function GameConfig.getDiceGeneratorRate(level: number): number
	local clamped = math.clamp(math.floor(level), 1, GameConfig.MAX_UPGRADE_LEVEL)
	return GameConfig.DICE_GENERATOR_RATES[clamped]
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

function GameConfig.getDamageMultiplierForRarity(rarity: Rarity, upgrades: UpgradeLevels): number
	if rarity == "Legendary" or rarity == "Champion" then
		return GameConfig.getHighTierDamageMultiplier(upgrades.HighTierDamage)
	end
	return GameConfig.getBaseDamageMultiplier(upgrades.BaseDamage)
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

return table.freeze(GameConfig)
