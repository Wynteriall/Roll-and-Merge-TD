--!strict
-- Data-driven per-Unit combat kit registry (basic attacks, Tech Skills, cadence/proc tuning)
-- co-located with UnitCatalog so new units scale without editing CombatLogic.

local GameConfig = require("./GameConfig")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")
local DamageResolver = require("./CombatInternal/DamageResolver")
local DebuffEngine = require("./CombatInternal/DebuffEngine")
local TargetingShapes = require("./CombatInternal/TargetingShapes")

type AttackShape = MatchTypes.AttackShape
type CombatStepResult = MatchTypes.CombatStepResult
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TileAuraStats = MatchTypes.TileAuraStats
type UnitDefinition = MatchTypes.UnitDefinition
type UnitId = MatchTypes.UnitId
type UnitInstanceState = MatchTypes.UnitInstanceState

export type UnitActionContext = {
	state: MatchState,
	tileIndex: number,
	tileX: number,
	tileZ: number,
	unitId: UnitId,
	def: UnitDefinition,
	unitInst: UnitInstanceState,
	aura: TileAuraStats,
	baseDamage: number,
	effectiveRange: number,
	rangeSq: number,
	primaryIdx: number,
	primaryTarget: EnemyState,
	targetX: number,
	targetZ: number,
	enemyX: { number },
	enemyZ: { number },
	enemyPosCount: number,
	result: CombatStepResult,
	rng: RngFn?,
}

export type UnitKit = {
	tuning: { [string]: number },
	basicAttack: ((ctx: UnitActionContext) -> ())?,
	techSkill: ((ctx: UnitActionContext) -> ())?,
}

local UnitBehaviorRegistry = {}

local scratchTargets: { number } = {}
local scratchUnitHitReq: DamageResolver.UnitHitRequest? = nil
local scratchUnitSplashReq: DamageResolver.UnitSplashRequest? = nil

local function recordShot(
	ctx: UnitActionContext,
	enemyId: number,
	damage: number,
	shape: AttackShape,
	isSkill: boolean,
	isCrit: boolean,
	targetX: number,
	targetZ: number,
	radius: number,
	goldProc: number
): ()
	table.insert(ctx.result.shots, {
		tileIndex = ctx.tileIndex,
		enemyId = enemyId,
		damage = damage,
		unitId = ctx.unitId,
		damageType = ctx.def.damageType,
		shape = shape,
		isSkill = isSkill,
		isCrit = isCrit,
		targetX = targetX,
		targetZ = targetZ,
		radius = radius,
		goldProc = goldProc,
	})
end

local function hitEnemy(
	ctx: UnitActionContext,
	enemy: EnemyState,
	enemyIdx: number,
	rawDamage: number
): (number, boolean)
	local req: DamageResolver.UnitHitRequest
	local existing = scratchUnitHitReq
	if existing == nil then
		req = {
			state = ctx.state,
			enemy = enemy,
			rawDamage = rawDamage,
			def = ctx.def,
			tileIndex = ctx.tileIndex,
			breaksFreeze = false,
			result = ctx.result,
			rng = ctx.rng,
			enemyX = ctx.enemyX,
			enemyZ = ctx.enemyZ,
			enemyPosCount = ctx.enemyPosCount,
			enemyIdx = enemyIdx,
		}
		scratchUnitHitReq = req
	else
		req = existing
		req.state = ctx.state
		req.enemy = enemy
		req.rawDamage = rawDamage
		req.def = ctx.def
		req.tileIndex = ctx.tileIndex
		req.breaksFreeze = false
		req.result = ctx.result
		req.rng = ctx.rng
		req.enemyX = ctx.enemyX
		req.enemyZ = ctx.enemyZ
		req.enemyPosCount = ctx.enemyPosCount
		req.enemyIdx = enemyIdx
	end
	return DamageResolver.applyUnitHit(req)
end

local function splashArea(
	ctx: UnitActionContext,
	radius: number,
	rawDamage: number
): (number, boolean)
	local req: DamageResolver.UnitSplashRequest
	local existing = scratchUnitSplashReq
	if existing == nil then
		req = {
			state = ctx.state,
			enemyX = ctx.enemyX,
			enemyZ = ctx.enemyZ,
			enemyPosCount = ctx.enemyPosCount,
			centerX = ctx.targetX,
			centerZ = ctx.targetZ,
			radius = radius,
			rawDamage = rawDamage,
			def = ctx.def,
			tileIndex = ctx.tileIndex,
			result = ctx.result,
			rng = ctx.rng,
		}
		scratchUnitSplashReq = req
	else
		req = existing
		req.state = ctx.state
		req.enemyX = ctx.enemyX
		req.enemyZ = ctx.enemyZ
		req.enemyPosCount = ctx.enemyPosCount
		req.centerX = ctx.targetX
		req.centerZ = ctx.targetZ
		req.radius = radius
		req.rawDamage = rawDamage
		req.def = ctx.def
		req.tileIndex = ctx.tileIndex
		req.result = ctx.result
		req.rng = ctx.rng
	end
	return DamageResolver.applyUnitSplash(req)
end

local function executeDefaultShapeAttack(ctx: UnitActionContext): ()
	local def = ctx.def
	local shape = def.shape
	if shape == "Splash" then
		local totalDmg, anyCrit = splashArea(ctx, def.splashRadius, ctx.baseDamage)
		recordShot(
			ctx,
			ctx.primaryTarget.id,
			totalDmg,
			"Splash",
			false,
			anyCrit,
			ctx.targetX,
			ctx.targetZ,
			def.splashRadius,
			0
		)
	elseif shape == "Line" or shape == "Chain" or shape == "MultiTarget" then
		local targetIndices = TargetingShapes.selectTargetsForShape(
			ctx.state.enemies,
			ctx.enemyX,
			ctx.enemyZ,
			ctx.tileX,
			ctx.tileZ,
			ctx.primaryIdx,
			def,
			ctx.effectiveRange,
			scratchTargets
		)
		local falloff = if shape == "Chain"
			then (if def.chainFalloff ~= nil
				then def.chainFalloff
				else GameConfig.DEFAULT_CHAIN_FALLOFF)
			else 1.0
		local mult = 1.0
		for tPos = 1, #targetIndices do
			local hitIdx = targetIndices[tPos]
			local hitTarget = ctx.state.enemies[hitIdx]
			if hitTarget ~= nil and hitTarget.hp > 0 then
				local applied, isCrit = hitEnemy(ctx, hitTarget, hitIdx, ctx.baseDamage * mult)
				recordShot(
					ctx,
					hitTarget.id,
					applied,
					shape,
					false,
					isCrit,
					ctx.enemyX[hitIdx],
					ctx.enemyZ[hitIdx],
					0,
					0
				)
				mult *= falloff
			end
		end
	else
		local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, ctx.baseDamage)
		recordShot(
			ctx,
			ctx.primaryTarget.id,
			applied,
			"Single",
			false,
			isCrit,
			ctx.targetX,
			ctx.targetZ,
			0,
			0
		)
	end
end

local function applyAdjacentTileSurge(
	state: MatchState,
	srcTileIdx: number,
	radiusTiles: number,
	duration: number,
	attackSpeedBonus: number,
	energyRechargeBonus: number?
): ()
	local col1, row1 = MatchUtil.getTileColRow(srcTileIdx)

	for otherIdx = 1, GameConfig.GRID_SIZE do
		if otherIdx ~= srcTileIdx then
			local col2, row2 = MatchUtil.getTileColRow(otherIdx)
			if math.max(math.abs(col1 - col2), math.abs(row1 - row2)) <= radiusTiles then
				local prev = state.tileSurges[otherIdx]
				if prev ~= nil and prev.remaining > 0 then
					prev.remaining = math.max(prev.remaining, duration)
					prev.attackSpeedBonus = math.max(prev.attackSpeedBonus, attackSpeedBonus)
					if energyRechargeBonus ~= nil then
						local prevEr = prev.energyRechargeBonus or 0
						local prevErRem = prev.energyRechargeRemaining or 0
						prev.energyRechargeBonus = math.max(prevEr, energyRechargeBonus)
						prev.energyRechargeRemaining = math.max(prevErRem, duration)
					end
				else
					state.tileSurges[otherIdx] = {
						remaining = duration,
						attackSpeedBonus = attackSpeedBonus,
						energyRechargeBonus = energyRechargeBonus,
						energyRechargeRemaining = if energyRechargeBonus ~= nil
							then duration
							else nil,
					}
				end
			end
		end
	end
end

local C1_TUNING = table.freeze({
	burstRounds = 5,
	burstDamageMult = 1.15,
})

local C2_TUNING = table.freeze({
	burstCadence = 4,
	burstDamageMult = 1.9,
	woundedBaseDuration = 4.0,
	woundedBurstDuration = 8.0,
})

local C3_TUNING = table.freeze({
	procChance = 0.28,
	procGold = 3,
})

local C4_TUNING = table.freeze({
	skillDamageMult = 2.2,
	skillRadius = 8.5,
})

local C5_TUNING = table.freeze({
	skillDamageMult = 1.6,
	skillRadius = 6.0,
	surgeRadiusTiles = 1,
	surgeAttackSpeedBonus = 0.35,
	surgeDuration = 4.0,
	lv12SurgeEnergyRechargeBonus = 0.25,
})

local C6_COOLANT_DEF = UnitCatalog.get("C6_Coolant")
local C6_TUNING = table.freeze({
	chillSlow = 0.22,
	chillDuration = 3.0,
	skillDamageMult = 1.5,
	skillRadius = 6.5,
	frostSlow = 0.40,
	frostSlowDuration = 2.5,
	frostZoneDuration = C6_COOLANT_DEF.skillZoneDuration or 3.5,
	frostChillStacks = 1,
})

local KITS: { [UnitId]: UnitKit } = table.freeze({
	C1_Trooper = table.freeze({
		tuning = C1_TUNING,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local currentIdx: number? = ctx.primaryIdx
			local rounds = math.max(1, math.floor(C1_TUNING.burstRounds))
			for _ = 1, rounds do
				if currentIdx == nil or ctx.state.enemies[currentIdx].hp <= 0 then
					currentIdx = TargetingShapes.selectPrimaryTarget(
						ctx.state.enemies,
						ctx.enemyX,
						ctx.enemyZ,
						ctx.tileX,
						ctx.tileZ,
						ctx.rangeSq,
						"First"
					)
				end
				if currentIdx == nil then
					break
				end
				local roundTarget = ctx.state.enemies[currentIdx]
				local applied, isCrit = hitEnemy(
					ctx,
					roundTarget,
					currentIdx,
					ctx.baseDamage * C1_TUNING.burstDamageMult
				)
				recordShot(
					ctx,
					roundTarget.id,
					applied,
					"Single",
					true,
					isCrit,
					ctx.enemyX[currentIdx],
					ctx.enemyZ[currentIdx],
					0,
					0
				)
			end
		end,
	}),
	C2_Marksman = table.freeze({
		tuning = C2_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			ctx.unitInst.shotCount += 1
			local isHeavyBurst = (ctx.unitInst.shotCount % C2_TUNING.burstCadence == 0)
			local mult = if isHeavyBurst then C2_TUNING.burstDamageMult else 1.0
			local woundedDuration = if isHeavyBurst
				then C2_TUNING.woundedBurstDuration
				else C2_TUNING.woundedBaseDuration

			local applied, isCrit =
				hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, ctx.baseDamage * mult)
			if ctx.primaryTarget.hp > 0 then
				DebuffEngine.applyWounded(ctx.primaryTarget, woundedDuration)
			end
			recordShot(
				ctx,
				ctx.primaryTarget.id,
				applied,
				"Single",
				false,
				isCrit,
				ctx.targetX,
				ctx.targetZ,
				0,
				0
			)
		end,
		techSkill = nil,
	}),
	C3_Collector = table.freeze({
		tuning = C3_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, ctx.baseDamage)
			local goldProc = 0
			local procChance = math.min(1, C3_TUNING.procChance + ctx.aura.economyProcBonus)
			if MatchUtil.sampleRandom01(ctx.rng) < procChance then
				goldProc = C3_TUNING.procGold
				ctx.state.gold += goldProc
				table.insert(ctx.result.goldProcs, {
					tileIndex = ctx.tileIndex,
					enemyId = ctx.primaryTarget.id,
					amount = goldProc,
				})
			end
			recordShot(
				ctx,
				ctx.primaryTarget.id,
				applied,
				"Single",
				false,
				isCrit,
				ctx.targetX,
				ctx.targetZ,
				0,
				goldProc
			)
		end,
		techSkill = nil,
	}),
	C4_Scatter = table.freeze({
		tuning = C4_TUNING,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local totalDmg, anyCrit =
				splashArea(ctx, C4_TUNING.skillRadius, ctx.baseDamage * C4_TUNING.skillDamageMult)
			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				true,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				C4_TUNING.skillRadius,
				0
			)
		end,
	}),
	C5_Relay = table.freeze({
		tuning = C5_TUNING,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local energyRechargeBonus = if ctx.unitInst.level >= 12
				then C5_TUNING.lv12SurgeEnergyRechargeBonus
				else nil
			applyAdjacentTileSurge(
				ctx.state,
				ctx.tileIndex,
				C5_TUNING.surgeRadiusTiles,
				C5_TUNING.surgeDuration,
				C5_TUNING.surgeAttackSpeedBonus,
				energyRechargeBonus
			)

			local totalDmg, anyCrit =
				splashArea(ctx, C5_TUNING.skillRadius, ctx.baseDamage * C5_TUNING.skillDamageMult)
			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				true,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				C5_TUNING.skillRadius,
				0
			)
		end,
	}),
	C6_Coolant = table.freeze({
		tuning = C6_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, ctx.baseDamage)
			if ctx.primaryTarget.hp > 0 then
				DebuffEngine.applyChill(
					ctx.primaryTarget,
					C6_TUNING.chillSlow,
					C6_TUNING.chillDuration * (1 + ctx.aura.controlProcBonus),
					0
				)
			end
			recordShot(
				ctx,
				ctx.primaryTarget.id,
				applied,
				"Single",
				false,
				isCrit,
				ctx.targetX,
				ctx.targetZ,
				0,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local effectiveSlowDuration = C6_TUNING.frostSlowDuration
				* (1 + ctx.aura.controlProcBonus)
			local radius = C6_TUNING.skillRadius
			local radiusSq = radius * radius
			local totalDmg = 0
			local anyCrit = false
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			for eIdx = 1, enemyCount do
				local targetEnemy = enemies[eIdx]
				if targetEnemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(
							ctx,
							targetEnemy,
							eIdx,
							ctx.baseDamage * C6_TUNING.skillDamageMult
						)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if targetEnemy.hp > 0 then
							DebuffEngine.applyChill(
								targetEnemy,
								C6_TUNING.frostSlow,
								effectiveSlowDuration,
								C6_TUNING.frostChillStacks
							)
						end
					end
				end
			end

			DebuffEngine.spawnFrostPocketZone(
				ctx.state,
				ctx.targetX,
				ctx.targetZ,
				radius,
				C6_TUNING.frostZoneDuration,
				C6_TUNING.frostSlow,
				effectiveSlowDuration
			)

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				true,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
	}),
})

function UnitBehaviorRegistry.getKit(unitId: UnitId): UnitKit
	return KITS[unitId]
end

function UnitBehaviorRegistry.hasTechSkill(unitId: UnitId): boolean
	local kit = KITS[unitId]
	return kit ~= nil and kit.techSkill ~= nil
end

function UnitBehaviorRegistry.executeBasicAttack(ctx: UnitActionContext): ()
	local kit = KITS[ctx.unitId]
	if kit ~= nil and kit.basicAttack ~= nil then
		kit.basicAttack(ctx)
		return
	end
	executeDefaultShapeAttack(ctx)
end

function UnitBehaviorRegistry.executeTechSkill(ctx: UnitActionContext): ()
	local kit = KITS[ctx.unitId]
	if kit ~= nil and kit.techSkill ~= nil then
		kit.techSkill(ctx)
	end
end

return table.freeze(UnitBehaviorRegistry)
