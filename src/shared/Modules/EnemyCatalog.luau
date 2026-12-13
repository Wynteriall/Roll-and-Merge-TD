--!strict
-- Layer 1 of the 3-Layer Modular Enemy Engine:
-- Pure Luau registry of the 8 core alien bug chassis, chapter wave pools,
-- mob-cap weights, and runtime extensibility hooks for future MOB_* additions.

local MatchTypes = require("./MatchTypes")

type BossArchetype = MatchTypes.BossArchetype
type ChapterEnemyPool = MatchTypes.ChapterEnemyPool
type CoreEnemyId = MatchTypes.CoreEnemyId
type EnemyCategory = MatchTypes.EnemyCategory
type EnemyDefinition = MatchTypes.EnemyDefinition
type EnemyId = MatchTypes.EnemyId
type EnemySpecialization = MatchTypes.EnemySpecialization
type EnemyState = MatchTypes.EnemyState
type EnemyVisualShape = MatchTypes.EnemyVisualShape

local EnemyCatalog = {}

local CORE_IDS: { CoreEnemyId } = {
	"MOB_Drone",
	"MOB_Beetle",
	"MOB_Skitter",
	"MOB_Broodling",
	"MOB_Pod",
	"MOB_Aegis",
	"MOB_Jammer",
	"MOB_Bounty",
}
EnemyCatalog.CORE_IDS = CORE_IDS

local CORE_ID_SET: { [string]: boolean } = {}
for i = 1, #CORE_IDS do
	CORE_ID_SET[CORE_IDS[i]] = true
end
table.freeze(CORE_ID_SET)

local CORE_DEFS: { [CoreEnemyId]: EnemyDefinition } = {
	MOB_Drone = table.freeze({
		id = "MOB_Drone",
		displayName = "Hive Drone",
		category = "Normal" :: EnemyCategory,
		canBeElite = false,
		specialization = "Basic" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 1.0,
		speedFactor = 1.0,
		shieldRatio = 0,
		mobCapWeight = 1,
		eliteMobCapWeight = 1,
		goldFactor = 1.0,
		minWave = 1,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Drone" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 1.85,
			sizeY = 1.55,
			sizeZ = 2.0,
			heightOffset = 0,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 64, g = 38, b = 46 }),
			accentColor = table.freeze({ r = 239, g = 68, b = 68 }),
		}),
	}),
	MOB_Beetle = table.freeze({
		id = "MOB_Beetle",
		displayName = "Ironback Beetle",
		category = "Normal" :: EnemyCategory,
		canBeElite = true,
		specialization = "Tank" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 3.0,
		speedFactor = 0.72,
		shieldRatio = 0,
		mobCapWeight = 1,
		eliteMobCapWeight = 2,
		goldFactor = 1.5,
		minWave = 4,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Beetle" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 2.9,
			sizeY = 1.85,
			sizeZ = 2.75,
			heightOffset = 0,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 78, g = 62, b = 50 }),
			accentColor = table.freeze({ r = 245, g = 158, b = 11 }),
		}),
	}),
	MOB_Skitter = table.freeze({
		id = "MOB_Skitter",
		displayName = "Razor Skitter",
		category = "Normal" :: EnemyCategory,
		canBeElite = false,
		specialization = "Runner" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 0.68,
		speedFactor = 1.7,
		shieldRatio = 0,
		mobCapWeight = 1,
		eliteMobCapWeight = 1,
		goldFactor = 1.0,
		minWave = 6,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Skitter" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 1.35,
			sizeY = 0.95,
			sizeZ = 2.45,
			heightOffset = 0,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 112, g = 38, b = 38 }),
			accentColor = table.freeze({ r = 251, g = 146, b = 60 }),
		}),
	}),
	MOB_Broodling = table.freeze({
		id = "MOB_Broodling",
		displayName = "Hive Broodling",
		category = "ChapterAdd" :: EnemyCategory,
		canBeElite = false,
		specialization = "Basic" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 0.30,
		speedFactor = 1.3,
		shieldRatio = 0,
		mobCapWeight = 1,
		eliteMobCapWeight = 1,
		goldFactor = 0.25,
		minWave = 1,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Broodling" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 1.05,
			sizeY = 0.85,
			sizeZ = 1.2,
			heightOffset = 0,
			shape = "Ball" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 78, g = 102, b = 46 }),
			accentColor = table.freeze({ r = 163, g = 230, b = 53 }),
		}),
	}),
	MOB_Pod = table.freeze({
		id = "MOB_Pod",
		displayName = "Brood Pod",
		category = "Normal" :: EnemyCategory,
		canBeElite = true,
		specialization = "Splitter" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 1.35,
		speedFactor = 0.85,
		shieldRatio = 0,
		mobCapWeight = 1,
		eliteMobCapWeight = 1,
		goldFactor = 1.4,
		minWave = 8,
		onDeathSplitEnemyId = "MOB_Broodling",
		onDeathSplitCount = 2,
		eliteSplitCount = 3,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Pod" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 2.45,
			sizeY = 2.35,
			sizeZ = 2.55,
			heightOffset = 0,
			shape = "Ball" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 66, g = 94, b = 48 }),
			accentColor = table.freeze({ r = 190, g = 242, b = 100 }),
		}),
	}),
	MOB_Aegis = table.freeze({
		id = "MOB_Aegis",
		displayName = "Aegis Scarab",
		category = "Normal" :: EnemyCategory,
		canBeElite = true,
		specialization = "Shielded" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 1.1,
		speedFactor = 1.0,
		shieldRatio = 1.0,
		mobCapWeight = 1,
		eliteMobCapWeight = 1,
		goldFactor = 1.4,
		minWave = 3,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Aegis" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 2.15,
			sizeY = 1.75,
			sizeZ = 2.35,
			heightOffset = 0,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 36, g = 52, b = 74 }),
			accentColor = table.freeze({ r = 56, g = 189, b = 248 }),
		}),
	}),
	MOB_Jammer = table.freeze({
		id = "MOB_Jammer",
		displayName = "Static Jammer",
		category = "Elite" :: EnemyCategory,
		canBeElite = true,
		specialization = "Disruptor" :: EnemySpecialization,
		secondarySpecialization = nil,
		hpFactor = 2.0,
		speedFactor = 1.0,
		shieldRatio = 0.35,
		mobCapWeight = 2,
		eliteMobCapWeight = 2,
		goldFactor = 2.0,
		minWave = 16,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = true,
		pulseInterval = 6.0,
		pulseTelegraphDuration = 1.5,
		pulseEffectDuration = 3.0,
		pulseTargetCount = 2,
		pulseSlowAmount = 0.35,
		visualArchetype = "MOB_Jammer" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 1.9,
			sizeY = 1.5,
			sizeZ = 2.25,
			heightOffset = 0.95,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 94, g = 44, b = 140 }),
			accentColor = table.freeze({ r = 192, g = 132, b = 252 }),
		}),
	}),
	MOB_Bounty = table.freeze({
		id = "MOB_Bounty",
		displayName = "Supply Scarab",
		category = "Bounty" :: EnemyCategory,
		canBeElite = false,
		specialization = "Shielded" :: EnemySpecialization,
		secondarySpecialization = "Tank" :: EnemySpecialization,
		hpFactor = 1.0,
		speedFactor = 0.95,
		shieldRatio = 0.35,
		mobCapWeight = 0,
		eliteMobCapWeight = 0,
		goldFactor = 0,
		minWave = 1,
		onDeathSplitEnemyId = nil,
		onDeathSplitCount = 0,
		eliteSplitCount = 0,
		canStaticPulse = false,
		pulseInterval = 0,
		pulseTelegraphDuration = 0,
		pulseEffectDuration = 0,
		pulseTargetCount = 0,
		pulseSlowAmount = 0,
		visualArchetype = "MOB_Bounty" :: CoreEnemyId,
		visual = table.freeze({
			sizeX = 2.8,
			sizeY = 2.1,
			sizeZ = 3.0,
			heightOffset = 0,
			shape = "Block" :: EnemyVisualShape,
			bodyColor = table.freeze({ r = 202, g = 138, b = 4 }),
			accentColor = table.freeze({ r = 250, g = 204, b = 21 }),
		}),
	}),
}

local enemiesById: { [EnemyId]: EnemyDefinition } = {}
local orderedIds: { EnemyId } = {}
for i = 1, #CORE_IDS do
	local id: CoreEnemyId = CORE_IDS[i]
	enemiesById[id] = CORE_DEFS[id]
	table.insert(orderedIds, id)
end
table.freeze(CORE_IDS)

local chapterPools: { [BossArchetype]: ChapterEnemyPool } = {
	None = {
		normal = { "MOB_Drone" },
		elite = { "MOB_Aegis" },
		chapterAdd = nil,
	},
	Colossus = {
		normal = { "MOB_Drone", "MOB_Beetle" },
		elite = { "MOB_Beetle", "MOB_Aegis" },
		chapterAdd = nil,
	},
	Blitz = {
		normal = { "MOB_Drone", "MOB_Skitter" },
		elite = { "MOB_Aegis" },
		chapterAdd = nil,
	},
	Swarm = {
		normal = { "MOB_Drone", "MOB_Pod" },
		elite = { "MOB_Pod" },
		chapterAdd = "MOB_Broodling",
	},
	Disruptor = {
		normal = { "MOB_Drone", "MOB_Aegis" },
		elite = { "MOB_Jammer" },
		chapterAdd = nil,
	},
}

local function removeFromList(list: { EnemyId }, target: EnemyId): ()
	for i = #list, 1, -1 do
		if list[i] == target then
			table.remove(list, i)
		end
	end
end

function EnemyCatalog.tryGet(enemyId: EnemyId): EnemyDefinition?
	return enemiesById[enemyId]
end

function EnemyCatalog.get(enemyId: EnemyId): EnemyDefinition
	local def = enemiesById[enemyId]
	if def == nil then
		error("Unknown EnemyId: " .. tostring(enemyId))
	end
	return def
end

function EnemyCatalog.getAll(): { [EnemyId]: EnemyDefinition }
	return enemiesById
end

function EnemyCatalog.getOrderedIds(): { EnemyId }
	return orderedIds
end

function EnemyCatalog.getChapterPool(archetype: BossArchetype): ChapterEnemyPool
	return chapterPools[archetype] or chapterPools["None" :: BossArchetype]
end

function EnemyCatalog.register(def: EnemyDefinition): ()
	if enemiesById[def.id] == nil then
		table.insert(orderedIds, def.id)
	end
	enemiesById[def.id] = def
end

function EnemyCatalog.addToChapterPool(
	archetype: BossArchetype,
	slot: "normal" | "elite",
	enemyId: EnemyId
): ()
	if enemiesById[enemyId] == nil then
		error("Cannot add unregistered EnemyId to chapter pool: " .. tostring(enemyId))
	end
	local pool = chapterPools[archetype] or chapterPools["None" :: BossArchetype]
	local list = if slot == "normal" then pool.normal else pool.elite
	for i = 1, #list do
		if list[i] == enemyId then
			return
		end
	end
	table.insert(list, enemyId)
end

function EnemyCatalog.unregister(enemyId: EnemyId): ()
	if CORE_ID_SET[enemyId] then
		error("Cannot unregister core enemy chassis: " .. tostring(enemyId))
	end
	enemiesById[enemyId] = nil
	removeFromList(orderedIds, enemyId)
	for _, pool in pairs(chapterPools) do
		removeFromList(pool.normal, enemyId)
		removeFromList(pool.elite, enemyId)
		if pool.chapterAdd == enemyId then
			pool.chapterAdd = nil
		end
	end
end

function EnemyCatalog.getMobCapWeight(enemy: EnemyState): number
	if enemy.mobCapWeight ~= nil then
		return enemy.mobCapWeight
	end
	if enemy.isBounty == true then
		return 0
	end
	return 1
end

function EnemyCatalog.computeMobCapLoad(enemies: { EnemyState }): number
	local total = 0
	for i = 1, #enemies do
		local enemy = enemies[i]
		if enemy.hp > 0 then
			total += EnemyCatalog.getMobCapWeight(enemy)
		end
	end
	return total
end

function EnemyCatalog.resolveVisualArchetype(
	enemyId: EnemyId?,
	specialization: EnemySpecialization?,
	isBounty: boolean?
): CoreEnemyId
	if isBounty == true then
		return "MOB_Bounty" :: CoreEnemyId
	end
	if enemyId ~= nil then
		local def = enemiesById[enemyId]
		if def ~= nil then
			return def.visualArchetype
		end
	end
	if specialization == "Tank" then
		return "MOB_Beetle" :: CoreEnemyId
	elseif specialization == "Runner" then
		return "MOB_Skitter" :: CoreEnemyId
	elseif specialization == "Splitter" then
		return "MOB_Pod" :: CoreEnemyId
	elseif specialization == "Shielded" then
		return "MOB_Aegis" :: CoreEnemyId
	elseif specialization == "Disruptor" then
		return "MOB_Jammer" :: CoreEnemyId
	end
	return "MOB_Drone" :: CoreEnemyId
end

return table.freeze(EnemyCatalog)
