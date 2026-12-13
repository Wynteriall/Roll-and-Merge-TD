--!strict
-- Pure Luau types for Roll & Merge TD match simulation, 6-Common vertical slice, and Lobby/Match sessions.

export type SessionMode = "Lobby" | "Match"
export type LaunchModeId = "mothership_breach" | "coop_2p" | "coop_4p" | "pvp_arena"
export type ClassId = "Tactician" | "Breaker" | "Broker"

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Champion"
export type Faction = "Vanguard" | "Syndicate" | "FieldOps" | "Catalyst" | "XenoLab"
export type DamageType = "Physical" | "EMP" | "Elemental"
export type AttackShape = "Single" | "Splash" | "MultiTarget" | "Chain" | "Line"
export type TargetingMode = "First" | "BossPriority" | "Strongest"
export type EnemySpecialization =
	"Basic"
	| "Tank"
	| "Runner"
	| "Splitter"
	| "Shielded"
	| "Disruptor"
export type Specialization =
	"SingleDPS"
	| "SplashDPS"
	| "BossKiller"
	| "Control"
	| "Shred"
	| "Support"
	| "Economy"

export type UnitId =
	"C1_Trooper"
	| "C2_Marksman"
	| "C3_Collector"
	| "C4_Scatter"
	| "C5_Relay"
	| "C6_Coolant"

export type UpgradeTrack = "DiceGenerator" | "SummonOdds" | "BaseDamage" | "HighTierDamage"

export type UpgradeCurrency = "Gold" | "Dice"

export type MatchStatus = "Active" | "Won" | "Lost"

export type MatchEndReason = "None" | "VictoryWave50" | "OverflowCountdown" | "BossTimer"

export type BossArchetype = "None" | "Colossus" | "Blitz" | "Swarm" | "Disruptor"

export type PostBossDraftState = {
	chapter: number,
	choices: { UnitId },
	remainingSeconds: number,
	upcomingBossArchetype: BossArchetype,
}

export type BoardSide = "Active" | "Dormant"

export type RgbColor = {
	r: number,
	g: number,
	b: number,
}

export type UnitAuraConfig = {
	radiusTiles: number,
	includeSelf: boolean,
	attackBonus: number,
	attackSpeedBonus: number,
	critChanceBonus: number,
	critDamageBonus: number,
	energyRechargeBonus: number,
}

export type TileAuraStats = {
	attackBonus: number,
	attackSpeedBonus: number,
	critChanceBonus: number,
	critDamageBonus: number,
	energyRechargeBonus: number,
	rangeBonus: number,
	bossDamageBonus: number,
	controlProcBonus: number,
	economyProcBonus: number,
}

export type TileCombatStats = {
	aura: TileAuraStats,
	attackBonus: number,
	attackSpeedMultiplier: number,
	energyRechargeMultiplier: number,
	critChanceBonus: number,
	critDamageBonus: number,
	rangeBonus: number,
	bossDamageBonus: number,
	controlProcBonus: number,
	economyProcBonus: number,
	isSilenced: boolean,
}

export type UnitDefinition = {
	id: UnitId,
	displayName: string,
	faction: Faction,
	rarity: Rarity,
	primarySpec: Specialization,
	secondarySpec: Specialization?,
	damageType: DamageType,
	maxStack: number,
	damage: number,
	attackRate: number,
	range: number,
	shape: AttackShape,
	targeting: TargetingMode,
	splashRadius: number,
	chainTargets: number?,
	chainRadius: number?,
	chainFalloff: number?,
	multiTargetCount: number?,
	lineWidth: number?,
	auraConfig: UnitAuraConfig?,
	critChance: number,
	critMult: number,
	bossDamageMult: number,
	empShieldMult: number,
	passiveName: string?,
	passiveSummary: string,
	skillName: string?,
	skillSummary: string,
	skillZoneDuration: number?,
	energyCost: number,
	energyOnHit: number,
	energyPerSec: number,
	visualAssetId: string?,
	color: RgbColor,
	accentColor: RgbColor,
	poseStyle: string,
	lv6Hook: string,
	lv12Hook: string,
}

export type UnitInstanceState = {
	attackCooldown: number,
	energy: number,
	shotCount: number,
	level: number,
}

export type TileState = {
	unitId: UnitId,
	count: number,
	units: { UnitInstanceState },
}

export type TileView = {
	unitId: UnitId,
	count: number,
	leadEnergyRatio: number,
}

export type TileSurgeState = {
	remaining: number,
	attackSpeedBonus: number,
	attackBonus: number?,
	critChanceBonus: number?,
	critDamageBonus: number?,
	energyRechargeBonus: number?,
	energyRechargeRemaining: number?,
}

export type TrackZoneKind = "FrostPocket" | "BountyZone"

export type TrackZoneState = {
	id: number,
	kind: TrackZoneKind,
	x: number,
	z: number,
	radius: number,
	remaining: number,
	slowPercent: number,
	slowDuration: number,
	bonusGold: number?,
	bonusDice: number?,
}

export type TrackZoneView = {
	id: number,
	kind: TrackZoneKind,
	x: number,
	z: number,
	radius: number,
	remaining: number,
}

export type UpgradeLevels = {
	DiceGenerator: number,
	SummonOdds: number,
	BaseDamage: number,
	HighTierDamage: number,
}

export type MatchTileMap = { [number]: TileState? } | { [number]: TileView? }

export type MatchReadView = {
	status: MatchStatus,
	gold: number,
	dice: number,
	boardUnitCap: number,
	upgrades: UpgradeLevels,
	tiles: MatchTileMap,
}

export type EnemyDebuffState = {
	woundedStacks: number,
	woundedTimer: number,
	chillSlow: number,
	chillStacks: number,
	chillTimer: number,
	freezeTimer: number,
	freezeShatterDamage: number,
	freezeCritChance: number,
	freezeCritMult: number,
	acidStacks: number,
	acidDps: number,
	acidCritChance: number,
	acidCritMult: number,
	acidTimer: number,
	burnDps: number,
	burnCritChance: number,
	burnCritMult: number,
	burnTimer: number,
	stunTimer: number,
	rootTimer: number,
	hardCcDrCount: number,
	rootDrCount: number,
}

export type EnemyState = {
	id: number,
	hp: number,
	maxHp: number,
	shield: number,
	maxShield: number,
	baseSpeed: number,
	totalDistanceTraveled: number,
	killGold: number,
	isBoss: boolean,
	isMiniBoss: boolean?,
	isChapterBoss: boolean?,
	isBounty: boolean?,
	bossChapter: number?,
	bossArchetype: BossArchetype?,
	disruptorCooldown: number?,
	specialization: EnemySpecialization,
	debuffs: EnemyDebuffState,
}

export type ShotEvent = {
	tileIndex: number,
	enemyId: number,
	damage: number,
	unitId: UnitId,
	damageType: DamageType,
	shape: AttackShape,
	isSkill: boolean,
	isCrit: boolean,
	targetX: number,
	targetZ: number,
	radius: number,
	goldProc: number,
}

export type KillEvent = {
	enemyId: number,
	goldAwarded: number,
}

export type GoldProcEvent = {
	tileIndex: number,
	enemyId: number,
	amount: number,
}

export type CombatStepResult = {
	shots: { ShotEvent },
	kills: { KillEvent },
	goldProcs: { GoldProcEvent },
	waveStarted: number?,
	waveGoldAwarded: number,
	miniBossRewardUnitId: UnitId?,
	miniBossBonusDice: number,
	chapterBossDefeated: number?,
	wonNow: boolean,
	lostNow: boolean,
}

export type MatchState = {
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	chapter: number,
	upcomingBossArchetype: BossArchetype,
	upcomingBossWave: number,
	activeBossEnemyId: number?,
	bossTimerRemaining: number,
	bossTimerMax: number,
	pendingDraft: PostBossDraftState?,
	bountyTier: number,
	bountyCooldownRemaining: number,
	activeBountyEnemyId: number?,
	bountyTimerRemaining: number,
	bountyTimerMax: number,
	completedMissions: { [string]: boolean },
	consecutiveCommonSummons: number,
	avatarClassId: ClassId,
	avatarTileIndex: number,
	avatarSkillCooldown: number,
	avatarSkillCooldownMax: number,
	elapsedSeconds: number,
	nextWaveCountdown: number,
	pendingWaveSpawns: number,
	spawnedInWave: number,
	spawnCooldown: number,
	nextEnemyId: number,
	nextZoneId: number,
	gold: number,
	dice: number,
	diceGeneratorProgress: number,
	overflowCountdown: number,
	boardUnitCap: number,
	upgrades: UpgradeLevels,
	tiles: { [number]: TileState? },
	tileAuras: { [number]: TileAuraStats },
	tileSurges: { [number]: TileSurgeState? },
	tileSilences: { [number]: number? },
	aurasDirty: boolean,
	trackZones: { TrackZoneState },
	enemies: { EnemyState },
}

export type ActionResult = {
	ok: boolean,
	reason: string?,
	tileIndex: number?,
	unitId: UnitId?,
}

export type RngFn = () -> number

local MatchTypes = {}

MatchTypes.DebuffFlags = table.freeze({
	WOUNDED = 1,
	ACID = 2,
	BURN = 4,
	CHILL = 8,
	FREEZE = 16,
	STUN = 32,
	ROOT = 64,
})

return table.freeze(MatchTypes)
