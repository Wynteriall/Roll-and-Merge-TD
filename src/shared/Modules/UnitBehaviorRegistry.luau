--!strict
-- Data-driven per-Unit combat kit registry (basic attacks, Tech Skills, cadence/proc tuning)
-- co-located with UnitCatalog so new units scale without editing CombatLogic.

local GameConfig = require("./GameConfig")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchTypes = require("./MatchTypes")
local DamageResolver = require("./CombatInternal/DamageResolver")
local DebuffEngine = require("./CombatInternal/DebuffEngine")
local TargetingShapes = require("./CombatInternal/TargetingShapes")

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
	skillZoneDuration: number?,
	basicAttack: ((ctx: UnitActionContext) -> ())?,
	techSkill: ((ctx: UnitActionContext) -> ())?,
}

local UnitBehaviorRegistry = {}

local scratchTargets: { number } = {}

local function executeDefaultShapeAttack(ctx: UnitActionContext): ()
	local def = ctx.def
	local shape = def.shape
	if shape == "Splash" then
		local totalDmg, anyCrit = DamageResolver.applyUnitSplash(
			ctx.state,
			ctx.enemyX,
			ctx.enemyZ,
			ctx.enemyPosCount,
			ctx.targetX,
			ctx.targetZ,
			def.splashRadius,
			ctx.baseDamage,
			def,
			ctx.tileIndex,
			ctx.result,
			ctx.rng
		)
		table.insert(ctx.result.shots, {
			tileIndex = ctx.tileIndex,
			enemyId = ctx.primaryTarget.id,
			damage = totalDmg,
			unitId = ctx.unitId,
			damageType = def.damageType,
			shape = "Splash",
			isSkill = false,
			isCrit = anyCrit,
			targetX = ctx.targetX,
			targetZ = ctx.targetZ,
			radius = def.splashRadius,
			goldProc = 0,
		})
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
			local hitEnemy = ctx.state.enemies[hitIdx]
			if hitEnemy ~= nil and hitEnemy.hp > 0 then
				local applied, isCrit = DamageResolver.applyUnitHit(
					ctx.state,
					hitEnemy,
					ctx.baseDamage * mult,
					def,
					ctx.tileIndex,
					false,
					ctx.result,
					ctx.rng,
					ctx.enemyX,
					ctx.enemyZ,
					ctx.enemyPosCount,
					hitIdx
				)
				table.insert(ctx.result.shots, {
					tileIndex = ctx.tileIndex,
					enemyId = hitEnemy.id,
					damage = applied,
					unitId = ctx.unitId,
					damageType = def.damageType,
					shape = shape,
					isSkill = false,
					isCrit = isCrit,
					targetX = ctx.enemyX[hitIdx],
					targetZ = ctx.enemyZ[hitIdx],
					radius = 0,
					goldProc = 0,
				})
				mult *= falloff
			end
		end
	else
		local applied, isCrit = DamageResolver.applyUnitHit(
			ctx.state,
			ctx.primaryTarget,
			ctx.baseDamage,
			def,
			ctx.tileIndex,
			false,
			ctx.result,
			ctx.rng,
			ctx.enemyX,
			ctx.enemyZ,
			ctx.enemyPosCount,
			ctx.primaryIdx
		)
		table.insert(ctx.result.shots, {
			tileIndex = ctx.tileIndex,
			enemyId = ctx.primaryTarget.id,
			damage = applied,
			unitId = ctx.unitId,
			damageType = def.damageType,
			shape = "Single",
			isSkill = false,
			isCrit = isCrit,
			targetX = ctx.targetX,
			targetZ = ctx.targetZ,
			radius = 0,
			goldProc = 0,
		})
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
	local zeroSrc = srcTileIdx - 1
	local col1 = (zeroSrc % GameConfig.GRID_COLS) + 1
	local row1 = math.floor(zeroSrc / GameConfig.GRID_COLS) + 1

	for otherIdx = 1, GameConfig.GRID_SIZE do
		if otherIdx ~= srcTileIdx then
			local zeroDst = otherIdx - 1
			local col2 = (zeroDst % GameConfig.GRID_COLS) + 1
			local row2 = math.floor(zeroDst / GameConfig.GRID_COLS) + 1
			if math.max(math.abs(col1 - col2), math.abs(row1 - row2)) <= radiusTiles then
				local prev = state.tileSurges[otherIdx]
				if prev ~= nil and prev.remaining > 0 then
					prev.remaining = math.max(prev.remaining, duration)
					prev.attackSpeedBonus = math.max(prev.attackSpeedBonus, attackSpeedBonus)
					if energyRechargeBonus ~= nil then
						local prevEr = prev.energyRechargeBonus or 0
						prev.energyRechargeBonus = math.max(prevEr, energyRechargeBonus)
					end
				else
					state.tileSurges[otherIdx] = {
						remaining = duration,
						attackSpeedBonus = attackSpeedBonus,
						energyRechargeBonus = energyRechargeBonus,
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

local C6_TUNING = table.freeze({
	chillSlow = 0.22,
	chillDuration = 3.0,
	skillDamageMult = 1.5,
	skillRadius = 6.5,
	frostSlow = 0.40,
	frostSlowDuration = 2.5,
	frostZoneDuration = 3.5,
	frostChillStacks = 1,
})

local KITS: { [UnitId]: UnitKit } = table.freeze({
	C1_Trooper = table.freeze({
		tuning = C1_TUNING,
		skillZoneDuration = nil,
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
				local applied, isCrit = DamageResolver.applyUnitHit(
					ctx.state,
					roundTarget,
					ctx.baseDamage * C1_TUNING.burstDamageMult,
					ctx.def,
					ctx.tileIndex,
					false,
					ctx.result,
					ctx.rng,
					ctx.enemyX,
					ctx.enemyZ,
					ctx.enemyPosCount,
					currentIdx
				)
				table.insert(ctx.result.shots, {
					tileIndex = ctx.tileIndex,
					enemyId = roundTarget.id,
					damage = applied,
					unitId = ctx.unitId,
					damageType = ctx.def.damageType,
					shape = "Single",
					isSkill = true,
					isCrit = isCrit,
					targetX = ctx.enemyX[currentIdx],
					targetZ = ctx.enemyZ[currentIdx],
					radius = 0,
					goldProc = 0,
				})
			end
		end,
	}),
	C2_Marksman = table.freeze({
		tuning = C2_TUNING,
		skillZoneDuration = nil,
		basicAttack = function(ctx: UnitActionContext): ()
			ctx.unitInst.shotCount += 1
			local isHeavyBurst = (ctx.unitInst.shotCount % C2_TUNING.burstCadence == 0)
			local mult = if isHeavyBurst then C2_TUNING.burstDamageMult else 1.0
			local woundedDuration = if isHeavyBurst
				then C2_TUNING.woundedBurstDuration
				else C2_TUNING.woundedBaseDuration

			local applied, isCrit = DamageResolver.applyUnitHit(
				ctx.state,
				ctx.primaryTarget,
				ctx.baseDamage * mult,
				ctx.def,
				ctx.tileIndex,
				false,
				ctx.result,
				ctx.rng,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.primaryIdx
			)
			if ctx.primaryTarget.hp > 0 then
				DebuffEngine.applyWounded(ctx.primaryTarget, woundedDuration)
			end
			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = applied,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Single",
				isSkill = false,
				isCrit = isCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = 0,
				goldProc = 0,
			})
		end,
		techSkill = nil,
	}),
	C3_Collector = table.freeze({
		tuning = C3_TUNING,
		skillZoneDuration = nil,
		basicAttack = function(ctx: UnitActionContext): ()
			local applied, isCrit = DamageResolver.applyUnitHit(
				ctx.state,
				ctx.primaryTarget,
				ctx.baseDamage,
				ctx.def,
				ctx.tileIndex,
				false,
				ctx.result,
				ctx.rng,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.primaryIdx
			)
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
			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = applied,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Single",
				isSkill = false,
				isCrit = isCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = 0,
				goldProc = goldProc,
			})
		end,
		techSkill = nil,
	}),
	C4_Scatter = table.freeze({
		tuning = C4_TUNING,
		skillZoneDuration = nil,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local totalDmg, anyCrit = DamageResolver.applyUnitSplash(
				ctx.state,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.targetX,
				ctx.targetZ,
				C4_TUNING.skillRadius,
				ctx.baseDamage * C4_TUNING.skillDamageMult,
				ctx.def,
				ctx.tileIndex,
				ctx.result,
				ctx.rng
			)
			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = totalDmg,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Splash",
				isSkill = true,
				isCrit = anyCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = C4_TUNING.skillRadius,
				goldProc = 0,
			})
		end,
	}),
	C5_Relay = table.freeze({
		tuning = C5_TUNING,
		skillZoneDuration = nil,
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

			local totalDmg, anyCrit = DamageResolver.applyUnitSplash(
				ctx.state,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.targetX,
				ctx.targetZ,
				C5_TUNING.skillRadius,
				ctx.baseDamage * C5_TUNING.skillDamageMult,
				ctx.def,
				ctx.tileIndex,
				ctx.result,
				ctx.rng
			)
			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = totalDmg,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Splash",
				isSkill = true,
				isCrit = anyCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = C5_TUNING.skillRadius,
				goldProc = 0,
			})
		end,
	}),
	C6_Coolant = table.freeze({
		tuning = C6_TUNING,
		skillZoneDuration = C6_TUNING.frostZoneDuration,
		basicAttack = function(ctx: UnitActionContext): ()
			local applied, isCrit = DamageResolver.applyUnitHit(
				ctx.state,
				ctx.primaryTarget,
				ctx.baseDamage,
				ctx.def,
				ctx.tileIndex,
				false,
				ctx.result,
				ctx.rng,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.primaryIdx
			)
			if ctx.primaryTarget.hp > 0 then
				DebuffEngine.applyChill(
					ctx.primaryTarget,
					C6_TUNING.chillSlow,
					C6_TUNING.chillDuration * (1 + ctx.aura.controlProcBonus),
					0
				)
			end
			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = applied,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Single",
				isSkill = false,
				isCrit = isCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = 0,
				goldProc = 0,
			})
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
				local hitEnemy = enemies[eIdx]
				if hitEnemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = DamageResolver.applyUnitHit(
							ctx.state,
							hitEnemy,
							ctx.baseDamage * C6_TUNING.skillDamageMult,
							ctx.def,
							ctx.tileIndex,
							false,
							ctx.result,
							ctx.rng,
							ctx.enemyX,
							ctx.enemyZ,
							ctx.enemyPosCount,
							eIdx
						)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if hitEnemy.hp > 0 then
							DebuffEngine.applyChill(
								hitEnemy,
								C6_TUNING.frostSlow,
								effectiveSlowDuration,
								C6_TUNING.frostChillStacks
							)
						end
					end
				end
			end

			table.insert(ctx.state.trackZones, {
				id = ctx.state.nextZoneId,
				kind = "FrostPocket",
				x = ctx.targetX,
				z = ctx.targetZ,
				radius = radius,
				remaining = C6_TUNING.frostZoneDuration,
				slowPercent = C6_TUNING.frostSlow,
				slowDuration = effectiveSlowDuration,
			})
			ctx.state.nextZoneId += 1

			table.insert(ctx.result.shots, {
				tileIndex = ctx.tileIndex,
				enemyId = ctx.primaryTarget.id,
				damage = totalDmg,
				unitId = ctx.unitId,
				damageType = ctx.def.damageType,
				shape = "Splash",
				isSkill = true,
				isCrit = anyCrit,
				targetX = ctx.targetX,
				targetZ = ctx.targetZ,
				radius = radius,
				goldProc = 0,
			})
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

function UnitBehaviorRegistry.getSkillZoneDuration(unitId: UnitId): number?
	local kit = KITS[unitId]
	if kit ~= nil then
		return kit.skillZoneDuration
	end
	return nil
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
		return
	end
	executeDefaultShapeAttack(ctx)
end

return table.freeze(UnitBehaviorRegistry)
