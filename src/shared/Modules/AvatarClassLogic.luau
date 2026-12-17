--!strict
-- Pure deterministic Active Player Avatar positioning (off-track 6x3 grid),
-- Tile Captain passive auras, and Track Disruptor starter Class Active Skills.

local CombatTelemetry = require("./CombatTelemetry")
local GameConfig = require("./GameConfig")
local DebuffRules = require("./MatchInternal/DebuffRules")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")

type MatchState = MatchTypes.MatchState
type ActionResult = MatchTypes.ActionResult
type ClassId = MatchTypes.ClassId
type EnemyState = MatchTypes.EnemyState
type TelemetrySourceId = MatchTypes.TelemetrySourceId

local AvatarClassLogic = {}

local function findNearestTrackPointToTile(
	tileIdx: number,
	boardLayout: MatchTypes.BoardLayoutId?
): (number, number)
	local tilePos = TrackGeometry.getTilePosition("Active", tileIdx, boardLayout)
	local loopLen = TrackGeometry.getLoopLength(boardLayout)
	local bestX = tilePos.x
	local bestZ = tilePos.z
	local bestDistSq = math.huge
	for d = 0, math.floor(loopLen), 2 do
		local p = TrackGeometry.sampleTrackPosition(d, boardLayout)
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
	if not MatchUtil.isValidTileIndex(tileIndex) then
		return { ok = false, reason = "InvalidTileIndex" }
	end
	state.avatarTileIndex = tileIndex

	local cleansed = false
	-- Arriving on a disrupted or telegraphed tile cleanses it and grants brief immunity
	if state.tileSilences[tileIndex] ~= nil then
		state.tileSilences[tileIndex] = nil
		cleansed = true
	end
	if state.tileSlows[tileIndex] ~= nil then
		state.tileSlows[tileIndex] = nil
		cleansed = true
	end
	for eIdx = 1, #state.enemies do
		local enemy = state.enemies[eIdx]
		local telegraphTiles = enemy.jammerTelegraphTiles
		if telegraphTiles ~= nil and (enemy.jammerTelegraphRemaining or 0) > 0 then
			for tIdx = #telegraphTiles, 1, -1 do
				if telegraphTiles[tIdx] == tileIndex then
					table.remove(telegraphTiles, tIdx)
					cleansed = true
				end
			end
			if #telegraphTiles == 0 then
				enemy.jammerTelegraphRemaining = 0
				enemy.jammerTelegraphDuration = 0
				enemy.jammerTelegraphTiles = nil
			end
		end
	end
	if cleansed then
		state.tileCleanseImmunity[tileIndex] = math.max(
			state.tileCleanseImmunity[tileIndex] or 0,
			GameConfig.AVATAR_CLEANSE_IMMUNITY_SECONDS
		)
	end

	state.aurasDirty = true
	return {
		ok = true,
		tileIndex = tileIndex,
	}
end

function AvatarClassLogic.applyTileCaptainAura(state: MatchState): ()
	local tileIdx = state.avatarTileIndex
	if not MatchUtil.isValidTileIndex(tileIdx) then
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
	aura.controlProcBonus += classDef.controlProcBonus
	aura.economyProcBonus += classDef.economyProcBonus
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
	local sourceId: TelemetrySourceId = CombatTelemetry.getClassSourceId(classId)
	state.avatarSkillCooldown = classDef.cooldownSeconds
	state.avatarSkillCooldownMax = classDef.cooldownSeconds
	CombatTelemetry.recordSkillCast(state.telemetry, sourceId)

	if classId == "Tactician" then
		local rootHits = 0
		local rootDurationTotal = 0
		for i = 1, #state.enemies do
			local enemy = state.enemies[i]
			if enemy.hp > 0 then
				enemy.totalDistanceTraveled =
					math.max(0, enemy.totalDistanceTraveled - GameConfig.TACTICIAN_PUSHBACK_STUDS)
				local appliedRoot = DebuffRules.applyRoot(enemy, GameConfig.TACTICIAN_ROOT_DURATION)
				if appliedRoot > 0 then
					rootHits += 1
					rootDurationTotal += appliedRoot
				end
			end
		end
		if rootHits > 0 then
			CombatTelemetry.recordDebuff(state.telemetry, sourceId, rootHits, rootDurationTotal)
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
				bestTarget.shieldRegenDelay = GameConfig.OVERCHARGE_SHIELD_REGEN_DELAY
				CombatTelemetry.recordDamage(
					state.telemetry,
					sourceId,
					crack,
					crack,
					bestTarget.isBoss or bestTarget.isBounty == true,
					false
				)
			end
			DebuffRules.applyWounded(
				bestTarget,
				GameConfig.BREAKER_WOUNDED_DURATION,
				GameConfig.BREAKER_WOUNDED_STACKS
			)
			CombatTelemetry.recordDebuff(
				state.telemetry,
				sourceId,
				1,
				GameConfig.BREAKER_WOUNDED_DURATION
			)
		end
	else
		-- Broker: drop a BountyZone on the track nearest to the Avatar's tile
		local zx, zz = findNearestTrackPointToTile(state.avatarTileIndex, state.boardLayout)
		table.insert(state.trackZones, {
			id = state.nextZoneId,
			kind = "BountyZone",
			sourceId = sourceId,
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
		CombatTelemetry.recordAuraUptime(state.telemetry, sourceId, GameConfig.BROKER_ZONE_DURATION)
	end

	return { ok = true }
end

return table.freeze(AvatarClassLogic)
