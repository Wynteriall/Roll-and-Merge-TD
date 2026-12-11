--!strict
-- Pure Luau catalog for the 6 production Common Launch Defenders.

local MatchTypes = require("./MatchTypes")

type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId
type UnitDefinition = MatchTypes.UnitDefinition

local UnitCatalog = {}

local ORDERED_IDS: { UnitId } = {
	"C1_Trooper",
	"C2_Marksman",
	"C3_Collector",
	"C4_Scatter",
	"C5_Relay",
	"C6_Coolant",
}
table.freeze(ORDERED_IDS)

local UNITS: { [UnitId]: UnitDefinition } = table.freeze({
	C1_Trooper = table.freeze({
		id = "C1_Trooper" :: UnitId,
		displayName = "Trooper",
		faction = "Vanguard" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "SingleDPS" :: MatchTypes.Specialization,
		secondarySpec = nil,
		damageType = "Physical" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 14,
		attackRate = 1.25,
		range = 21,
		shape = "Single" :: MatchTypes.AttackShape,
		targeting = "First" :: MatchTypes.TargetingMode,
		splashRadius = 0,
		critChance = 0.05,
		critMult = 1.5,
		bossDamageMult = 1.0,
		empShieldMult = 1.0,
		passiveName = nil,
		passiveSummary = "Clean baseline single-target rifleman.",
		skillName = "Overdrive Burst",
		skillSummary = "Fires 5 rapid Physical rounds (1.15x each), retargeting on kill.",
		energyCost = 60,
		energyOnHit = 12,
		energyPerSec = 0,
		visualAssetId = nil,
		color = table.freeze({ r = 100, g = 116, b = 139 }),
		accentColor = table.freeze({ r = 6, g = 182, b = 212 }),
		poseStyle = "rifle",
		lv6Hook = "7 rounds + kill energy refund",
		lv12Hook = "Final slug amplified crit + self AS boost",
	}),
	C2_Marksman = table.freeze({
		id = "C2_Marksman" :: UnitId,
		displayName = "Marksman",
		faction = "Vanguard" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "Shred" :: MatchTypes.Specialization,
		secondarySpec = "BossKiller" :: MatchTypes.Specialization,
		damageType = "Physical" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 28,
		attackRate = 0.65,
		range = 28,
		shape = "Single" :: MatchTypes.AttackShape,
		targeting = "BossPriority" :: MatchTypes.TargetingMode,
		splashRadius = 0,
		critChance = 0.10,
		critMult = 1.6,
		bossDamageMult = 1.35,
		empShieldMult = 1.0,
		passiveName = "Piercing Cadence",
		passiveSummary = "Applies Wounded (+15% Phys, max 3). Every 4th shot fires 1.9x Heavy Burst + 8s Wounded.",
		skillName = nil,
		skillSummary = "None (passive burst specialist).",
		energyCost = 0,
		energyOnHit = 0,
		energyPerSec = 0,
		visualAssetId = nil,
		color = table.freeze({ r = 71, g = 85, b = 105 }),
		accentColor = table.freeze({ r = 239, g = 68, b = 68 }),
		poseStyle = "sniper",
		lv6Hook = "Every 3rd shot + extra Boss Wounded",
		lv12Hook = "Rear cone pierce Wounded",
	}),
	C3_Collector = table.freeze({
		id = "C3_Collector" :: UnitId,
		displayName = "Collector",
		faction = "Syndicate" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "Economy" :: MatchTypes.Specialization,
		secondarySpec = nil,
		damageType = "Physical" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 7,
		attackRate = 2.0,
		range = 15.5,
		shape = "Single" :: MatchTypes.AttackShape,
		targeting = "First" :: MatchTypes.TargetingMode,
		splashRadius = 0,
		critChance = 0.05,
		critMult = 1.5,
		bossDamageMult = 1.0,
		empShieldMult = 1.0,
		passiveName = "Bounty Harvest",
		passiveSummary = "28% chance on hit to award +3 Match Gold.",
		skillName = nil,
		skillSummary = "None (Attack Speed economy engine).",
		energyCost = 0,
		energyOnHit = 0,
		energyPerSec = 0,
		visualAssetId = nil,
		color = table.freeze({ r = 51, g = 65, b = 85 }),
		accentColor = table.freeze({ r = 250, g = 204, b = 21 }),
		poseStyle = "broker",
		lv6Hook = "Higher proc odds + 10th proc 2x Gold",
		lv12Hook = "Boss/Elite procs can drop Dice",
	}),
	C4_Scatter = table.freeze({
		id = "C4_Scatter" :: UnitId,
		displayName = "Scatter",
		faction = "Syndicate" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "SplashDPS" :: MatchTypes.Specialization,
		secondarySpec = nil,
		damageType = "Physical" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 16,
		attackRate = 0.78,
		range = 15.5,
		shape = "Splash" :: MatchTypes.AttackShape,
		targeting = "First" :: MatchTypes.TargetingMode,
		splashRadius = 5.5,
		critChance = 0.05,
		critMult = 1.5,
		bossDamageMult = 1.0,
		empShieldMult = 1.0,
		passiveName = nil,
		passiveSummary = "Explosive frag shells splash nearby bugs.",
		skillName = "Breach Salvo",
		skillSummary = "Wide 8.5s Physical AoE frag blast (2.2x damage).",
		energyCost = 65,
		energyOnHit = 15,
		energyPerSec = 0,
		visualAssetId = nil,
		color = table.freeze({ r = 41, g = 37, b = 36 }),
		accentColor = table.freeze({ r = 249, g = 115, b = 22 }),
		poseStyle = "rifle",
		lv6Hook = "Wider splash + micro-frag second pop",
		lv12Hook = "Energy refund per enemy hit",
	}),
	C5_Relay = table.freeze({
		id = "C5_Relay" :: UnitId,
		displayName = "Relay",
		faction = "FieldOps" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "Support" :: MatchTypes.Specialization,
		secondarySpec = nil,
		damageType = "EMP" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 8,
		attackRate = 1.0,
		range = 21,
		shape = "Splash" :: MatchTypes.AttackShape,
		targeting = "First" :: MatchTypes.TargetingMode,
		splashRadius = 4.2,
		auraConfig = table.freeze({
			radiusTiles = 1,
			includeSelf = false,
			attackBonus = 0,
			attackSpeedBonus = 0.12,
			critChanceBonus = 0,
			critDamageBonus = 0,
			energyRechargeBonus = 0,
		}),
		critChance = 0.05,
		critMult = 1.5,
		bossDamageMult = 1.0,
		empShieldMult = 2.0,
		passiveName = "Cadence Uplink",
		passiveSummary = "Adjacent tiles gain +12% Attack Speed per Relay unit.",
		skillName = "Tempo Overclock",
		skillSummary = "Adjacent allies +35% Attack Speed (4s) + EMP AoE pulse (1.6x).",
		energyCost = 70,
		energyOnHit = 10,
		energyPerSec = 4,
		visualAssetId = nil,
		color = table.freeze({ r = 226, g = 232, b = 240 }),
		accentColor = table.freeze({ r = 56, g = 189, b = 248 }),
		poseStyle = "tactician",
		lv6Hook = "Aura expands to In-Range",
		lv12Hook = "Surge grants Energy Recharge",
	}),
	C6_Coolant = table.freeze({
		id = "C6_Coolant" :: UnitId,
		displayName = "Coolant",
		faction = "Catalyst" :: MatchTypes.Faction,
		rarity = "Common" :: Rarity,
		primarySpec = "Control" :: MatchTypes.Specialization,
		secondarySpec = nil,
		damageType = "Elemental" :: MatchTypes.DamageType,
		maxStack = 3,
		damage = 9,
		attackRate = 1.1,
		range = 21,
		shape = "Single" :: MatchTypes.AttackShape,
		targeting = "First" :: MatchTypes.TargetingMode,
		splashRadius = 0,
		critChance = 0.08,
		critMult = 1.5,
		bossDamageMult = 1.0,
		empShieldMult = 1.0,
		passiveName = "Cryo Chill",
		passiveSummary = "Basic hits apply Chill (22% slow for 3s).",
		skillName = "Frost Pocket",
		skillSummary = "Cryo AoE (1.5x) + 3.5s frost zone (40% Chill).",
		skillZoneDuration = 3.5,
		energyCost = 65,
		energyOnHit = 10,
		energyPerSec = 3,
		visualAssetId = nil,
		color = table.freeze({ r = 203, g = 213, b = 225 }),
		accentColor = table.freeze({ r = 103, g = 232, b = 249 }),
		poseStyle = "rifle",
		lv6Hook = "Wider lingering frost patch",
		lv12Hook = "Repeated Chill triggers Freeze + Shatter",
	}),
})

local EMPTY_POOL: { UnitId } = table.freeze({})

local IDS_BY_RARITY: { [Rarity]: { UnitId } } = table.freeze({
	Common = ORDERED_IDS,
	Rare = EMPTY_POOL,
	Epic = EMPTY_POOL,
	Legendary = EMPTY_POOL,
	Champion = EMPTY_POOL,
})

function UnitCatalog.get(unitId: UnitId): UnitDefinition
	return UNITS[unitId]
end

function UnitCatalog.getIdsByRarity(rarity: Rarity): { UnitId }
	return IDS_BY_RARITY[rarity] or EMPTY_POOL
end

function UnitCatalog.hasRarityPool(rarity: Rarity): boolean
	local pool = IDS_BY_RARITY[rarity]
	return pool ~= nil and #pool > 0
end

function UnitCatalog.getAll(): { [UnitId]: UnitDefinition }
	return UNITS
end

function UnitCatalog.getOrderedIds(): { UnitId }
	return ORDERED_IDS
end

return table.freeze(UnitCatalog)
