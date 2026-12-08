--!strict
-- Pure deterministic Active Player Avatar positioning (off-track 6x3 grid),
-- Tile Captain passive auras, and Track Disruptor starter Class Active Skills.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")

type MatchState = MatchTypes.MatchState
type ActionResult = MatchTypes.ActionResult
type ClassId = MatchTypes.ClassId
type EnemyState = MatchTypes.EnemyState

local AvatarClassLogic = {}

local function isValidTileIndex(tileIdx: number): boolean
	return tileIdx >= 1 and tileIdx <= GameConfig.GRID_SIZE and math.floor(tileIdx) == tileIdx
end

local function findNearestTrackPointToTile(tileIdx: number): (number, number)
	local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
	local loopLen = TrackGeometry.getLoopLength()
	local bestX = tilePos.x
	local bestZ = tilePos.z
	local bestDistSq = math.huge
	for d = 0, math.floor(loopLen), 2 do
		local p = TrackGeometry.sampleTrackPosition(d)
		local dx = p.x - tilePos.x
		local dz = p.z - tilePos.z
		local dSq = dx * dx + dz * dz
		if dSq < bestDistSq then
			bestDistSq = dSq
			bestX = p.x
			bestZ = p.z
		end
	end
	return bestX, bestZ
end

function AvatarClassLogic.moveAvatarToTile(state: MatchState, tileIndex: number): ActionResult
	if state.status ~= "Active" then
		return { ok = false, reason = "MatchNotActive" }
	end
	if not isValidTileIndex(tileIndex) then
		return { ok = false, reason = "InvalidTileIndex" }
	end
	state.avatarTileIndex = tileIndex
	-- Arriving on a silenced tile cleanses Disruptor silence
	if state.tileSilences[tileIndex] ~= nil then
		state.tileSilences[tileIndex] = nil
	end
	state.aurasDirty = true
	return {
		ok = true,
		tileIndex = tileIndex,
	}
end

function AvatarClassLogic.applyTileCaptainAura(state: MatchState): ()
	local tileIdx = state.avatarTileIndex
	if not isValidTileIndex(tileIdx) then
		return
	end
	local aura = state.tileAuras[tileIdx]
	if aura == nil then
		return
	end
	local classDef = GameConfig.getClassDef(state.avatarClassId)
	aura.rangeBonus += classDef.rangeBonus
	aura.bossDamageBonus += classDef.bossDamageBonus
	aura.attackSpeedBonus += classDef.attackSpeedBonus
	aura.procRateBonus += classDef.procRateBonus
end

function AvatarClassLogic.stepAvatarCooldown(state: MatchState, dt: number): ()
	if state.status ~= "Active" or dt <= 0 then
		return
	end
	if state.avatarSkillCooldown > 0 then
		state.avatarSkillCooldown = math.max(0, state.avatarSkillCooldown - dt)
	end
end

function AvatarClassLogic.canCastActiveSkill(state: MatchState): boolean
	return state.status == "Active" and state.avatarSkillCooldown <= 0
end

function AvatarClassLogic.castActiveSkill(state: MatchState): ActionResult
	if state.status ~= "Active" then
		return { ok = false, reason = "MatchNotActive" }
	end
	if state.avatarSkillCooldown > 0 then
		return { ok = false, reason = "SkillOnCooldown" }
	end

	local classId: ClassId = state.avatarClassId
	local classDef = GameConfig.getClassDef(classId)
	state.avatarSkillCooldown = classDef.cooldownSeconds
	state.avatarSkillCooldownMax = classDef.cooldownSeconds

	if classId == "Tactician" then
		for i = 1, #state.enemies do
			local enemy = state.enemies[i]
			if enemy.hp > 0 then
				enemy.totalDistanceTraveled =
					math.max(0, enemy.totalDistanceTraveled - GameConfig.TACTICIAN_PUSHBACK_STUDS)
				local drSteps = GameConfig.BOSS_CC_DR_STEPS
				local drMult = 1.0
				if enemy.isBoss then
					drMult = drSteps[enemy.debuffs.rootDrCount + 1] or GameConfig.BOSS_CC_DR_MIN
					enemy.debuffs.rootDrCount += 1
				end
				enemy.debuffs.rootTimer =
					math.max(enemy.debuffs.rootTimer, GameConfig.TACTICIAN_ROOT_DURATION * drMult)
			end
		end
	elseif classId == "Breaker" then
		-- Target highest-priority Boss/Mini-Boss/Bounty, else strongest alive enemy
		local bestTarget: EnemyState? = nil
		local bestScore = -1
		for i = 1, #state.enemies do
			local enemy = state.enemies[i]
			if enemy.hp > 0 then
				local score = (if enemy.isBoss then 1e12 else 0) + enemy.hp + enemy.shield
				if score > bestScore then
					bestScore = score
					bestTarget = enemy
				end
			end
		end
		if bestTarget ~= nil then
			if bestTarget.shield > 0 then
				local crack = bestTarget.shield * GameConfig.BREAKER_SHIELD_CRACK_RATIO
				bestTarget.shield = math.max(0, bestTarget.shield - crack)
			end
			bestTarget.debuffs.woundedStacks = math.min(
				GameConfig.WOUNDED_MAX_STACKS,
				bestTarget.debuffs.woundedStacks + GameConfig.BREAKER_WOUNDED_STACKS
			)
			bestTarget.debuffs.woundedTimer =
				math.max(bestTarget.debuffs.woundedTimer, GameConfig.BREAKER_WOUNDED_DURATION)
		end
	else
		-- Broker: drop a BountyZone on the track nearest to the Avatar's tile
		local zx, zz = findNearestTrackPointToTile(state.avatarTileIndex)
		table.insert(state.trackZones, {
			id = state.nextZoneId,
			kind = "BountyZone",
			x = zx,
			z = zz,
			radius = GameConfig.BROKER_ZONE_RADIUS,
			remaining = GameConfig.BROKER_ZONE_DURATION,
			slowPercent = 0,
			slowDuration = 0,
			bonusGold = GameConfig.BROKER_ZONE_BONUS_GOLD,
			bonusDice = GameConfig.BROKER_ZONE_BONUS_DICE,
		})
		state.nextZoneId += 1
	end

	return { ok = true }
end

return table.freeze(AvatarClassLogic)
