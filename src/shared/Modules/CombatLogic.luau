--!strict
-- Narrow 3-function deterministic combat interface backed by CombatInternal modules
-- and the data-driven UnitBehaviorRegistry.

local AvatarClassLogic = require("./AvatarClassLogic")
local CombatTelemetry = require("./CombatTelemetry")
local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")
local UnitBehaviorRegistry = require("./UnitBehaviorRegistry")
local DebuffEngine = require("./CombatInternal/DebuffEngine")
local TargetingShapes = require("./CombatInternal/TargetingShapes")
local WaveDirector = require("./CombatInternal/WaveDirector")

type CombatStepResult = MatchTypes.CombatStepResult
type EnemyDebuffState = MatchTypes.EnemyDebuffState
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TelemetrySourceId = MatchTypes.TelemetrySourceId
type TileAuraStats = MatchTypes.TileAuraStats
type UnitId = MatchTypes.UnitId

export type TileCombatStats = MatchTypes.TileCombatStats

local CombatLogic = {}

local scratchPostX: { number } = {}
local scratchPostZ: { number } = {}
local scratchActionCtx: UnitBehaviorRegistry.UnitActionContext? = nil

local function makeEmptyResult(): CombatStepResult
	return {
		shots = {},
		kills = {},
		goldProcs = {},
		waveStarted = nil,
		waveGoldAwarded = 0,
		miniBossRewardUnitId = nil,
		miniBossBonusDice = 0,
		chapterBossDefeated = nil,
		wonNow = false,
		lostNow = false,
	}
end

local function zeroAuraStats(stats: TileAuraStats): ()
	stats.attackBonus = 0
	stats.attackSpeedBonus = 0
	stats.critChanceBonus = 0
	stats.critDamageBonus = 0
	stats.energyRechargeBonus = 0
	stats.empDamageBonus = 0
	stats.techSkillDamageBonus = 0
	stats.rangeBonus = 0
	stats.bossDamageBonus = 0
	stats.controlProcBonus = 0
	stats.economyProcBonus = 0
end

local function recomputeBoardAuras(state: MatchState): ()
	for i = 1, GameConfig.GRID_SIZE do
		state.tileAuraRecipientCounts[i] = 0
		local entry = state.tileAuras[i]
		if entry == nil then
			entry = {
				attackBonus = 0,
				attackSpeedBonus = 0,
				critChanceBonus = 0,
				critDamageBonus = 0,
				energyRechargeBonus = 0,
				empDamageBonus = 0,
				techSkillDamageBonus = 0,
				rangeBonus = 0,
				bossDamageBonus = 0,
				controlProcBonus = 0,
				economyProcBonus = 0,
			}
			state.tileAuras[i] = entry
		else
			zeroAuraStats(entry)
		end
	end

	for srcIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[srcIdx]
		if tile ~= nil and tile.count > 0 then
			local def = GameConfig.getUnitDef(tile.unitId)
			local cfg = def.auraConfig
			if cfg ~= nil then
				local unitRecipients = 0
				for uIdx = 1, tile.count do
					local inst = tile.units[uIdx]
					local level = if inst ~= nil then inst.level else 1
					local scope: MatchTypes.AuraScope = TargetingShapes.resolveAuraScope(cfg, level)
					local extraRange = if level >= 6 and cfg.lv6RangeBonus ~= nil
						then cfg.lv6RangeBonus
						else 0
					local extraEr = if level >= 12 and cfg.lv12EnergyRechargeBonus ~= nil
						then cfg.lv12EnergyRechargeBonus
						else 0
					local empBonus = cfg.empDamageBonus or 0
					local skillBonus = cfg.techSkillDamageBonus or 0

					for dstIdx = 1, GameConfig.GRID_SIZE do
						if
							(cfg.includeSelf or dstIdx ~= srcIdx)
							and TargetingShapes.isTileInAuraScope(
								srcIdx,
								dstIdx,
								scope,
								cfg.radiusTiles,
								def.range,
								state.boardLayout
							)
						then
							local dst = state.tileAuras[dstIdx]
							dst.attackBonus += cfg.attackBonus
							dst.attackSpeedBonus += cfg.attackSpeedBonus
							dst.critChanceBonus += cfg.critChanceBonus
							dst.critDamageBonus += cfg.critDamageBonus
							dst.energyRechargeBonus += cfg.energyRechargeBonus + extraEr
							dst.empDamageBonus += empBonus
							dst.techSkillDamageBonus += skillBonus
							dst.rangeBonus += extraRange
							local dstTile = state.tiles[dstIdx]
							if dstTile ~= nil and dstTile.count > 0 then
								unitRecipients += 1
							end
						end
					end
				end
				state.tileAuraRecipientCounts[srcIdx] = unitRecipients
			end
		end
	end

	AvatarClassLogic.applyTileCaptainAura(state)
	state.aurasDirty = false
end

local function ensureTileAura(state: MatchState, tileIndex: number): TileAuraStats
	if state.aurasDirty or state.tileAuras[tileIndex] == nil then
		recomputeBoardAuras(state)
	end
	return state.tileAuras[tileIndex]
end

local function computeTileRawModifiers(
	state: MatchState,
	tileIndex: number,
	aura: TileAuraStats
): (number, number, number, boolean, boolean, number)
	local attackBonus = aura.attackBonus
	local attackSpeedBonus = aura.attackSpeedBonus
	local energyRechargeBonus = aura.energyRechargeBonus

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		attackSpeedBonus += surge.attackSpeedBonus
		if surge.attackBonus ~= nil then
			attackBonus += surge.attackBonus
		end
		if
			surge.energyRechargeBonus ~= nil
			and (surge.energyRechargeRemaining == nil or surge.energyRechargeRemaining > 0)
		then
			energyRechargeBonus += surge.energyRechargeBonus
		end
	end

	local slow = state.tileSlows[tileIndex]
	local isSlowed = slow ~= nil and slow.remaining > 0
	local slowFactor = if isSlowed and slow ~= nil
		then 1 - math.clamp(slow.slowAmount, 0, 0.75)
		else 1.0

	local tile = state.tiles[tileIndex]
	local isSilenced = false
	if tile ~= nil and tile.count > 0 then
		local def = GameConfig.getUnitDef(tile.unitId)
		local silenceRemaining = state.tileSilences[tileIndex]
		isSilenced = def.energyCost > 0 and silenceRemaining ~= nil and silenceRemaining > 0
	end

	return attackBonus, attackSpeedBonus, energyRechargeBonus, isSilenced, isSlowed, slowFactor
end

function CombatLogic.computeDebuffMask(debuffs: EnemyDebuffState): number
	return DebuffEngine.computeDebuffMask(debuffs)
end

function CombatLogic.getTileStats(state: MatchState, tileIndex: number): TileCombatStats
	local aura = ensureTileAura(state, tileIndex)
	local attackBonus, rawAsBonus, rawErBonus, isSilenced, isSlowed, slowFactor =
		computeTileRawModifiers(state, tileIndex, aura)
	local attackSpeedMultiplier = 1 + math.min(rawAsBonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
	if isSlowed then
		attackSpeedMultiplier = math.max(0.25, attackSpeedMultiplier * slowFactor)
	end
	local energyRechargeMultiplier =
		math.max(0.1, 1 + math.min(rawErBonus, GameConfig.MAX_ENERGY_RECHARGE_BONUS))
	local critChanceBonus = aura.critChanceBonus
	local critDamageBonus = aura.critDamageBonus

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		if surge.critChanceBonus ~= nil then
			critChanceBonus += surge.critChanceBonus
		end
		if surge.critDamageBonus ~= nil then
			critDamageBonus += surge.critDamageBonus
		end
	end

	return {
		aura = aura,
		attackBonus = attackBonus,
		attackSpeedMultiplier = attackSpeedMultiplier,
		energyRechargeMultiplier = energyRechargeMultiplier,
		critChanceBonus = critChanceBonus,
		critDamageBonus = critDamageBonus,
		rangeBonus = aura.rangeBonus,
		bossDamageBonus = aura.bossDamageBonus,
		controlProcBonus = aura.controlProcBonus,
		economyProcBonus = aura.economyProcBonus,
		isSilenced = isSilenced,
		isSlowed = isSlowed,
	}
end

function CombatLogic.step(state: MatchState, dt: number, rng: RngFn?): CombatStepResult
	local result = makeEmptyResult()
	if state.status ~= "Active" or dt <= 0 then
		return result
	end

	state.elapsedSeconds += dt

	-- 1. Recompute cached auras only when dirty, and tick avatar / draft / tile / zone / enemy timers
	if state.aurasDirty then
		recomputeBoardAuras(state)
	end

	local hasActiveBoss = state.activeBossEnemyId ~= nil or state.activeBountyEnemyId ~= nil
	if not hasActiveBoss then
		for i = 1, #state.enemies do
			if state.enemies[i].isBoss then
				hasActiveBoss = true
				break
			end
		end
	end
	CombatTelemetry.stepTime(state.telemetry, dt, hasActiveBoss)

	local avatarTile = state.tiles[state.avatarTileIndex]
	if avatarTile ~= nil and avatarTile.count > 0 then
		local avatarSource: TelemetrySourceId =
			CombatTelemetry.getClassSourceId(state.avatarClassId)
		CombatTelemetry.recordAuraUptime(state.telemetry, avatarSource, dt)
	end

	AvatarClassLogic.stepAvatarCooldown(state, dt)
	WaveDirector.stepDraftTimeout(state, dt)
	DebuffEngine.tickTileTimers(state, dt)
	DebuffEngine.tickTrackZones(state, dt)
	DebuffEngine.tickEnemies(state, dt, result, rng)

	-- 2. Wave cadence & staggered enemy spawning
	WaveDirector.stepWavesAndSpawns(state, dt, result)

	-- 3. Independent unit ticking and combat (sample enemy positions lazily, including mid-step Splitter spawns)
	local positionsSampled = false
	local sampledCount = 0

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			local unitId: UnitId = tile.unitId
			local auraRecipients = state.tileAuraRecipientCounts[tileIdx] or 0
			if auraRecipients > 0 then
				CombatTelemetry.recordAuraUptime(state.telemetry, unitId, dt * auraRecipients)
			end
			local def = GameConfig.getUnitDef(unitId)
			local aura = ensureTileAura(state, tileIdx)
			local attackBonus, rawAsBonus, rawErBonus, isSilenced, isSlowed, slowFactor =
				computeTileRawModifiers(state, tileIdx, aura)
			local empAuraBonus = if def.damageType == "EMP" then aura.empDamageBonus else 0
			local upgradeMult = GameConfig.getDamageMultiplierForRarity(def.rarity, state.upgrades)
			local baseDamage = def.damage * upgradeMult * (1 + attackBonus + empAuraBonus)
			local tileX, tileZ = TrackGeometry.getTileXZ("Active", tileIdx, state.boardLayout)
			local effectiveRange = def.range + aura.rangeBonus
			local rangeSq = effectiveRange * effectiveRange

			for uIdx = 1, tile.count do
				local unitInst = tile.units[uIdx]
				if unitInst ~= nil then
					UnitBehaviorRegistry.stepInstanceTimers(unitInst, dt)
					local instAsBonus, instErBonus =
						UnitBehaviorRegistry.getInstanceModifiers(unitId, unitInst)
					local effectiveAsMult = 1
						+ math.min(rawAsBonus + instAsBonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
					if isSlowed then
						effectiveAsMult = math.max(0.25, effectiveAsMult * slowFactor)
					end
					local energyRechargeMult = math.max(
						0.1,
						1 + math.min(rawErBonus + instErBonus, GameConfig.MAX_ENERGY_RECHARGE_BONUS)
					)

					if not isSilenced and def.energyCost > 0 and def.energyPerSec > 0 then
						unitInst.energy = math.min(
							def.energyCost,
							unitInst.energy + def.energyPerSec * energyRechargeMult * dt
						)
					end

					if unitInst.attackCooldown > 0 then
						unitInst.attackCooldown =
							math.max(0, unitInst.attackCooldown - dt * effectiveAsMult)
					end

					if unitInst.attackCooldown <= 0 then
						local liveEnemyCount = #state.enemies
						if liveEnemyCount > 0 then
							if not positionsSampled or liveEnemyCount > sampledCount then
								for i = sampledCount + 1, liveEnemyCount do
									local ex, ez = TrackGeometry.sampleTrackXZ(
										state.enemies[i].totalDistanceTraveled,
										state.boardLayout
									)
									scratchPostX[i] = ex
									scratchPostZ[i] = ez
								end
								sampledCount = liveEnemyCount
								positionsSampled = true
							end

							local primaryIdx = TargetingShapes.selectPrimaryTarget(
								state.enemies,
								scratchPostX,
								scratchPostZ,
								tileX,
								tileZ,
								rangeSq,
								def.targeting,
								def.preferShielded
							)

							if primaryIdx ~= nil then
								unitInst.attackCooldown = 1 / def.attackRate
								local primaryTarget = state.enemies[primaryIdx]
								local targetX = scratchPostX[primaryIdx]
								local targetZ = scratchPostZ[primaryIdx]

								local actionCtx: UnitBehaviorRegistry.UnitActionContext
								local existingActionCtx = scratchActionCtx
								if existingActionCtx == nil then
									actionCtx = {
										state = state,
										tileIndex = tileIdx,
										tileX = tileX,
										tileZ = tileZ,
										unitId = unitId,
										def = def,
										unitInst = unitInst,
										aura = aura,
										baseDamage = baseDamage,
										effectiveRange = effectiveRange,
										rangeSq = rangeSq,
										primaryIdx = primaryIdx,
										primaryTarget = primaryTarget,
										targetX = targetX,
										targetZ = targetZ,
										enemyX = scratchPostX,
										enemyZ = scratchPostZ,
										enemyPosCount = sampledCount,
										result = result,
										rng = rng,
									}
									scratchActionCtx = actionCtx
								else
									actionCtx = existingActionCtx
									actionCtx.state = state
									actionCtx.tileIndex = tileIdx
									actionCtx.tileX = tileX
									actionCtx.tileZ = tileZ
									actionCtx.unitId = unitId
									actionCtx.def = def
									actionCtx.unitInst = unitInst
									actionCtx.aura = aura
									actionCtx.baseDamage = baseDamage
									actionCtx.effectiveRange = effectiveRange
									actionCtx.rangeSq = rangeSq
									actionCtx.primaryIdx = primaryIdx
									actionCtx.primaryTarget = primaryTarget
									actionCtx.targetX = targetX
									actionCtx.targetZ = targetZ
									actionCtx.enemyX = scratchPostX
									actionCtx.enemyZ = scratchPostZ
									actionCtx.enemyPosCount = sampledCount
									actionCtx.result = result
									actionCtx.rng = rng
								end

								if
									not isSilenced
									and def.energyCost > 0
									and unitInst.energy >= def.energyCost
									and UnitBehaviorRegistry.hasTechSkill(unitId)
								then
									local skillBonus = aura.techSkillDamageBonus
									local surge = state.tileSurges[tileIdx]
									if
										surge ~= nil
										and surge.nextSkillDamageBonus ~= nil
										and surge.nextSkillDamageBonus > 0
									then
										skillBonus += surge.nextSkillDamageBonus
										surge.nextSkillDamageBonus = nil
										surge.nextSkillDamageRemaining = nil
									end
									actionCtx.baseDamage = baseDamage * (1 + skillBonus)
									unitInst.energy = 0
									CombatTelemetry.recordSkillCast(state.telemetry, unitId)
									UnitBehaviorRegistry.executeTechSkill(actionCtx)
								else
									UnitBehaviorRegistry.executeBasicAttack(actionCtx)
									if
										not isSilenced
										and def.energyCost > 0
										and def.energyOnHit > 0
									then
										unitInst.energy = math.min(
											def.energyCost,
											unitInst.energy + def.energyOnHit * energyRechargeMult
										)
									end
								end
							end
						end
					end
				end
			end
		end
	end

	-- 4. Post-combat compaction, Bounties, Chapter Boss timer, Mob Cap overflow, and Victory
	WaveDirector.stepPostCombat(state, dt, result)

	return result
end

return table.freeze(CombatLogic)
