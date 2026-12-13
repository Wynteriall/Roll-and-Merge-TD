--!strict
-- Layers 2 & 3 of the 3-Layer Modular Enemy Engine:
-- Pure Luau scaling curves and composable MOD_* modifier pipeline.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type BossArchetype = MatchTypes.BossArchetype
type EnemyId = MatchTypes.EnemyId
type EnemyModifierConfig = MatchTypes.EnemyModifierConfig
type EnemyModifierId = MatchTypes.EnemyModifierId
type EnemyScalingCurve = MatchTypes.EnemyScalingCurve
type EnemySpecialization = MatchTypes.EnemySpecialization

export type ResolvedWaveRules = {
	hpMultiplier: number,
	shieldMultiplier: number,
	speedMultiplier: number,
	spawnIntervalMult: number,
	spawnDensityMultiplier: number,
	bossTimerMultiplier: number,
	bountyPayoutMultiplier: number,
	overchargeTier: number,
	fissionTier: number,
	staticTier: number,
	dualTraitActive: boolean,
	injectStaticJammers: number,
}

export type SpawnModifierTarget = {
	enemyId: EnemyId?,
	hp: number,
	shield: number?,
	baseSpeed: number,
	isBoss: boolean,
	isMiniBoss: boolean?,
	isChapterBoss: boolean?,
	isBounty: boolean?,
	isElite: boolean?,
	specialization: EnemySpecialization?,
	bossArchetype: BossArchetype?,
	secondaryBossArchetype: BossArchetype?,
	disruptorCooldown: number?,
	onDeathSplitEnemyId: EnemyId?,
	onDeathSplitCount: number?,
	shieldRegenRate: number?,
	jammerCooldown: number?,
}

export type EnemyModifierDefinition = {
	id: string,
	displayName: string,
	maxTier: number,
	rewardMultiplierPerTier: number,
	counterTag: string,
	telegraphIcon: string,
	applyToWave: ((tier: number, rules: ResolvedWaveRules) -> ())?,
	applyToSpawn: ((tier: number, spawn: SpawnModifierTarget) -> ())?,
}

local EnemyModifiers = {}

local CORE_IDS: { EnemyModifierId } = {
	"MOD_Intensity",
	"MOD_Overcharge",
	"MOD_Frenzy",
	"MOD_Fission",
	"MOD_Static",
	"MOD_DualTrait",
}
table.freeze(CORE_IDS)
EnemyModifiers.CORE_IDS = CORE_IDS

local CORE_ID_SET: { [string]: boolean } = {}
for i = 1, #CORE_IDS do
	CORE_ID_SET[CORE_IDS[i]] = true
end
table.freeze(CORE_ID_SET)

local SECONDARY_ARCHETYPE_MAP: { [BossArchetype]: BossArchetype } = {
	None = "None",
	Colossus = "Disruptor",
	Disruptor = "Colossus",
	Blitz = "Swarm",
	Swarm = "Blitz",
}
table.freeze(SECONDARY_ARCHETYPE_MAP)

local CORE_DEFS: { [EnemyModifierId]: EnemyModifierDefinition } = {
	MOD_Intensity = table.freeze({
		id = "MOD_Intensity",
		displayName = "Intensity Curve",
		maxTier = 10,
		rewardMultiplierPerTier = 0.15,
		counterTag = "Levels & Champions",
		telegraphIcon = "intensity",
		applyToWave = function(tier: number, rules: ResolvedWaveRules): ()
			rules.hpMultiplier *= (1 + tier * 0.25)
			rules.shieldMultiplier *= (1 + tier * 0.20)
			rules.bountyPayoutMultiplier *= (1 + tier * 0.15)
		end,
		applyToSpawn = function(tier: number, spawn: SpawnModifierTarget): ()
			spawn.hp = math.max(1, math.floor(spawn.hp * (1 + tier * 0.25)))
			local shield = spawn.shield or 0
			if shield > 0 then
				spawn.shield = math.floor(shield * (1 + tier * 0.20))
			end
		end,
	}),
	MOD_Overcharge = table.freeze({
		id = "MOD_Overcharge",
		displayName = "Carapace Overcharge",
		maxTier = 3,
		rewardMultiplierPerTier = 0.20,
		counterTag = "EMP & Acid",
		telegraphIcon = "overcharge",
		applyToWave = function(tier: number, rules: ResolvedWaveRules): ()
			rules.overchargeTier = tier
		end,
		applyToSpawn = function(tier: number, spawn: SpawnModifierTarget): ()
			if spawn.isBounty == true or spawn.enemyId == "MOB_Broodling" then
				return
			end
			local existingShield = spawn.shield or 0
			local isArmored = spawn.isBoss
				or spawn.isElite == true
				or spawn.specialization == "Tank"
				or spawn.specialization == "Shielded"
			local ratio = if isArmored
				then 0.25 + (tier - 1) * 0.10
				else math.min(0.35, 0.15 * tier)
			local nextShield = existingShield + math.floor(spawn.hp * ratio)
			spawn.shield = nextShield
			if tier >= 2 and nextShield > 0 then
				local regenRate = if tier == 2 then 0.04 else 0.07
				spawn.shieldRegenRate = math.max(spawn.shieldRegenRate or 0, regenRate)
			end
		end,
	}),
	MOD_Frenzy = table.freeze({
		id = "MOD_Frenzy",
		displayName = "Hyper-Metabolism",
		maxTier = 3,
		rewardMultiplierPerTier = 0.20,
		counterTag = "Control & Tactician",
		telegraphIcon = "frenzy",
		applyToWave = function(tier: number, rules: ResolvedWaveRules): ()
			rules.speedMultiplier *= (1 + tier * 0.15)
			rules.spawnIntervalMult *= math.max(0.55, 1 - tier * 0.12)
		end,
		applyToSpawn = function(tier: number, spawn: SpawnModifierTarget): ()
			if spawn.isBounty == true then
				return
			end
			spawn.baseSpeed *= (1 + tier * 0.15)
		end,
	}),
	MOD_Fission = table.freeze({
		id = "MOD_Fission",
		displayName = "Hive Fission",
		maxTier = 3,
		rewardMultiplierPerTier = 0.25,
		counterTag = "Splash & Burn",
		telegraphIcon = "fission",
		applyToWave = function(tier: number, rules: ResolvedWaveRules): ()
			rules.fissionTier = tier
		end,
		applyToSpawn = function(tier: number, spawn: SpawnModifierTarget): ()
			if spawn.isElite == true and not spawn.isBoss and spawn.enemyId ~= "MOB_Broodling" then
				spawn.onDeathSplitEnemyId = spawn.onDeathSplitEnemyId or "MOB_Broodling"
				spawn.onDeathSplitCount = math.min(5, (spawn.onDeathSplitCount or 0) + (1 + tier))
			end
		end,
	}),
	MOD_Static = table.freeze({
		id = "MOD_Static",
		displayName = "Static Surge",
		maxTier = 3,
		rewardMultiplierPerTier = 0.25,
		counterTag = "Avatar Cleanse",
		telegraphIcon = "static",
		applyToWave = function(tier: number, rules: ResolvedWaveRules): ()
			rules.staticTier = tier
			rules.injectStaticJammers = if tier >= 2 then 2 else 1
		end,
		applyToSpawn = function(tier: number, spawn: SpawnModifierTarget): ()
			if
				not spawn.isBoss
				and (spawn.enemyId == "MOB_Jammer" or spawn.specialization == "Disruptor")
			then
				local mult = math.max(0.7, 1 - (tier - 1) * 0.12)
				spawn.jammerCooldown = (spawn.jammerCooldown or GameConfig.JAMMER_INITIAL_COOLDOWN)
					* mult
			end
		end,
	}),
	MOD_DualTrait = table.freeze({
		id = "MOD_DualTrait",
		displayName = "Dual-Trait Bosses",
		maxTier = 1,
		rewardMultiplierPerTier = 0.35,
		counterTag = "Full Squad Synergy",
		telegraphIcon = "dual_trait",
		applyToWave = function(_tier: number, rules: ResolvedWaveRules): ()
			rules.dualTraitActive = true
		end,
		applyToSpawn = function(_tier: number, spawn: SpawnModifierTarget): ()
			local secondary = spawn.secondaryBossArchetype
			if not spawn.isChapterBoss or secondary == nil or secondary == "None" then
				return
			end
			if secondary == "Colossus" then
				spawn.hp = math.floor(spawn.hp * 1.25)
				spawn.shield = (spawn.shield or 0) + math.floor(spawn.hp * 0.15)
			elseif secondary == "Blitz" then
				spawn.baseSpeed *= 1.25
			elseif secondary == "Disruptor" then
				spawn.disruptorCooldown = GameConfig.DISRUPTOR_SILENCE_INTERVAL
			end
		end,
	}),
}

local modifiersById: { [string]: EnemyModifierDefinition } = {}
local orderedIds: { string } = {}
for i = 1, #CORE_IDS do
	local id: EnemyModifierId = CORE_IDS[i]
	modifiersById[id] = CORE_DEFS[id]
	table.insert(orderedIds, id)
end

local function clampModifierTier(def: EnemyModifierDefinition, rawTier: number?): number
	if rawTier == nil or rawTier <= 0 then
		return 0
	end
	return math.clamp(math.floor(rawTier), 0, math.max(1, def.maxTier))
end

function EnemyModifiers.createDefaultCurve(): EnemyScalingCurve
	return {
		hpMultiplier = 1.0,
		shieldMultiplier = 1.0,
		speedMultiplier = 1.0,
		spawnDensityMultiplier = 1.0,
		bossTimerMultiplier = 1.0,
		bountyPayoutMultiplier = 1.0,
	}
end

function EnemyModifiers.createDefaultModifiers(): EnemyModifierConfig
	return {}
end

function EnemyModifiers.tryGet(modId: string): EnemyModifierDefinition?
	return modifiersById[modId]
end

function EnemyModifiers.get(modId: string): EnemyModifierDefinition
	local def = modifiersById[modId]
	if def == nil then
		error("Unknown EnemyModifierId: " .. tostring(modId))
	end
	return def
end

function EnemyModifiers.getOrderedIds(): { string }
	return orderedIds
end

function EnemyModifiers.register(def: EnemyModifierDefinition): ()
	if modifiersById[def.id] == nil then
		table.insert(orderedIds, def.id)
	end
	modifiersById[def.id] = def
end

function EnemyModifiers.unregister(modId: string): ()
	if CORE_ID_SET[modId] then
		error("Cannot unregister core enemy modifier: " .. tostring(modId))
	end
	modifiersById[modId] = nil
	for i = #orderedIds, 1, -1 do
		if orderedIds[i] == modId then
			table.remove(orderedIds, i)
		end
	end
end

function EnemyModifiers.getTier(modifiers: EnemyModifierConfig?, modId: string): number
	if modifiers == nil then
		return 0
	end
	local def = modifiersById[modId]
	if def == nil then
		return 0
	end
	return clampModifierTier(def, modifiers[modId])
end

function EnemyModifiers.getSecondaryArchetype(primary: BossArchetype): BossArchetype
	return SECONDARY_ARCHETYPE_MAP[primary] or ("None" :: BossArchetype)
end

function EnemyModifiers.resolveBountyScaling(
	curve: EnemyScalingCurve?,
	modifiers: EnemyModifierConfig?
): (number, number, number)
	local intensityTier = EnemyModifiers.getTier(modifiers, "MOD_Intensity")
	local hpMult = (if curve ~= nil then curve.hpMultiplier else 1.0) * (1 + intensityTier * 0.25)
	local shieldMult = (if curve ~= nil then curve.shieldMultiplier else 1.0)
		* (1 + intensityTier * 0.20)
	local payoutMult = (if curve ~= nil then curve.bountyPayoutMultiplier else 1.0)
		* (1 + intensityTier * 0.15)
	return hpMult, shieldMult, payoutMult
end

function EnemyModifiers.resolveWaveRules(
	curve: EnemyScalingCurve?,
	modifiers: EnemyModifierConfig?
): ResolvedWaveRules
	local rules: ResolvedWaveRules = {
		hpMultiplier = if curve ~= nil then curve.hpMultiplier else 1.0,
		shieldMultiplier = if curve ~= nil then curve.shieldMultiplier else 1.0,
		speedMultiplier = if curve ~= nil then curve.speedMultiplier else 1.0,
		spawnIntervalMult = 1.0,
		spawnDensityMultiplier = if curve ~= nil then curve.spawnDensityMultiplier else 1.0,
		bossTimerMultiplier = if curve ~= nil then curve.bossTimerMultiplier else 1.0,
		bountyPayoutMultiplier = if curve ~= nil then curve.bountyPayoutMultiplier else 1.0,
		overchargeTier = 0,
		fissionTier = 0,
		staticTier = 0,
		dualTraitActive = false,
		injectStaticJammers = 0,
	}

	if modifiers ~= nil then
		for i = 1, #orderedIds do
			local id = orderedIds[i]
			local def = modifiersById[id]
			if def ~= nil and def.applyToWave ~= nil then
				local tier = clampModifierTier(def, modifiers[id])
				if tier > 0 then
					def.applyToWave(tier, rules)
				end
			end
		end
	end

	return rules
end

function EnemyModifiers.applyToEnemySpawn(
	spawn: SpawnModifierTarget,
	curve: EnemyScalingCurve?,
	modifiers: EnemyModifierConfig?
): SpawnModifierTarget
	if curve ~= nil then
		spawn.hp = math.max(1, math.floor(spawn.hp * curve.hpMultiplier))
		local shield = spawn.shield or 0
		if shield > 0 then
			spawn.shield = math.floor(shield * curve.shieldMultiplier)
		end
		spawn.baseSpeed = spawn.baseSpeed * curve.speedMultiplier
	end

	if modifiers ~= nil then
		for i = 1, #orderedIds do
			local id = orderedIds[i]
			local def = modifiersById[id]
			if def ~= nil and def.applyToSpawn ~= nil then
				local tier = clampModifierTier(def, modifiers[id])
				if tier > 0 then
					def.applyToSpawn(tier, spawn)
				end
			end
		end
	end

	return spawn
end

function EnemyModifiers.computeRewardMultiplier(modifiers: EnemyModifierConfig?): number
	local mult = 1.0
	if modifiers == nil then
		return mult
	end
	for i = 1, #orderedIds do
		local id = orderedIds[i]
		local def = modifiersById[id]
		if def ~= nil then
			local tier = clampModifierTier(def, modifiers[id])
			if tier > 0 then
				mult += tier * def.rewardMultiplierPerTier
			end
		end
	end
	return mult
end

return table.freeze(EnemyModifiers)
