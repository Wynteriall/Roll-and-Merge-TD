--!strict
-- Pure internal factory for spawning wave enemies, Swarm adds, Mini-Bosses, Chapter Bosses, and Bounties.

local EnemyCatalog = require("../EnemyCatalog")
local MatchTypes = require("../MatchTypes")
local DebuffRules = require("./DebuffRules")

type BossArchetype = MatchTypes.BossArchetype
type EnemyId = MatchTypes.EnemyId
type EnemySpecialization = MatchTypes.EnemySpecialization
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState

export type EnemySpawnParams = {
	enemyId: EnemyId?,
	hp: number,
	shield: number?,
	baseSpeed: number,
	totalDistanceTraveled: number?,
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
	jammerCooldown: number?,
	specialization: EnemySpecialization?,
}

local EnemyFactory = {}

function EnemyFactory.spawnEnemy(state: MatchState, params: EnemySpawnParams): EnemyState
	local shield = if params.shield ~= nil then params.shield else 0
	local distance = if params.totalDistanceTraveled ~= nil then params.totalDistanceTraveled else 0
	local isElite = params.isElite == true
	local def = if params.enemyId ~= nil then EnemyCatalog.tryGet(params.enemyId) else nil
	local specialization: EnemySpecialization = if params.specialization ~= nil
		then params.specialization
		elseif def ~= nil then def.specialization
		elseif shield > 0 then "Shielded"
		else "Basic"
	local bossArchetype: BossArchetype = if params.bossArchetype ~= nil
		then params.bossArchetype
		else "None"
	local secondaryBossArchetype: BossArchetype = if params.secondaryBossArchetype ~= nil
		then params.secondaryBossArchetype
		else "None"
	local mobCapWeight = if params.mobCapWeight ~= nil
		then params.mobCapWeight
		elseif params.isBounty == true then 0
		elseif def ~= nil then (if isElite then def.eliteMobCapWeight else def.mobCapWeight)
		else 1

	local enemy: EnemyState = {
		id = state.nextEnemyId,
		enemyId = params.enemyId,
		hp = params.hp,
		maxHp = params.hp,
		shield = shield,
		maxShield = shield,
		baseSpeed = params.baseSpeed,
		totalDistanceTraveled = distance,
		killGold = params.killGold,
		mobCapWeight = mobCapWeight,
		isBoss = params.isBoss,
		isMiniBoss = if params.isMiniBoss ~= nil then params.isMiniBoss else false,
		isChapterBoss = if params.isChapterBoss ~= nil then params.isChapterBoss else false,
		isBounty = params.isBounty,
		isElite = isElite,
		isBossSummoned = if params.isBossSummoned ~= nil then params.isBossSummoned else false,
		bossChapter = params.bossChapter,
		bossArchetype = bossArchetype,
		secondaryBossArchetype = secondaryBossArchetype,
		disruptorCooldown = if params.disruptorCooldown ~= nil then params.disruptorCooldown else 0,
		onDeathSplitEnemyId = params.onDeathSplitEnemyId,
		onDeathSplitCount = params.onDeathSplitCount,
		shieldRegenRate = params.shieldRegenRate,
		shieldRegenDelay = 0,
		jammerCooldown = params.jammerCooldown,
		jammerTelegraphRemaining = 0,
		jammerTelegraphDuration = 0,
		jammerTelegraphTiles = nil,
		specialization = specialization,
		debuffs = DebuffRules.createEnemyDebuffs(),
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

return table.freeze(EnemyFactory)
