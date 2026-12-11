--!strict
-- Pure internal factory for spawning wave enemies, Swarm adds, Mini-Bosses, Chapter Bosses, and Bounties.

local MatchTypes = require("../MatchTypes")
local DebuffRules = require("./DebuffRules")

type BossArchetype = MatchTypes.BossArchetype
type EnemySpecialization = MatchTypes.EnemySpecialization
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState

export type EnemySpawnParams = {
	hp: number,
	shield: number?,
	baseSpeed: number,
	totalDistanceTraveled: number?,
	killGold: number,
	isBoss: boolean,
	isMiniBoss: boolean?,
	isChapterBoss: boolean?,
	isBounty: boolean?,
	bossChapter: number?,
	bossArchetype: BossArchetype?,
	disruptorCooldown: number?,
	specialization: EnemySpecialization?,
}

local EnemyFactory = {}

function EnemyFactory.spawnEnemy(state: MatchState, params: EnemySpawnParams): EnemyState
	local shield = if params.shield ~= nil then params.shield else 0
	local distance = if params.totalDistanceTraveled ~= nil then params.totalDistanceTraveled else 0
	local specialization: EnemySpecialization = if params.specialization ~= nil
		then params.specialization
		else if shield > 0 then "Shielded" else "Basic"
	local bossArchetype: BossArchetype = if params.bossArchetype ~= nil
		then params.bossArchetype
		else "None"

	local enemy: EnemyState = {
		id = state.nextEnemyId,
		hp = params.hp,
		maxHp = params.hp,
		shield = shield,
		maxShield = shield,
		baseSpeed = params.baseSpeed,
		totalDistanceTraveled = distance,
		killGold = params.killGold,
		isBoss = params.isBoss,
		isMiniBoss = if params.isMiniBoss ~= nil then params.isMiniBoss else false,
		isChapterBoss = if params.isChapterBoss ~= nil then params.isChapterBoss else false,
		isBounty = params.isBounty,
		bossChapter = params.bossChapter,
		bossArchetype = bossArchetype,
		disruptorCooldown = if params.disruptorCooldown ~= nil then params.disruptorCooldown else 0,
		specialization = specialization,
		debuffs = DebuffRules.createEnemyDebuffs(),
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

return table.freeze(EnemyFactory)
