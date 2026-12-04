--!strict
-- Pure Luau types for the Level 0 Roll & Merge TD match simulation.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"

export type UnitId =
	"CommonA"
	| "CommonB"
	| "CommonC"
	| "RareA"
	| "RareB"
	| "RareC"
	| "EpicA"
	| "EpicB"
	| "EpicC"
	| "LegendaryA"
	| "LegendaryB"
	| "LegendaryC"
	| "MythicX"

export type UpgradeTrack = "StoneGenerator" | "SummonOdds" | "BaseDamage" | "HighTierDamage"

export type UpgradeCurrency = "Gold" | "LuckyStones"

export type MatchStatus = "Active" | "Lost"

export type BoardSide = "Active" | "Dormant"

export type RgbColor = {
	r: number,
	g: number,
	b: number,
}

export type UnitDefinition = {
	id: UnitId,
	rarity: Rarity,
	maxStack: number,
	damage: number,
	attackRate: number,
	range: number,
	color: RgbColor,
}

export type TileState = {
	unitId: UnitId,
	count: number,
	attackCooldown: number,
}

export type MatchReadView = {
	status: MatchStatus,
	gold: number,
	luckyStones: number,
	upgrades: UpgradeLevels,
	tiles: { [number]: TileState? },
}

export type UpgradeLevels = {
	StoneGenerator: number,
	SummonOdds: number,
	BaseDamage: number,
	HighTierDamage: number,
}

export type EnemyState = {
	id: number,
	hp: number,
	maxHp: number,
	speed: number,
	totalDistanceTraveled: number,
	killGold: number,
}

export type ShotEvent = {
	tileIndex: number,
	enemyId: number,
	damage: number,
	unitId: UnitId,
}

export type KillEvent = {
	enemyId: number,
	goldAwarded: number,
}

export type CombatStepResult = {
	shots: { ShotEvent },
	kills: { KillEvent },
	waveStarted: number?,
	waveGoldAwarded: number,
	lostNow: boolean,
}

export type MatchState = {
	status: MatchStatus,
	wave: number,
	nextWaveCountdown: number,
	pendingWaveSpawns: number,
	spawnCooldown: number,
	nextEnemyId: number,
	gold: number,
	luckyStones: number,
	stoneGeneratorProgress: number,
	upgrades: UpgradeLevels,
	tiles: { [number]: TileState? },
	enemies: { EnemyState },
}

export type ActionResult = {
	ok: boolean,
	reason: string?,
	tileIndex: number?,
	unitId: UnitId?,
}

export type RngFn = () -> number

return {}
