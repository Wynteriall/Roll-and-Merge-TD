--!strict
-- Pure Luau types for the Roll & Merge TD match simulation.

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Champion"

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
	| "ChampionX"

export type UpgradeTrack = "DiceGenerator" | "SummonOdds" | "BaseDamage" | "HighTierDamage"

export type UpgradeCurrency = "Gold" | "Dice"

export type MatchStatus = "Active" | "Won" | "Lost"

export type MatchEndReason = "None" | "VictoryWave50" | "OverflowCountdown" | "BossTimer"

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

export type UpgradeLevels = {
	DiceGenerator: number,
	SummonOdds: number,
	BaseDamage: number,
	HighTierDamage: number,
}

export type MatchReadView = {
	status: MatchStatus,
	gold: number,
	dice: number,
	boardUnitCap: number,
	upgrades: UpgradeLevels,
	tiles: { [number]: TileState? },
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
	wonNow: boolean,
	lostNow: boolean,
}

export type MatchState = {
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	elapsedSeconds: number,
	nextWaveCountdown: number,
	overflowCountdown: number,
	pendingWaveSpawns: number,
	spawnCooldown: number,
	nextEnemyId: number,
	gold: number,
	dice: number,
	diceGeneratorProgress: number,
	boardUnitCap: number,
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
