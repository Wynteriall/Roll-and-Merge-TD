--!strict
-- Narrow 3-function deterministic combat interface backed by CombatInternal modules
-- and the data-driven UnitBehaviorRegistry.

local AvatarClassLogic = require("./AvatarClassLogic")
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

local function getTileColRow(tileIdx: number): (number, number)
	local zeroIdx = tileIdx - 1
	local col = (zeroIdx % GameConfig.GRID_COLS) + 1
	local row = math.floor(zeroIdx / GameConfig.GRID_COLS) + 1
	return col, row
end

local function zeroAuraStats(stats: TileAuraStats): ()
	stats.attackBonus = 0
	stats.attackSpeedBonus = 0
	stats.critChanceBonus = 0
	stats.critDamageBonus = 0
	stats.energyRechargeBonus = 0
	stats.rangeBonus = 0
	stats.bossDamageBonus = 0
	stats.controlProcBonus = 0
	stats.economyProcBonus = 0
end

local function recomputeBoardAuras(state: MatchState): ()
	for i = 1, GameConfig.GRID_SIZE do
		local entry = state.tileAuras[i]
		if entry == nil then
			entry = {
				attackBonus = 0,
				attackSpeedBonus = 0,
				critChanceBonus = 0,
				critDamageBonus = 0,
				energyRechargeBonus = 0,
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
				local col1, row1 = getTileColRow(srcIdx)
				local mult = tile.count
				for dstIdx = 1, GameConfig.GRID_SIZE do
					if cfg.includeSelf or dstIdx ~= srcIdx then
						local col2, row2 = getTileColRow(dstIdx)
						if
							math.max(math.abs(col1 - col2), math.abs(row1 - row2))
							<= cfg.radiusTiles
						then
							local dst = state.tileAuras[dstIdx]
							dst.attackBonus += cfg.attackBonus * mult
							dst.attackSpeedBonus += cfg.attackSpeedBonus * mult
							dst.critChanceBonus += cfg.critChanceBonus * mult
							dst.critDamageBonus += cfg.critDamageBonus * mult
							dst.energyRechargeBonus += cfg.energyRechargeBonus * mult
						end
					end
				end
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

function CombatLogic.computeDebuffMask(debuffs: EnemyDebuffState): number
	return DebuffEngine.computeDebuffMask(debuffs)
end

function CombatLogic.getTileStats(state: MatchState, tileIndex: number): TileCombatStats
	local aura = ensureTileAura(state, tileIndex)
	local attackBonus = aura.attackBonus
	local attackSpeedBonus = aura.attackSpeedBonus
	local critChanceBonus = aura.critChanceBonus
	local critDamageBonus = aura.critDamageBonus
	local energyRechargeBonus = aura.energyRechargeBonus

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		attackSpeedBonus += surge.attackSpeedBonus
		if surge.attackBonus ~= nil then
			attackBonus += surge.attackBonus
		end
		if surge.critChanceBonus ~= nil then
			critChanceBonus += surge.critChanceBonus
		end
		if surge.critDamageBonus ~= nil then
			critDamageBonus += surge.critDamageBonus
		end
		if surge.energyRechargeBonus ~= nil then
			energyRechargeBonus += surge.energyRechargeBonus
		end
	end

	local attackSpeedMultiplier = 1 + math.min(attackSpeedBonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
	local energyRechargeMultiplier =
		math.max(0.1, 1 + math.min(energyRechargeBonus, GameConfig.MAX_ENERGY_RECHARGE_BONUS))

	local tile = state.tiles[tileIndex]
	local isSilenced = false
	if tile ~= nil and tile.count > 0 then
		local def = GameConfig.getUnitDef(tile.unitId)
		local silenceRemaining = state.tileSilences[tileIndex]
		isSilenced = def.energyCost > 0 and silenceRemaining ~= nil and silenceRemaining > 0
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
	AvatarClassLogic.stepAvatarCooldown(state, dt)
	WaveDirector.stepDraftTimeout(state, dt)
	DebuffEngine.tickTileTimers(state, dt)
	DebuffEngine.tickTrackZones(state, dt)
	DebuffEngine.tickEnemies(state, dt, result, rng)

	-- 2. Wave cadence & staggered enemy spawning
	WaveDirector.stepWavesAndSpawns(state, dt, result)

	-- 3. Independent unit ticking and combat (sample enemy positions lazily only if a unit fires)
	local enemyCount = #state.enemies
	local positionsSampled = false

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local aura = ensureTileAura(state, tileIdx)
			local surge = state.tileSurges[tileIdx]
			local surgeActive = surge ~= nil and surge.remaining > 0
			local surgeAttackBonus = if surgeActive
					and surge ~= nil
					and surge.attackBonus ~= nil
				then surge.attackBonus
				else 0
			local surgeAsBonus = if surgeActive and surge ~= nil then surge.attackSpeedBonus else 0
			local surgeErBonus = if surgeActive
					and surge ~= nil
					and surge.energyRechargeBonus ~= nil
				then surge.energyRechargeBonus
				else 0
			local effectiveAsMult = 1
				+ math.min(aura.attackSpeedBonus + surgeAsBonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
			local energyRechargeMult = math.max(
				0.1,
				1
					+ math.min(
						aura.energyRechargeBonus + surgeErBonus,
						GameConfig.MAX_ENERGY_RECHARGE_BONUS
					)
			)
			local silenceRemaining = state.tileSilences[tileIdx]
			local isSilenced = def.energyCost > 0
				and silenceRemaining ~= nil
				and silenceRemaining > 0
			local upgradeMult = GameConfig.getDamageMultiplierForRarity(def.rarity, state.upgrades)
			local baseDamage = def.damage * upgradeMult * (1 + aura.attackBonus + surgeAttackBonus)
			local tileX, tileZ = TrackGeometry.getTileXZ("Active", tileIdx)
			local effectiveRange = def.range + aura.rangeBonus
			local rangeSq = effectiveRange * effectiveRange

			for uIdx = 1, tile.count do
				local unitInst = tile.units[uIdx]
				if unitInst ~= nil then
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

					if unitInst.attackCooldown <= 0 and enemyCount > 0 then
						if not positionsSampled then
							for i = 1, enemyCount do
								local ex, ez = TrackGeometry.sampleTrackXZ(
									state.enemies[i].totalDistanceTraveled
								)
								scratchPostX[i] = ex
								scratchPostZ[i] = ez
							end
							positionsSampled = true
						end

						local primaryIdx = TargetingShapes.selectPrimaryTarget(
							state.enemies,
							scratchPostX,
							scratchPostZ,
							tileX,
							tileZ,
							rangeSq,
							def.targeting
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
									enemyPosCount = enemyCount,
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
								actionCtx.enemyPosCount = enemyCount
								actionCtx.result = result
								actionCtx.rng = rng
							end

							if
								not isSilenced
								and def.energyCost > 0
								and unitInst.energy >= def.energyCost
								and UnitBehaviorRegistry.hasTechSkill(unitId)
							then
								unitInst.energy = 0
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

	-- 4. Post-combat compaction, Bounties, Chapter Boss timer, Mob Cap overflow, and Victory
	WaveDirector.stepPostCombat(state, dt, result)

	return result
end

return table.freeze(CombatLogic)
