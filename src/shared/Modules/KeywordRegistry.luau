--!strict
-- Pure-Luau single-source-of-truth Keyword & Field Manual (Codex) Registry.
-- Binds live numerical formulas directly from GameConfig, UnitCatalog, EnemyCatalog,
-- ChapterLogic, and MatchRewards so tooltips and codex copy never drift from balance tuning.

local ChapterLogic = require("./ChapterLogic")
local EnemyCatalog = require("./EnemyCatalog")
local GameConfig = require("./GameConfig")
local MatchRewards = require("./MatchRewards")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

type AttackShape = MatchTypes.AttackShape
type BossArchetype = MatchTypes.BossArchetype
type ClassId = MatchTypes.ClassId
type DamageType = MatchTypes.DamageType
type Rarity = MatchTypes.Rarity
type UnitDefinition = MatchTypes.UnitDefinition
type UnitId = MatchTypes.UnitId
type UpgradeCurrency = MatchTypes.UpgradeCurrency
type UpgradeTrack = MatchTypes.UpgradeTrack

export type KeywordCategory =
	"DamageType"
	| "CombatCore"
	| "AttackShape"
	| "Debuff"
	| "MatchMechanic"
	| "BossArchetype"

export type ManualSectionId = "HowToPlay" | "Keywords" | "Bestiary" | "RecipesOdds"

export type KeywordAccentKey =
	"Accent"
	| "Physical"
	| "Emp"
	| "Elemental"
	| "Shield"
	| "Boss"
	| "Gold"
	| "Success"
	| "Warning"
	| "Danger"
	| "Debuff"

export type KeywordEntry = {
	id: string,
	title: string,
	shortLabel: string,
	category: KeywordCategory,
	accent: KeywordAccentKey,
	summary: string,
	formula: string,
	relatedUnitIds: { string },
	tags: { string },
}

export type ManualEntry = {
	id: string,
	section: ManualSectionId,
	title: string,
	subtitle: string,
	body: string,
	formula: string,
	keywordIds: { string },
	tags: { string },
}

local KeywordRegistry = {}

local function pct(ratio: number): number
	return math.floor(ratio * 100 + 0.5)
end

local function classDef(classId: ClassId)
	return GameConfig.CLASS_DEFS[classId]
end

local function peelCost(rarity: Rarity): number
	return GameConfig.PEEL_REROLL_COST_BY_RARITY[rarity]
end

local function sellRefund(rarity: Rarity): number
	return GameConfig.SELL_REFUND_BY_RARITY[rarity]
end

local function maxStack(rarity: Rarity): number
	return GameConfig.MAX_STACK_BY_RARITY[rarity]
end

local function upgradeCurrency(track: UpgradeTrack): UpgradeCurrency
	return GameConfig.UPGRADE_CURRENCY[track]
end

local function upgradeCost(track: UpgradeTrack, currentLevel: number): number
	local costs = GameConfig.UPGRADE_COSTS[track]
	return costs[currentLevel] or 0
end

local function getTracksForCurrency(currency: UpgradeCurrency): string
	local ordered: { { track: UpgradeTrack, label: string } } = {
		{ track = "BaseDamage" :: UpgradeTrack, label = "Base Damage" },
		{ track = "HighTierDamage" :: UpgradeTrack, label = "High-Tier Damage" },
		{ track = "DiceGenerator" :: UpgradeTrack, label = "Dice Generator" },
		{ track = "SummonOdds" :: UpgradeTrack, label = "Summon Odds" },
	}
	local names: { string } = {}
	for i = 1, #ordered do
		if upgradeCurrency(ordered[i].track) == currency then
			table.insert(names, ordered[i].label)
		end
	end
	return table.concat(names, ", ")
end

local function makeKeyword(
	id: string,
	title: string,
	shortLabel: string,
	category: KeywordCategory,
	accent: KeywordAccentKey,
	summary: string,
	formula: string,
	relatedUnitIds: { string },
	tags: { string }
): KeywordEntry
	return table.freeze({
		id = id,
		title = title,
		shortLabel = shortLabel,
		category = category,
		accent = accent,
		summary = summary,
		formula = formula,
		relatedUnitIds = table.freeze(relatedUnitIds),
		tags = table.freeze(tags),
	})
end

local function buildKeywords(): ({ KeywordEntry }, { [string]: KeywordEntry })
	local empBonusPct = math.max(0, pct(GameConfig.EMP_SHIELD_BONUS_DEFAULT - 1))
	local woundedPct = pct(GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK)
	local woundedMaxPct = woundedPct * GameConfig.WOUNDED_MAX_STACKS
	local acidPct = pct(GameConfig.ACID_ALL_AMP_PER_STACK)
	local acidMaxPct = acidPct * GameConfig.ACID_MAX_STACKS
	local shatterSlowPct = pct(GameConfig.POST_SHATTER_CHILL_SLOW)
	local maxAsPct = pct(GameConfig.MAX_ATTACK_SPEED_BONUS)
	local maxErPct = pct(GameConfig.MAX_ENERGY_RECHARGE_BONUS)
	local chainFalloffPct = pct(GameConfig.DEFAULT_CHAIN_FALLOFF)
	local drStep1 = pct(GameConfig.BOSS_CC_DR_STEPS[1] or 1)
	local drStep2 = pct(GameConfig.BOSS_CC_DR_STEPS[2] or 0.6)
	local drStep3 = pct(GameConfig.BOSS_CC_DR_STEPS[3] or 0.3)
	local drMin = pct(GameConfig.BOSS_CC_DR_MIN)

	local colossus = ChapterLogic.getArchetypeStats("Colossus")
	local blitz = ChapterLogic.getArchetypeStats("Blitz")
	local swarm = ChapterLogic.getArchetypeStats("Swarm")
	local disruptor = ChapterLogic.getArchetypeStats("Disruptor")

	local tac = classDef("Tactician")
	local brk = classDef("Breaker")
	local bro = classDef("Broker")

	local bountyFirst = GameConfig.BOUNTY_TIERS[1]
	local bountyLast = GameConfig.BOUNTY_TIERS[#GameConfig.BOUNTY_TIERS]
	local goldTracksText = getTracksForCurrency("Gold")
	local diceTracksText = getTracksForCurrency("Dice")

	local list: { KeywordEntry } = {
		-- Damage Types
		makeKeyword(
			"Physical",
			"Physical Damage",
			"PHYS",
			"DamageType",
			"Physical",
			"Direct kinetic attacks that shred exposed enemy HP and scale aggressively with Wounded.",
			string.format(
				"1.0x vs HP & Shield | Amplified +%d%% per Wounded stack (up to +%d%%). Shatters Frozen targets for %.1fx Burst.",
				woundedPct,
				woundedMaxPct,
				GameConfig.EARLY_SHATTER_MULT
			),
			{ "C1_Trooper", "C2_Marksman", "R1_Gunner", "E1_Siege", "L1_Goliath", "L2_Barrage" },
			{ "damage", "kinetic", "crit", "wounded", "shatter" }
		),
		makeKeyword(
			"EMP",
			"EMP Damage",
			"EMP",
			"DamageType",
			"Emp",
			"Electromagnetic blasts tuned to melt enemy Shields and power team Energy loops.",
			string.format(
				"%.1fx (+%d%% bonus) total damage vs Enemy Shields | 1.0x vs unshielded HP; no hard immunities.",
				GameConfig.EMP_SHIELD_BONUS_DEFAULT,
				empBonusPct
			),
			{
				"C5_Relay",
				"R3_Fixer",
				"R4_Capacitor",
				"R5_DroneOp",
				"E3_StimTech",
				"E4_Orbital",
				"L3_Cipher",
				"L4_Helios",
			},
			{ "damage", "shield", "energy", "shock", "breaker" }
		),
		makeKeyword(
			"Elemental",
			"Elemental Damage",
			"ELEM",
			"DamageType",
			"Elemental",
			"Reactive Acid, Burn, and Cryo payloads that layer status amp, DoTs, and crowd control.",
			string.format(
				"Scales with Acid (+%d%% All Damage/stack, up to +%d%%); drives Burn DoTs & Chill -> Freeze chains.",
				acidPct,
				acidMaxPct
			),
			{
				"C6_Coolant",
				"R2_Viper",
				"R6_Arc",
				"E5_Thermite",
				"L5_Caustic",
				"L6_Zero",
			},
			{ "damage", "dot", "acid", "burn", "chill", "freeze" }
		),

		-- Combat Core
		makeKeyword(
			"Shield",
			"Enemy Shield",
			"SHLD",
			"CombatCore",
			"Shield",
			"Protective barrier absorbing hits before enemy HP takes damage. Break quickly with EMP.",
			string.format(
				"Absorbs damage before HP | EMP deals %.1fx (+%d%%+ bonus) Shield damage (higher on anti-shield kits).",
				GameConfig.EMP_SHIELD_BONUS_DEFAULT,
				empBonusPct
			),
			{ "C5_Relay", "R3_Fixer", "R4_Capacitor", "E3_StimTech", "E4_Orbital", "L3_Cipher" },
			{ "barrier", "aegis", "emp", "defense" }
		),
		makeKeyword(
			"Energy",
			"Unit Energy",
			"ENG",
			"CombatCore",
			"Emp",
			"Charge gauge filled by attacks, passive generation, and Energy Batteries to fire Tech Skills.",
			string.format(
				"Gain = (energyOnHit + energyPerSec) x (1 + Energy Recharge, max +%d%%). Casts Tech Skill at Energy Cost.",
				maxErPct
			),
			{ "C5_Relay", "R4_Capacitor", "E3_StimTech", "L3_Cipher", "L4_Helios" },
			{ "mana", "charge", "battery", "ult" }
		),
		makeKeyword(
			"TechSkill",
			"Tech Skill",
			"SKILL",
			"CombatCore",
			"Accent",
			"High-impact signature ability triggered automatically whenever a unit's Energy bar reaches full.",
			string.format(
				"Auto-casts at EnergyCost; sealed during Disruptor Static silence. AS cap +%d%% | ER cap +%d%%.",
				maxAsPct,
				maxErPct
			),
			{
				"C1_Trooper",
				"C5_Relay",
				"R3_Fixer",
				"E4_Orbital",
				"E5_Thermite",
				"L3_Cipher",
				"L6_Zero",
			},
			{ "ultimate", "ability", "cast", "cooldown" }
		),
		makeKeyword(
			"EnergyRecharge",
			"Energy Recharge",
			"ER%",
			"CombatCore",
			"Emp",
			"Multiplier boosting how fast units gain Energy from hits, seconds, and flat Energy restores.",
			string.format(
				"Effective Energy Gain = Base x (1 + ER%%), hard-capped at +%d%%.",
				maxErPct
			),
			{ "C5_Relay", "R4_Capacitor", "E3_StimTech" },
			{ "haste", "aura", "battery", "capacitor", "relay" }
		),
		makeKeyword(
			"ActiveAvatar",
			"Active Avatar & Classes",
			"AVATAR",
			"CombatCore",
			"Accent",
			"Your mobile commander token on the board providing Class passives and an active Tactical Skill.",
			string.format(
				"Tactician (%s %.0fs CD) | Breaker (%s %.0fs CD) | Broker (%s %.0fs CD).",
				tac.activeName,
				tac.cooldownSeconds,
				brk.activeName,
				brk.cooldownSeconds,
				bro.activeName,
				bro.cooldownSeconds
			),
			{ "C1_Trooper", "C3_Collector", "C5_Relay" },
			{ "tactician", "breaker", "broker", "class", "commander" }
		),

		-- 5 Attack Shapes
		makeKeyword(
			"Single",
			"Single Target",
			"SINGLE",
			"AttackShape",
			"Accent",
			"Focused beam or shot hitting one locked enemy for crisp single-target and Boss DPS.",
			"Hits 1 target using unit Targeting Priority (First / BossPriority / Strongest).",
			{ "C1_Trooper", "C2_Marksman", "E2_Deadeye", "L1_Goliath", "L3_Cipher" },
			{ "shape", "focus", "boss" }
		),
		makeKeyword(
			"Splash",
			"Splash AoE",
			"SPLASH",
			"AttackShape",
			"Warning",
			"Explosive blast damaging the primary enemy and every bug caught inside its blast radius.",
			"Hits primary target + all enemies within unit SplashRadius studs on the shared oval track.",
			{ "C4_Scatter", "E5_Thermite", "E6_Impact", "L1_Goliath" },
			{ "shape", "aoe", "blast", "swarm" }
		),
		makeKeyword(
			"Line",
			"Line Pierce",
			"LINE",
			"AttackShape",
			"Emp",
			"Piercing beam or rail shot striking every enemy aligned along the shot vector across range.",
			string.format(
				"Default Line Width: %.1f studs | Pierces all targets inside beam rectangle up to Range.",
				GameConfig.DEFAULT_LINE_WIDTH
			),
			{ "E1_Siege", "R1_Gunner" },
			{ "shape", "beam", "pierce", "rail", "line" }
		),
		makeKeyword(
			"Chain",
			"Chain Bounce",
			"CHAIN",
			"AttackShape",
			"Emp",
			"Arcing bolt leaping across clustered enemies to spread EMP/Elemental damage and debuffs.",
			string.format(
				"Base: %d targets within %.0f studs at %.0f%% damage per bounce.",
				GameConfig.DEFAULT_CHAIN_TARGETS,
				GameConfig.DEFAULT_CHAIN_RADIUS,
				chainFalloffPct
			),
			{ "R6_Arc", "L4_Helios" },
			{ "shape", "arc", "bounce", "lightning" }
		),
		makeKeyword(
			"MultiTarget",
			"Multi-Target Volley",
			"MULTI",
			"AttackShape",
			"Physical",
			"Splits fire simultaneously onto multiple distinct enemies in range at once.",
			string.format(
				"Fires up to %d separate targets per attack cadence without Splash overlap falloff.",
				GameConfig.DEFAULT_MULTI_TARGET_COUNT
			),
			{ "R5_DroneOp", "L3_Cipher" },
			{ "shape", "volley", "split", "targets" }
		),

		-- 6 Core Debuffs
		makeKeyword(
			"Wounded",
			"Wounded",
			"WOUND",
			"Debuff",
			"Debuff",
			"Physical armor rupture causing affected enemies to take amplified Physical damage.",
			string.format(
				"+%d%% Physical damage taken per stack (base cap %d stacks = +%d%%).",
				woundedPct,
				GameConfig.WOUNDED_MAX_STACKS,
				woundedMaxPct
			),
			{ "C2_Marksman", "E1_Siege", "E2_Deadeye", "L1_Goliath", "L2_Barrage" },
			{ "debuff", "shred", "armor", "physical" }
		),
		makeKeyword(
			"Acid",
			"Acid",
			"ACID",
			"Debuff",
			"Elemental",
			"Corrosive venom dealing continuous Elemental damage while increasing ALL damage taken from every unit.",
			string.format(
				"+%d%% ALL damage per stack (max %d = +%d%%) + %.1f base DPS over %.1fs.",
				acidPct,
				GameConfig.ACID_MAX_STACKS,
				acidMaxPct,
				GameConfig.ACID_BASE_DPS,
				GameConfig.ACID_BASE_DURATION
			),
			{ "R2_Viper", "L5_Caustic" },
			{ "debuff", "shred", "amp", "dot", "corrosive" }
		),
		makeKeyword(
			"Burn",
			"Burn",
			"BURN",
			"Debuff",
			"Warning",
			"High-heat Elemental DoT that chars enemies over time and spreads embers when targets fall.",
			string.format(
				"Base duration %.1fs | Spreads within %.1f studs on death; scales with Acid & Crit passives.",
				GameConfig.BURN_BASE_DURATION,
				GameConfig.BURN_SPREAD_RADIUS
			),
			{ "E5_Thermite", "L5_Caustic" },
			{ "debuff", "fire", "dot", "spread", "napalm" }
		),
		makeKeyword(
			"ChillFreeze",
			"Chill -> Freeze",
			"CRYO",
			"Debuff",
			"Accent",
			"Chill slows bugs; stacking enough Chill triggers Freeze until heavy Physical Shatter bursts it.",
			string.format(
				"%d Chill stacks -> Freeze (%.1fs, Boss DR). Physical burst Shatters (%.1fx + %d base) leaving %d%% Chill (%.1fs).",
				GameConfig.CHILL_FREEZE_THRESHOLD,
				GameConfig.FREEZE_DURATION,
				GameConfig.EARLY_SHATTER_MULT,
				GameConfig.SHATTER_BASE_DAMAGE,
				shatterSlowPct,
				GameConfig.POST_SHATTER_CHILL_DURATION
			),
			{ "C6_Coolant", "L6_Zero" },
			{ "debuff", "chill", "freeze", "shatter", "slow", "cryo", "cc" }
		),
		makeKeyword(
			"Stun",
			"Stun",
			"STUN",
			"Debuff",
			"Danger",
			"Hard stun locking enemy movement and disrupting active abilities cleanly.",
			string.format(
				"Stops movement & actions. Boss CC Diminishing Returns: %d%% -> %d%% -> %d%% -> %d%% min.",
				drStep1,
				drStep2,
				drStep3,
				drMin
			),
			{ "R6_Arc", "E6_Impact" },
			{ "debuff", "cc", "interrupt", "hard", "dr" }
		),
		makeKeyword(
			"Root",
			"Root",
			"ROOT",
			"Debuff",
			"Debuff",
			"Pins enemy movement to the track without blocking unit damage or Boss timers.",
			string.format(
				"Movement = 0 while rooted (Impact Slam + Tactician Repulse Pulse). Boss DR ladder down to %d%% min.",
				drMin
			),
			{ "E6_Impact" },
			{ "debuff", "cc", "pin", "snare", "dr" }
		),

		-- Match Mechanics
		makeKeyword(
			"PeelReroll",
			"Peel-Reroll",
			"PEEL",
			"MatchMechanic",
			"Accent",
			"Pop 1 unit off a stack (or reroll a x1 tile) into a different unit of the same rarity using Dice.",
			string.format(
				"Cost in Dice: Common %d | Rare %d | Epic %d | Legendary %d. Never bricks full x1 tiles.",
				peelCost("Common"),
				peelCost("Rare"),
				peelCost("Epic"),
				peelCost("Legendary")
			),
			{ "C1_Trooper", "C3_Collector" },
			{ "reroll", "dice", "stack", "fix" }
		),
		makeKeyword(
			"Merge3",
			"Merge 3",
			"MERGE",
			"MatchMechanic",
			"Success",
			"Combine a 3-stack of matching Common, Rare, or Epic units to promote into the next rarity tier.",
			string.format(
				"Common (%d max) -> Rare (%d) -> Epic (%d) -> Legendary (%d max). Costs 0 Dice.",
				maxStack("Common"),
				maxStack("Rare"),
				maxStack("Epic"),
				maxStack("Legendary")
			),
			{ "C1_Trooper", "R1_Gunner", "E1_Siege", "L1_Goliath" },
			{ "promote", "tier", "upgrade", "fuse", "3-stack" }
		),
		makeKeyword(
			"BoardUnitCap",
			"Board Unit Cap",
			"CAP",
			"MatchMechanic",
			"Warning",
			"Maximum total unit instances deployed across your 6x3 grid at once. Merge or Sell to make room.",
			string.format(
				"%d total units across %dx%d (%d tiles). Merge x3 stacks or Sell redundant tiles to stay flexible.",
				GameConfig.BOARD_UNIT_CAP,
				GameConfig.GRID_COLS,
				GameConfig.GRID_ROWS,
				GameConfig.GRID_SIZE
			),
			{ "C3_Collector", "R3_Fixer" },
			{ "grid", "slots", "limit", "pop", "space" }
		),
		makeKeyword(
			"OverflowCountdown",
			"Overflow Countdown",
			"OVERFLOW",
			"MatchMechanic",
			"Danger",
			"Grace timer before Defeat if live weighted enemies on the track exceed the Mob Cap.",
			string.format(
				"Triggers above %d weighted mobs | Lose match if still over cap after %.0fs.",
				GameConfig.MOB_CAP,
				GameConfig.MOB_CAP_OVERFLOW_SECONDS
			),
			{ "C4_Scatter", "E1_Siege", "E5_Thermite" },
			{ "mobcap", "loss", "defeat", "swarm", "clear" }
		),
		makeKeyword(
			"BossChapters",
			"Boss Chapters & Draft",
			"CHAPTERS",
			"MatchMechanic",
			"Boss",
			"Waves group into 10-wave Chapters crowned by a timed Chapter Boss and Defender Draft reward.",
			string.format(
				"%d waves/Chapter (Mini-Boss every %d waves) | Chapter Boss timer %.0fs | Draft window %.0fs.",
				GameConfig.CHAPTER_SIZE,
				GameConfig.BOSS_WAVE_INTERVAL,
				GameConfig.CHAPTER_BOSS_TIMER_SECONDS,
				GameConfig.POST_BOSS_DRAFT_TIMEOUT_SECONDS
			),
			{ "C2_Marksman", "E2_Deadeye", "L2_Barrage", "L3_Cipher" },
			{ "waves", "boss", "miniboss", "draft", "timer" }
		),
		makeKeyword(
			"Bounties",
			"Optional Bounties",
			"BOUNTY",
			"MatchMechanic",
			"Gold",
			"High-risk pull buttons summoning a non-lethal Bounty Boss on command from Wave 1 for Gold & Dice.",
			string.format(
				"%d Tiers | Tier 1: +%dG / +%dD -> Tier %d: +%dG / +%dD | %.0fs cooldown / %.0f-%.0fs timer.",
				#GameConfig.BOUNTY_TIERS,
				bountyFirst.goldReward,
				bountyFirst.diceReward,
				#GameConfig.BOUNTY_TIERS,
				bountyLast.goldReward,
				bountyLast.diceReward,
				bountyFirst.cooldownSeconds,
				bountyFirst.timerSeconds,
				bountyLast.timerSeconds
			),
			{ "C3_Collector", "L2_Barrage" },
			{ "pull", "gold", "dice", "risk", "mission" }
		),
		makeKeyword(
			"MatchGold",
			"Match Gold",
			"GOLD",
			"MatchMechanic",
			"Gold",
			"In-match battle currency spent strictly on Gold-track upgrades mid-run (never persisted).",
			string.format(
				"Upgrades: %s (Lv1->%d) | Earned from kills, waves, Economy skills, and Bounties.",
				goldTracksText,
				GameConfig.MAX_UPGRADE_LEVEL
			),
			{ "C3_Collector", "R3_Fixer" },
			{ "economy", "currency", "upgrades" }
		),
		makeKeyword(
			"Dice",
			"Summon Dice",
			"DICE",
			"MatchMechanic",
			"Accent",
			"Match currency generating per second to Summon Defenders, Peel-Reroll, and fund Dice upgrades.",
			string.format(
				"Start: %d | Summon: %d | Upgrades: %s | Gen Lv1 %.2f/s -> Lv%d %.2f/s.",
				GameConfig.STARTING_DICE,
				GameConfig.SUMMON_COST,
				diceTracksText,
				GameConfig.getDiceGeneratorRate(1),
				GameConfig.MAX_UPGRADE_LEVEL,
				GameConfig.getDiceGeneratorRate(GameConfig.MAX_UPGRADE_LEVEL)
			),
			{ "C3_Collector", "R3_Fixer" },
			{ "summon", "roll", "economy", "peel" }
		),

		-- 4 Chapter Boss Archetypes
		makeKeyword(
			"Colossus",
			colossus.title,
			"COLOSSUS",
			"BossArchetype",
			"Boss",
			colossus.counterHint,
			string.format(
				"HP %.1fx | Speed %.2fx | Shield %d%% of HP | Timer %.0fs.",
				colossus.hpMult,
				colossus.speedMult,
				pct(colossus.shieldRatio),
				colossus.timerSeconds
			),
			{ "C2_Marksman", "R2_Viper", "L2_Barrage", "L5_Caustic" },
			{ "boss", "chapter1", "tank", "hp", "shred" }
		),
		makeKeyword(
			"Blitz",
			blitz.title,
			"BLITZ",
			"BossArchetype",
			"Boss",
			blitz.counterHint,
			string.format(
				"HP %.1fx | Speed %.2fx | Shield %d%% of HP | Timer %.0fs.",
				blitz.hpMult,
				blitz.speedMult,
				pct(blitz.shieldRatio),
				blitz.timerSeconds
			),
			{ "C6_Coolant", "R5_DroneOp", "E6_Impact", "L6_Zero" },
			{ "boss", "chapter2", "fast", "runner", "cc", "chill", "root" }
		),
		makeKeyword(
			"Swarm",
			swarm.title,
			"SWARM",
			"BossArchetype",
			"Boss",
			swarm.counterHint,
			string.format(
				"HP %.1fx | Speed %.2fx | Shield %d%% of HP | Timer %.0fs.",
				swarm.hpMult,
				swarm.speedMult,
				pct(swarm.shieldRatio),
				swarm.timerSeconds
			),
			{ "C4_Scatter", "E1_Siege", "E5_Thermite", "L1_Goliath" },
			{ "boss", "chapter3", "aoe", "adds", "splitter" }
		),
		makeKeyword(
			"Disruptor",
			disruptor.title,
			"DISRUPTOR",
			"BossArchetype",
			"Boss",
			disruptor.counterHint,
			string.format(
				"HP %.1fx | Speed %.2fx | Shield %d%% of HP | Timer %.0fs | Static pulses silence units.",
				disruptor.hpMult,
				disruptor.speedMult,
				pct(disruptor.shieldRatio),
				disruptor.timerSeconds
			),
			{ "C5_Relay", "R6_Arc", "E4_Orbital", "L3_Cipher", "L4_Helios" },
			{ "boss", "chapter4", "shield", "emp", "silence", "jammer" }
		),
	}

	local byId: { [string]: KeywordEntry } = {}
	for i = 1, #list do
		local entry = list[i]
		byId[entry.id] = entry
	end
	return table.freeze(list), table.freeze(byId)
end

local ORDERED_KEYWORDS, KEYWORD_BY_ID = buildKeywords()

local function makeManualEntry(
	id: string,
	section: ManualSectionId,
	title: string,
	subtitle: string,
	body: string,
	formula: string,
	keywordIds: { string },
	tags: { string }
): ManualEntry
	return table.freeze({
		id = id,
		section = section,
		title = title,
		subtitle = subtitle,
		body = body,
		formula = formula,
		keywordIds = table.freeze(keywordIds),
		tags = table.freeze(tags),
	})
end

local function resolveBossKeywordIds(archetype: BossArchetype): { string }
	if archetype == "Colossus" then
		return { "Colossus", "Wounded", "Acid", "Physical" }
	elseif archetype == "Blitz" then
		return { "Blitz", "ChillFreeze", "Root", "Stun" }
	elseif archetype == "Swarm" then
		return { "Swarm", "Splash", "Burn", "OverflowCountdown" }
	elseif archetype == "Disruptor" then
		return { "Disruptor", "Shield", "EMP", "Energy" }
	end
	return { "BossChapters" }
end

local function buildManualSections(): { ManualEntry }
	local out: { ManualEntry } = {}

	-- Section 1: How to Play (On-Demand Tutorial)
	local howToPlayEntries: { ManualEntry } = {
		makeManualEntry(
			"how_core_loop",
			"HowToPlay",
			"Core Loop: Summon, Drag, Stack & Merge",
			"6x3 Tactical Board Flow",
			string.format(
				"Start with %d Dice and spend %d Dice per Summon onto your %dx%d grid. Drag tiles to reposition units, stack duplicates up to x%d, and Merge 3 to promote rarities.",
				GameConfig.STARTING_DICE,
				GameConfig.SUMMON_COST,
				GameConfig.GRID_COLS,
				GameConfig.GRID_ROWS,
				maxStack("Common")
			),
			string.format(
				"Cap: %d deployed units | Start %d Dice | Summon %d Dice | Peel Common %d Dice",
				GameConfig.BOARD_UNIT_CAP,
				GameConfig.STARTING_DICE,
				GameConfig.SUMMON_COST,
				peelCost("Common")
			),
			{ "Dice", "BoardUnitCap", "Merge3", "PeelReroll" },
			{ "tutorial", "basics", "grid", "summon", "merge" }
		),
		makeManualEntry(
			"how_economies",
			"HowToPlay",
			"Two Match Currencies: Match Gold vs Dice",
			"Economy & Upgrade Rhythm",
			string.format(
				"Match Gold upgrades %s. Dice fuels Summoning (%d Dice), Peel-Rerolls, and %s.",
				getTracksForCurrency("Gold"),
				GameConfig.SUMMON_COST,
				getTracksForCurrency("Dice")
			),
			string.format(
				"Lv1 Base DMG x%.2f (%d Gold) -> Lv%d x%.2f | Summon Odds Lv1 %d Gold | High-Tier Lv1 %d Dice",
				GameConfig.getBaseDamageMultiplier(1),
				upgradeCost("BaseDamage", 1),
				GameConfig.MAX_UPGRADE_LEVEL,
				GameConfig.getBaseDamageMultiplier(GameConfig.MAX_UPGRADE_LEVEL),
				upgradeCost("SummonOdds", 1),
				upgradeCost("HighTierDamage", 1)
			),
			{ "MatchGold", "Dice", "Bounties" },
			{ "tutorial", "economy", "upgrades", "gold", "dice" }
		),
		makeManualEntry(
			"how_loss_boss",
			"HowToPlay",
			"Mob Cap Overflow & Boss Chapters",
			"Win & Loss Conditions",
			string.format(
				"Keep live enemies below %d or clear them within %.0fs. Every %d waves brings a Mini-Boss or Chapter Boss — clear Chapter Bosses before the %.0fs timer expires to trigger a Defender Draft.",
				GameConfig.MOB_CAP,
				GameConfig.MOB_CAP_OVERFLOW_SECONDS,
				GameConfig.BOSS_WAVE_INTERVAL,
				GameConfig.CHAPTER_BOSS_TIMER_SECONDS
			),
			string.format(
				"Victory: Clear Wave %d | Draft window: %.0fs | Reward minimum: Wave %d+",
				GameConfig.MAX_WAVES,
				GameConfig.POST_BOSS_DRAFT_TIMEOUT_SECONDS,
				MatchRewards.MIN_REWARD_WAVE
			),
			{ "OverflowCountdown", "BossChapters", "Shield", "Wounded" },
			{ "tutorial", "loss", "win", "boss", "chapters", "overflow" }
		),
		makeManualEntry(
			"how_avatar_synergy",
			"HowToPlay",
			"Active Avatar & Team Synergies",
			"Positioning & Role Layering",
			"Drag your Active Avatar to re-aim front-line/support perks and cast Class skills off cooldown. Layer Physical carries with Wounded, Elemental Acid/Freeze/Stun, and EMP Shield breakers.",
			"Front Row targets track closest | Long/Global units anchor back row safely.",
			{ "ActiveAvatar", "Physical", "EMP", "Elemental", "Wounded", "Acid" },
			{ "tutorial", "avatar", "synergy", "positioning", "team" }
		),
	}
	for i = 1, #howToPlayEntries do
		table.insert(out, howToPlayEntries[i])
	end

	-- Section 2: Keywords (generated 1:1 from ORDERED_KEYWORDS)
	for i = 1, #ORDERED_KEYWORDS do
		local kw = ORDERED_KEYWORDS[i]
		local tags: { string } = { kw.category :: string }
		for t = 1, #kw.tags do
			table.insert(tags, kw.tags[t])
		end
		table.insert(
			out,
			makeManualEntry(
				"kw_" .. kw.id,
				"Keywords",
				kw.title,
				kw.category,
				kw.summary,
				kw.formula,
				{ kw.id },
				tags
			)
		)
	end

	-- Section 3: Enemy & Boss Intel Index (Bestiary)
	local enemyOrder = EnemyCatalog.getOrderedIds()
	for i = 1, #enemyOrder do
		local enemyId = enemyOrder[i]
		local def = EnemyCatalog.tryGet(enemyId)
		if def ~= nil then
			local kwIds: { string } = {}
			if def.shieldRatio > 0 then
				table.insert(kwIds, "Shield")
				table.insert(kwIds, "EMP")
			end
			if def.specialization == "Tank" or def.secondarySpecialization == "Tank" then
				table.insert(kwIds, "Wounded")
				table.insert(kwIds, "Acid")
			end
			if def.specialization == "Runner" then
				table.insert(kwIds, "ChillFreeze")
				table.insert(kwIds, "Root")
			elseif def.specialization == "Splitter" then
				table.insert(kwIds, "Splash")
				table.insert(kwIds, "OverflowCountdown")
			elseif def.specialization == "Disruptor" or def.canStaticPulse then
				table.insert(kwIds, "Disruptor")
				table.insert(kwIds, "TechSkill")
				table.insert(kwIds, "Energy")
			end
			if def.category == "Bounty" then
				table.insert(kwIds, "Bounties")
			end
			if #kwIds == 0 then
				table.insert(kwIds, "Physical")
			end

			local splitText = if def.onDeathSplitEnemyId ~= nil
					and def.onDeathSplitCount > 0
				then string.format(
					" | Splits into %d %s",
					def.onDeathSplitCount,
					def.onDeathSplitEnemyId
				)
				else ""
			local pulseText = if def.canStaticPulse
				then string.format(
					" | Static Jammer pulses %d tiles every %.0fs (Silence + %d%% AS slow)",
					def.pulseTargetCount,
					def.pulseInterval,
					pct(def.pulseSlowAmount)
				)
				else ""

			local bodyText: string
			local formulaText: string
			if def.category == "Bounty" then
				local tierMin = GameConfig.BOUNTY_TIERS[1]
				local tierMax = GameConfig.BOUNTY_TIERS[#GameConfig.BOUNTY_TIERS]
				bodyText = string.format(
					"Optional armored treasure bug (%s). Mob-cap weight %d (never adds Overflow pressure). Break Shield & kill before timer expires for Bounty Gold & Dice.",
					def.id,
					def.mobCapWeight
				)
				formulaText = string.format(
					"Shield %d%% | Tiers %d-%d pay %d-%d Gold & %d-%d Dice | Timer %d-%ds",
					pct(def.shieldRatio),
					tierMin.tier,
					tierMax.tier,
					tierMin.goldReward,
					tierMax.goldReward,
					tierMin.diceReward,
					tierMax.diceReward,
					tierMin.timerSeconds,
					tierMax.timerSeconds
				)
			else
				bodyText = string.format(
					"Core bug %s (%s). Mob-cap weight %d%s%s.",
					def.id,
					def.specialization,
					def.mobCapWeight,
					splitText,
					pulseText
				)
				formulaText = string.format(
					"HP %.2fx | Speed %.2fx | Shield %d%% of HP | Kill Gold %.2fx",
					def.hpFactor,
					def.speedFactor,
					pct(def.shieldRatio),
					def.goldFactor
				)
			end

			local tags: { string } = { "enemy", def.id, def.category, def.specialization }
			if def.canStaticPulse then
				table.insert(tags, "jammer")
				table.insert(tags, "static")
				table.insert(tags, "silence")
			end
			if def.category == "Bounty" then
				table.insert(tags, "bounty")
				table.insert(tags, "scarab")
			end

			table.insert(
				out,
				makeManualEntry(
					"enemy_" .. def.id,
					"Bestiary",
					def.displayName,
					string.format(
						"%s · %s (Wave %d+)",
						def.category,
						def.specialization,
						def.minWave
					),
					bodyText,
					formulaText,
					kwIds,
					tags
				)
			)
		end
	end

	table.insert(
		out,
		makeManualEntry(
			"miniboss_wave5",
			"Bestiary",
			string.format("Mid-Chapter Mini-Boss (Wave %d+)", GameConfig.BOSS_WAVE_INTERVAL),
			"Enhanced Pull Guardian",
			string.format(
				"Spawns mid-chapter every %d waves on an armored Vanguard chassis. Slaying it awards an Enhanced Pull: one free Epic counter-Defender against the current chapter archetype (or +%d Dice if your board is full).",
				GameConfig.BOSS_WAVE_INTERVAL,
				GameConfig.SUMMON_COST
			),
			string.format(
				"HP %.1fx | Shield %d%% of HP | Drop: Random Epic Soft-Counter (or +%d Dice)",
				GameConfig.BOSS_HP_MULT,
				pct(GameConfig.BOSS_SHIELD_RATIO),
				GameConfig.SUMMON_COST
			),
			{ "Shield", "EMP", "BossChapters" },
			{ "miniboss", "mini-boss", "wave5", "enhanced", "pull", "aegis" }
		)
	)

	local archetypes: { BossArchetype } = {
		"Colossus" :: BossArchetype,
		"Blitz" :: BossArchetype,
		"Swarm" :: BossArchetype,
		"Disruptor" :: BossArchetype,
	}
	for i = 1, #archetypes do
		local archetype: BossArchetype = archetypes[i]
		local stats = ChapterLogic.getArchetypeStats(archetype)
		local counters = UnitCatalog.getSoftCounters(archetype)
		local counterNames: { string } = {}
		local allUnits = UnitCatalog.getAll()
		for c = 1, math.min(4, #counters) do
			local u = allUnits[counters[c]]
			if u ~= nil then
				table.insert(counterNames, u.displayName)
			end
		end
		local counterText = if #counterNames > 0
			then "Top Soft Counters: " .. table.concat(counterNames, ", ")
			else "Balanced multi-role comp"

		table.insert(
			out,
			makeManualEntry(
				"boss_" .. archetype,
				"Bestiary",
				stats.title,
				string.format("Chapter Boss Archetype · %s", archetype),
				string.format("%s %s.", stats.counterHint, counterText),
				string.format(
					"HP %.1fx | Speed %.2fx | Shield %d%% | Timer %.0fs",
					stats.hpMult,
					stats.speedMult,
					pct(stats.shieldRatio),
					stats.timerSeconds
				),
				resolveBossKeywordIds(archetype),
				{ "boss", archetype, "counter", "chapter" }
			)
		)
	end

	-- Section 4: Recipes, Gambles & Odds
	local w1 = GameConfig.getSummonWeights(1)
	local w5 = GameConfig.getSummonWeights(5)
	local wMax = GameConfig.getSummonWeights(GameConfig.MAX_UPGRADE_LEVEL)
	local missionSummaries: { string } = {}
	local pityTitle = "Supply Drop"
	local pityDesc = "6 Common summons in a row (Pity)"
	local pityDice = 15
	for i = 1, #GameConfig.IN_MATCH_MISSIONS do
		local m = GameConfig.IN_MATCH_MISSIONS[i]
		if m.id == "bad_luck_pity" then
			pityTitle = m.title
			pityDesc = m.description
			pityDice = m.diceReward
		else
			table.insert(
				missionSummaries,
				string.format("%s: +%dG/+%dD", m.title, m.goldReward, m.diceReward)
			)
		end
	end

	local recipesEntries: { ManualEntry } = {
		makeManualEntry(
			"odds_summon",
			"RecipesOdds",
			"Summon Odds & Upgrade Scaling",
			"Lv 1 / Lv 5 / Lv 10 Weights",
			string.format(
				"Spending %d Dice rolls across unlocked Defender rarities. Level Summon Odds with Match %s (Lv1 costs %d Gold) up to Lv %d to boost Rare, Epic, and Legendary rates.",
				GameConfig.SUMMON_COST,
				upgradeCurrency("SummonOdds"),
				upgradeCost("SummonOdds", 1),
				GameConfig.MAX_UPGRADE_LEVEL
			),
			string.format(
				"Lv1 C:%d%% R:%d%% E:%d%% L:%d%% | Lv5 C:%d%% R:%d%% E:%d%% L:%d%% | Lv%d C:%d%% R:%d%% E:%d%% L:%d%%",
				w1.Common,
				w1.Rare,
				w1.Epic,
				w1.Legendary,
				w5.Common,
				w5.Rare,
				w5.Epic,
				w5.Legendary,
				GameConfig.MAX_UPGRADE_LEVEL,
				wMax.Common,
				wMax.Rare,
				wMax.Epic,
				wMax.Legendary
			),
			{ "Dice", "MatchGold", "Merge3" },
			{ "odds", "summon", "weights", "legendary", "rarity", "gold" }
		),
		makeManualEntry(
			"odds_missions_pity",
			"RecipesOdds",
			string.format("%s Pity & In-Match Missions", pityTitle),
			"Bad-Luck Protection & Milestone Bonuses",
			string.format(
				"%s guarantees +%d Dice so cold Common streaks rebound. One-time board milestones reward extra Match Gold and Dice automatically when reached.",
				pityDesc,
				pityDice
			),
			string.format(
				"%s: +%d Dice | %s",
				pityTitle,
				pityDice,
				table.concat(missionSummaries, " | ")
			),
			{ "Dice", "MatchGold", "Bounties" },
			{ "pity", "supply drop", "mission", "missions", "common", "dice" }
		),
		makeManualEntry(
			"recipes_merge_peel",
			"RecipesOdds",
			"Merge Promotion, Peel Costs & Sell Refunds",
			"Board Alchemy & Risk Control",
			"Merge 3 matching tiles at max stack (Common->Rare->Epic->Legendary) for 0 Dice, or Peel-Reroll a spare unit cleanly into another teammate at the same rarity.",
			string.format(
				"Peel Dice: C:%d R:%d E:%d L:%d | Sell Refund Dice: C:%d R:%d E:%d L:%d Champ:%d",
				peelCost("Common"),
				peelCost("Rare"),
				peelCost("Epic"),
				peelCost("Legendary"),
				sellRefund("Common"),
				sellRefund("Rare"),
				sellRefund("Epic"),
				sellRefund("Legendary"),
				sellRefund("Champion")
			),
			{ "Merge3", "PeelReroll", "BoardUnitCap" },
			{ "recipe", "merge", "peel", "sell", "refund" }
		),
		makeManualEntry(
			"recipes_champions",
			"RecipesOdds",
			"Champion Synthesis & Push-Your-Luck Gambles",
			"Planned Late-Slice Blueprint",
			"Champions will consume 1 specific Legendary anchor + paired Common/Rare/Epic ingredients to unleash rule-breaking playstyles with optional high-risk Gambles (such as CH4 cooldown-locked Hangar expansion).",
			"Current Launch Vertical Slice ships 24 Defenders (6 Common / 6 Rare / 6 Epic / 6 Legendary); Champion fusion activates post-core slice.",
			{ "Merge3", "BossChapters" },
			{ "champion", "recipes", "gamble", "ingredients", "odds" }
		),
		makeManualEntry(
			"odds_rewards",
			"RecipesOdds",
			"End-of-Match Payout & 2x Rewards Rules",
			"Lobby Progression Curve",
			string.format(
				"Matches reaching Wave %d+ qualify for Lobby Gold, Scrolls, Charm Dust, and Profile XP. Weekend Free 2x, Roblox Premium, Coalition Pass, or Weekday 2x Tickets double eligible payouts.",
				MatchRewards.MIN_REWARD_WAVE
			),
			string.format(
				"Minimum Wave %d | First Clear Chapter Bonus + Victory Multipliers apply automatically.",
				MatchRewards.MIN_REWARD_WAVE
			),
			{ "BossChapters", "Bounties" },
			{ "rewards", "2x", "payout", "xp", "scrolls" }
		),
	}
	for i = 1, #recipesEntries do
		table.insert(out, recipesEntries[i])
	end

	return table.freeze(out)
end

local ALL_MANUAL_ENTRIES: { ManualEntry } = buildManualSections()

local UNIT_DISPLAY_NAMES_BY_STRING: { [string]: string } = {}
do
	local unitOrder = UnitCatalog.getOrderedIds()
	local unitMap = UnitCatalog.getAll()
	for i = 1, #unitOrder do
		local id: UnitId = unitOrder[i]
		UNIT_DISPLAY_NAMES_BY_STRING[id] = unitMap[id].displayName
	end
end

function KeywordRegistry.getKeyword(keywordId: string): KeywordEntry?
	return KEYWORD_BY_ID[keywordId]
end

function KeywordRegistry.getRelatedUnitNames(entry: KeywordEntry): { string }
	local out: { string } = {}
	for i = 1, #entry.relatedUnitIds do
		local name = UNIT_DISPLAY_NAMES_BY_STRING[entry.relatedUnitIds[i]]
		if name ~= nil then
			table.insert(out, name)
		end
	end
	return out
end

function KeywordRegistry.getAllKeywords(): { KeywordEntry }
	return ORDERED_KEYWORDS
end

function KeywordRegistry.getKeywordsByCategory(category: KeywordCategory): { KeywordEntry }
	local out: { KeywordEntry } = {}
	for i = 1, #ORDERED_KEYWORDS do
		local kw = ORDERED_KEYWORDS[i]
		if kw.category == category then
			table.insert(out, kw)
		end
	end
	return out
end

function KeywordRegistry.getSectionEntries(section: ManualSectionId): { ManualEntry }
	local out: { ManualEntry } = {}
	for i = 1, #ALL_MANUAL_ENTRIES do
		local entry = ALL_MANUAL_ENTRIES[i]
		if entry.section == section then
			table.insert(out, entry)
		end
	end
	return out
end

local function matchesQuery(haystackParts: { string }, normalizedQuery: string): boolean
	if normalizedQuery == "" then
		return true
	end
	for i = 1, #haystackParts do
		if string.find(string.lower(haystackParts[i]), normalizedQuery, 1, true) ~= nil then
			return true
		end
	end
	return false
end

function KeywordRegistry.searchKeywords(query: string): { KeywordEntry }
	local q = string.lower((string.gsub(query, "^%s*(.-)%s*$", "%1")))
	if q == "" then
		return ORDERED_KEYWORDS
	end
	local out: { KeywordEntry } = {}
	for i = 1, #ORDERED_KEYWORDS do
		local kw = ORDERED_KEYWORDS[i]
		local matched =
			matchesQuery({ kw.id, kw.title, kw.shortLabel, kw.summary, kw.formula, kw.category }, q)
		if not matched then
			matched = matchesQuery(kw.tags, q)
		end
		if not matched then
			matched = matchesQuery(kw.relatedUnitIds, q)
		end
		if matched then
			table.insert(out, kw)
		end
	end
	return out
end

function KeywordRegistry.searchManual(query: string, section: ManualSectionId?): { ManualEntry }
	local q = string.lower((string.gsub(query, "^%s*(.-)%s*$", "%1")))
	local out: { ManualEntry } = {}
	for i = 1, #ALL_MANUAL_ENTRIES do
		local entry = ALL_MANUAL_ENTRIES[i]
		if section == nil or entry.section == section then
			local matched = if q == ""
				then true
				else matchesQuery(
					{ entry.id, entry.title, entry.subtitle, entry.body, entry.formula },
					q
				)
			if not matched then
				matched = matchesQuery(entry.tags, q)
			end
			if not matched then
				matched = matchesQuery(entry.keywordIds, q)
			end
			if matched then
				table.insert(out, entry)
			end
		end
	end
	return out
end

local function appendUnique(list: { string }, value: string): ()
	if KEYWORD_BY_ID[value] == nil then
		return
	end
	for i = 1, #list do
		if list[i] == value then
			return
		end
	end
	table.insert(list, value)
end

local function computeUnitKeywordIds(def: UnitDefinition): { string }
	local ids: { string } = {}
	appendUnique(ids, def.damageType)
	appendUnique(ids, def.shape)

	local textBlob = string.lower(table.concat({
		def.passiveSummary,
		def.skillSummary,
		def.lv1Hook,
		def.lv6Hook,
		def.lv12Hook,
	}, " "))
	if string.find(textBlob, "wounded", 1, true) ~= nil then
		appendUnique(ids, "Wounded")
	end
	if string.find(textBlob, "acid", 1, true) ~= nil then
		appendUnique(ids, "Acid")
	end
	if string.find(textBlob, "burn", 1, true) ~= nil then
		appendUnique(ids, "Burn")
	end
	if
		string.find(textBlob, "chill", 1, true) ~= nil
		or string.find(textBlob, "freeze", 1, true) ~= nil
		or string.find(textBlob, "shatter", 1, true) ~= nil
	then
		appendUnique(ids, "ChillFreeze")
	end
	if string.find(textBlob, "stun", 1, true) ~= nil then
		appendUnique(ids, "Stun")
	end
	if string.find(textBlob, "root", 1, true) ~= nil then
		appendUnique(ids, "Root")
	end
	if def.empShieldMult > 1.0 or string.find(textBlob, "shield", 1, true) ~= nil then
		appendUnique(ids, "Shield")
	end
	if def.energyCost > 0 then
		appendUnique(ids, "TechSkill")
		appendUnique(ids, "Energy")
	elseif def.energyOnHit > 0 or def.energyPerSec > 0 then
		appendUnique(ids, "Energy")
	end
	if string.find(textBlob, "energy recharge", 1, true) ~= nil then
		appendUnique(ids, "EnergyRecharge")
	end
	if def.primarySpec == "Economy" or def.secondarySpec == "Economy" then
		appendUnique(ids, "MatchGold")
		appendUnique(ids, "Dice")
	end
	return table.freeze(ids)
end

local UNIT_KEYWORD_IDS_BY_UNIT: { [UnitId]: { string } } = {}
do
	local unitOrder = UnitCatalog.getOrderedIds()
	local unitMap = UnitCatalog.getAll()
	for i = 1, #unitOrder do
		local id: UnitId = unitOrder[i] :: any
		local def: UnitDefinition? = unitMap[id]
		if def ~= nil then
			UNIT_KEYWORD_IDS_BY_UNIT[id] = computeUnitKeywordIds(def)
		end
	end
	table.freeze(UNIT_KEYWORD_IDS_BY_UNIT)
end

local EMPTY_KEYWORD_IDS: { string } = table.freeze({})

function KeywordRegistry.getUnitKeywordIds(unitId: UnitId): { string }
	local cached: { string }? = UNIT_KEYWORD_IDS_BY_UNIT[unitId]
	return if cached ~= nil then cached else EMPTY_KEYWORD_IDS
end

function KeywordRegistry.getBossKeywordIds(archetype: BossArchetype): { string }
	return resolveBossKeywordIds(archetype)
end

KeywordRegistry.REQUIRED_KEYWORD_IDS = table.freeze({
	"Physical",
	"EMP",
	"Elemental",
	"Shield",
	"Energy",
	"TechSkill",
	"Single",
	"Splash",
	"Line",
	"Chain",
	"MultiTarget",
	"Wounded",
	"Acid",
	"Burn",
	"ChillFreeze",
	"Stun",
	"Root",
	"PeelReroll",
	"Merge3",
	"BoardUnitCap",
	"OverflowCountdown",
	"BossChapters",
})

table.freeze(KeywordRegistry)

return KeywordRegistry
