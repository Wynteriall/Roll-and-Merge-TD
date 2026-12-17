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
export type CoreEnemyId =
	"MOB_Drone"
	| "MOB_Beetle"
	| "MOB_Skitter"
	| "MOB_Broodling"
	| "MOB_Pod"
	| "MOB_Aegis"
	| "MOB_Jammer"
	| "MOB_Bounty"
export type EnemyId = string
export type EnemyCategory = "Normal" | "Elite" | "ChapterAdd" | "Bounty"
export type EnemyVisualShape = "Block" | "Ball"
export type EnemyModifierId =
	"MOD_Intensity"
	| "MOD_Overcharge"
	| "MOD_Frenzy"
	| "MOD_Fission"
	| "MOD_Static"
	| "MOD_DualTrait"
export type EnemyModifierConfig = { [string]: number }
export type EnemyScalingCurve = {
	hpMultiplier: number,
	shieldMultiplier: number,
	speedMultiplier: number,
	spawnDensityMultiplier: number,
	bossTimerMultiplier: number,
	bountyPayoutMultiplier: number,
}
export type TileSlowState = {
	remaining: number,
	slowAmount: number,
}
export type EnemyVisualProfile = {
	sizeX: number,
	sizeY: number,
	sizeZ: number,
	heightOffset: number,
	shape: EnemyVisualShape,
	bodyColor: RgbColor,
	accentColor: RgbColor,
}
export type EnemyDefinition = {
	id: EnemyId,
	displayName: string,
	category: EnemyCategory,
	canBeElite: boolean,
	specialization: EnemySpecialization,
	secondarySpecialization: EnemySpecialization?,
	hpFactor: number,
	speedFactor: number,
	shieldRatio: number,
	mobCapWeight: number,
	eliteMobCapWeight: number,
	goldFactor: number,
	minWave: number,
	onDeathSplitEnemyId: EnemyId?,
	onDeathSplitCount: number,
	eliteSplitCount: number,
	canStaticPulse: boolean,
	pulseInterval: number,
	pulseTelegraphDuration: number,
	pulseEffectDuration: number,
	pulseTargetCount: number,
	pulseSlowAmount: number,
	visualArchetype: CoreEnemyId,
	visual: EnemyVisualProfile,
}
export type ChapterEnemyPool = {
	normal: { EnemyId },
	elite: { EnemyId },
	chapterAdd: EnemyId?,
}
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

export type RangeBand = "Short" | "Mid" | "MidLong" | "Long" | "Global"
export type AuraScope = "Adjacent" | "Radius2" | "InRange" | "OwnBoard"

export type UnitId =
	"C1_Trooper"
	| "C2_Marksman"
	| "C3_Collector"
	| "C4_Scatter"
	| "C5_Relay"
	| "C6_Coolant"
	| "R1_Gunner"
	| "R2_Viper"
	| "R3_Fixer"
	| "R4_Capacitor"
	| "R5_DroneOp"
	| "R6_Arc"
	| "E1_Siege"
	| "E2_Deadeye"
	| "E3_StimTech"
	| "E4_Orbital"
	| "E5_Thermite"
	| "E6_Impact"
	| "L1_Goliath"
	| "L2_Barrage"
	| "L3_Cipher"
	| "L4_Helios"
	| "L5_Caustic"
	| "L6_Zero"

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
export type BoardLayoutId = "SoloSingleGrid" | "CoopSplitLane"

export type TelemetryWindowId = "CurrentWave" | "CurrentBoss" | "FullMatch"
export type TelemetryRoleTab = "Damage" | "BossShield" | "SupportControl" | "EconomyUtility"
export type TelemetryBoardScope = "Mine" | "Teammate" | "Combined"
export type TelemetrySourceId = UnitId | "Avatar_Tactician" | "Avatar_Breaker" | "Avatar_Broker"

export type UnitTelemetryCounters = {
	sourceId: TelemetrySourceId,
	totalDamage: number,
	bossDamage: number,
	shieldDamage: number,
	debuffHits: number,
	debuffUptimeSeconds: number,
	energyGranted: number,
	auraUptimeSeconds: number,
	goldGenerated: number,
	diceGenerated: number,
	kills: number,
	skillCasts: number,
}

export type TelemetryWindowBucket = {
	elapsedSeconds: number,
	sourceIds: { TelemetrySourceId },
	entries: { [TelemetrySourceId]: UnitTelemetryCounters },
}

export type TelemetryState = {
	fullMatch: TelemetryWindowBucket,
	currentWave: TelemetryWindowBucket,
	currentBoss: TelemetryWindowBucket,
	bossWindowActive: boolean,
	lastWaveNumber: number,
}

export type TelemetryEntryView = {
	sourceId: TelemetrySourceId,
	totalDamage: number,
	dps: number,
	damageSharePct: number,
	bossDamage: number,
	shieldDamage: number,
	debuffHits: number,
	debuffUptimeSeconds: number,
	energyGranted: number,
	auraUptimeSeconds: number,
	goldGenerated: number,
	diceGenerated: number,
	kills: number,
	skillCasts: number,
}

export type TelemetrySnapshotView = {
	window: TelemetryWindowId,
	scope: TelemetryBoardScope,
	elapsedSeconds: number,
	totalDamage: number,
	entries: { TelemetryEntryView },
}

export type RgbColor = {
	r: number,
	g: number,
	b: number,
}

export type UnitAuraConfig = {
	radiusTiles: number,
	scope: AuraScope?,
	lv6Scope: AuraScope?,
	lv12Scope: AuraScope?,
	includeSelf: boolean,
	attackBonus: number,
	attackSpeedBonus: number,
	critChanceBonus: number,
	critDamageBonus: number,
	energyRechargeBonus: number,
	empDamageBonus: number?,
	techSkillDamageBonus: number?,
	lv6RangeBonus: number?,
	lv12EnergyRechargeBonus: number?,
}

export type TileAuraStats = {
	attackBonus: number,
	attackSpeedBonus: number,
	critChanceBonus: number,
	critDamageBonus: number,
	energyRechargeBonus: number,
	empDamageBonus: number,
	techSkillDamageBonus: number,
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
	isSlowed: boolean,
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
	rangeBand: RangeBand,
	bossPriority: boolean,
	preferShielded: boolean?,
	bossSoftCounters: { BossArchetype },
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
	lv1Hook: string,
	lv6Hook: string,
	lv12Hook: string,
}

export type UnitInstanceState = {
	attackCooldown: number,
	energy: number,
	shotCount: number,
	level: number,
	spoolStacks: number?,
	spoolIdleTimer: number?,
	lastTargetId: number?,
	consecutiveHits: number?,
	selfAsBoost: number?,
	selfErBoost: number?,
	selfBoostTimer: number?,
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
	nextSkillDamageBonus: number?,
	nextSkillDamageRemaining: number?,
	silenceShieldRemaining: number?,
}

export type TrackZoneKind =
	"FrostPocket"
	| "BountyZone"
	| "ThermalBlanket"
	| "AcidFire"
	| "EmpFallout"

export type TrackZoneState = {
	id: number,
	kind: TrackZoneKind,
	sourceId: TelemetrySourceId?,
	x: number,
	z: number,
	radius: number,
	remaining: number,
	slowPercent: number,
	slowDuration: number,
	bonusGold: number?,
	bonusDice: number?,
	dps: number?,
	burnDps: number?,
	acidDps: number?,
	critChance: number?,
	critMult: number?,
	burnEscalateRate: number?,
	flareTimer: number?,
	flareInterval: number?,
	flareDamage: number?,
	flareRadius: number?,
	empShieldMult: number?,
	bossDamageMult: number?,
	aftershockDelay: number?,
	aftershockDamage: number?,
	aftershockTargetId: number?,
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
	woundedMaxCap: number,
	chillSlow: number,
	chillStacks: number,
	chillTimer: number,
	hasExternalChill: boolean,
	freezeTimer: number,
	freezeShatterDamage: number,
	freezeCritChance: number,
	freezeCritMult: number,
	freezeShatterRadius: number,
	freezeShatterChillSlow: number,
	freezeShatterBossPctHp: number,
	freezeSourceId: TelemetrySourceId?,
	acidStacks: number,
	acidDps: number,
	acidCritChance: number,
	acidCritMult: number,
	acidTimer: number,
	acidSourceId: TelemetrySourceId?,
	burnDps: number,
	burnCritChance: number,
	burnCritMult: number,
	burnTimer: number,
	burnPopDamage: number,
	burnPopRadius: number,
	burnPopRefresh: number,
	napalmDeathLevel: number,
	napalmDeathDamage: number,
	burnSourceId: TelemetrySourceId?,
	contractTimer: number,
	contractDamageAmp: number,
	contractSourceLevel: number,
	contractNextHpThreshold: number,
	contractSourceTileIdx: number,
	shieldRegenBlockTimer: number,
	stunTimer: number,
	rootTimer: number,
	hardCcDrCount: number,
	rootDrCount: number,
}

export type EnemyState = {
	id: number,
	enemyId: EnemyId?,
	hp: number,
	maxHp: number,
	shield: number,
	maxShield: number,
	baseSpeed: number,
	totalDistanceTraveled: number,
	killGold: number,
	mobCapWeight: number?,
	isBoss: boolean,
	isMiniBoss: boolean?,
	isChapterBoss: boolean?,
	isBounty: boolean?,
	isElite: boolean?,
	isBossSummoned: boolean?,
	bossChapter: number?,
	bossArchetype: BossArchetype?,
	secondaryBossArchetype: BossArchetype?,
	disruptorCooldown: number?,
	onDeathSplitEnemyId: EnemyId?,
	onDeathSplitCount: number?,
	shieldRegenRate: number?,
	shieldRegenDelay: number?,
	jammerCooldown: number?,
	jammerTelegraphRemaining: number?,
	jammerTelegraphDuration: number?,
	jammerTelegraphTiles: { number }?,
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
	boardLayout: BoardLayoutId,
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	chapter: number,
	upcomingBossArchetype: BossArchetype,
	upcomingBossWave: number,
	secondaryBossArchetype: BossArchetype,
	enemyCurve: EnemyScalingCurve,
	activeModifiers: EnemyModifierConfig,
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
	tileAuraRecipientCounts: { [number]: number },
	tileSurges: { [number]: TileSurgeState? },
	tileSilences: { [number]: number? },
	tileSlows: { [number]: TileSlowState? },
	tileCleanseImmunity: { [number]: number? },
	aurasDirty: boolean,
	trackZones: { TrackZoneState },
	enemies: { EnemyState },
	telemetry: TelemetryState,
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
