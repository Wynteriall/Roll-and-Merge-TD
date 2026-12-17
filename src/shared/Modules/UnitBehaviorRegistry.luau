--!strict
-- Data-driven per-Unit combat kit registry (basic attacks, Tech Skills, cadence/proc tuning)
-- co-located with UnitCatalog so all 24 Launch Defenders scale without editing CombatLogic.

local CombatTelemetry = require("./CombatTelemetry")
local GameConfig = require("./GameConfig")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")
local DamageResolver = require("./CombatInternal/DamageResolver")
local DebuffEngine = require("./CombatInternal/DebuffEngine")
local TargetingShapes = require("./CombatInternal/TargetingShapes")

type AttackShape = MatchTypes.AttackShape
type AuraScope = MatchTypes.AuraScope
type CombatStepResult = MatchTypes.CombatStepResult
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TelemetrySourceId = MatchTypes.TelemetrySourceId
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
	isEnergyBattery: boolean?,
	basicAttack: ((ctx: UnitActionContext) -> ())?,
	techSkill: ((ctx: UnitActionContext) -> ())?,
}

local UnitBehaviorRegistry = {}
local KITS: { [UnitId]: UnitKit }

local scratchTargets: { number } = {}
local scratchUniqueTargets: { number } = {}
local scratchFeedbackIndices: { number } = {}
local scratchShapeOverrides: TargetingShapes.ShapeOverrides = {}
local scratchUnitHitReq: DamageResolver.UnitHitRequest? = nil
local scratchUnitSplashReq: DamageResolver.UnitSplashRequest? = nil
local scratchShatterReq: DamageResolver.FreezeShatterRequest? = nil

local function prepareShapeOverrides(
	shape: AttackShape,
	lineLength: number?,
	lineWidth: number?,
	chainTargets: number?,
	chainRadius: number?,
	multiTargetCount: number?
): TargetingShapes.ShapeOverrides
	scratchShapeOverrides.shape = shape
	scratchShapeOverrides.lineLength = lineLength
	scratchShapeOverrides.lineWidth = lineWidth
	scratchShapeOverrides.chainTargets = chainTargets
	scratchShapeOverrides.chainRadius = chainRadius
	scratchShapeOverrides.multiTargetCount = multiTargetCount
	return scratchShapeOverrides
end

local function populateShatterReq(
	ctx: UnitActionContext,
	enemy: EnemyState,
	enemyIdx: number,
	damageMultiplier: number
): DamageResolver.FreezeShatterRequest
	local req = scratchShatterReq
	if req == nil then
		req = {
			state = ctx.state,
			enemy = enemy,
			damageMultiplier = damageMultiplier,
			result = ctx.result,
			rng = ctx.rng,
			sourceId = ctx.unitId,
			enemyX = ctx.enemyX,
			enemyZ = ctx.enemyZ,
			enemyPosCount = ctx.enemyPosCount,
			enemyIdx = enemyIdx,
		}
		scratchShatterReq = req
	else
		req.state = ctx.state
		req.enemy = enemy
		req.damageMultiplier = damageMultiplier
		req.result = ctx.result
		req.rng = ctx.rng
		req.sourceId = ctx.unitId
		req.enemyX = ctx.enemyX
		req.enemyZ = ctx.enemyZ
		req.enemyPosCount = ctx.enemyPosCount
		req.enemyIdx = enemyIdx
	end
	return req :: DamageResolver.FreezeShatterRequest
end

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

local function isHighValueEnemy(enemy: EnemyState): boolean
	return enemy.isBoss or enemy.isElite == true
end

local function getEffectiveCritStats(ctx: UnitActionContext): (number, number)
	local critChance = ctx.def.critChance + ctx.aura.critChanceBonus
	local critMult = ctx.def.critMult + ctx.aura.critDamageBonus
	local surge = ctx.state.tileSurges[ctx.tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		if surge.critChanceBonus ~= nil then
			critChance += surge.critChanceBonus
		end
		if surge.critDamageBonus ~= nil then
			critMult += surge.critDamageBonus
		end
	end
	critChance = math.min(GameConfig.MAX_CRIT_CHANCE, math.max(0, critChance))
	return critChance, critMult
end

local function hitEnemy(
	ctx: UnitActionContext,
	enemy: EnemyState,
	enemyIdx: number,
	rawDamage: number,
	breaksFreeze: boolean?,
	critChanceBonus: number?,
	critMultBonus: number?,
	guaranteedCrit: boolean?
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
			sourceId = ctx.unitId,
			breaksFreeze = breaksFreeze == true,
			critChanceBonus = critChanceBonus,
			critMultBonus = critMultBonus,
			guaranteedCrit = guaranteedCrit == true,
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
		req.sourceId = ctx.unitId
		req.breaksFreeze = breaksFreeze == true
		req.critChanceBonus = critChanceBonus
		req.critMultBonus = critMultBonus
		req.guaranteedCrit = guaranteedCrit == true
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
	rawDamage: number,
	breaksFreeze: boolean?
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
			sourceId = ctx.unitId,
			breaksFreeze = breaksFreeze == true,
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
		req.sourceId = ctx.unitId
		req.breaksFreeze = breaksFreeze == true
		req.result = ctx.result
		req.rng = ctx.rng
	end
	return DamageResolver.applyUnitSplash(req)
end

local function executeShapeHits(
	ctx: UnitActionContext,
	shape: AttackShape,
	isSkill: boolean,
	damageMult: number,
	falloffOverride: number?,
	shapeOverrides: TargetingShapes.ShapeOverrides?
): ()
	local targetIndices = TargetingShapes.selectTargetsForShape(
		ctx.state.enemies,
		ctx.enemyX,
		ctx.enemyZ,
		ctx.tileX,
		ctx.tileZ,
		ctx.primaryIdx,
		ctx.def,
		ctx.effectiveRange,
		scratchTargets,
		shapeOverrides
	)
	local falloff = if falloffOverride ~= nil
		then falloffOverride
		elseif shape == "Chain" then (if ctx.def.chainFalloff ~= nil
			then ctx.def.chainFalloff
			else GameConfig.DEFAULT_CHAIN_FALLOFF)
		else 1.0
	local mult = damageMult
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
				isSkill,
				isCrit,
				ctx.enemyX[hitIdx],
				ctx.enemyZ[hitIdx],
				0,
				0
			)
			mult *= falloff
		end
	end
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
		executeShapeHits(ctx, shape, false, 1.0, nil, nil)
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

local function applyAuraScopeSurge(
	ctx: UnitActionContext,
	duration: number,
	attackSpeedBonus: number,
	attackBonus: number?,
	energyRechargeBonus: number?,
	purgeSilence: boolean,
	silenceShieldDuration: number?
): ()
	local state = ctx.state
	local srcIdx = ctx.tileIndex
	local cfg = ctx.def.auraConfig
	local scope: AuraScope = if cfg ~= nil
		then TargetingShapes.resolveAuraScope(cfg, ctx.unitInst.level)
		else "Adjacent"
	local radiusTiles = if cfg ~= nil then cfg.radiusTiles else 1
	local boostedAllyTiles = 0

	for otherIdx = 1, GameConfig.GRID_SIZE do
		if
			otherIdx ~= srcIdx
			and TargetingShapes.isTileInAuraScope(
				srcIdx,
				otherIdx,
				scope,
				radiusTiles,
				ctx.def.range,
				state.boardLayout
			)
		then
			local otherTile = state.tiles[otherIdx]
			if otherTile ~= nil and otherTile.count > 0 then
				boostedAllyTiles += 1
			end
			if purgeSilence and state.tileSilences[otherIdx] ~= nil then
				state.tileSilences[otherIdx] = nil
			end

			local prev = state.tileSurges[otherIdx]
			if prev ~= nil and prev.remaining > 0 then
				prev.remaining = math.max(prev.remaining, duration)
				prev.attackSpeedBonus = math.max(prev.attackSpeedBonus, attackSpeedBonus)
				if attackBonus ~= nil then
					prev.attackBonus = math.max(prev.attackBonus or 0, attackBonus)
				end
				if energyRechargeBonus ~= nil then
					local prevEr = prev.energyRechargeBonus or 0
					local prevErRem = prev.energyRechargeRemaining or 0
					prev.energyRechargeBonus = math.max(prevEr, energyRechargeBonus)
					prev.energyRechargeRemaining = math.max(prevErRem, duration)
				end
				if silenceShieldDuration ~= nil then
					prev.silenceShieldRemaining =
						math.max(prev.silenceShieldRemaining or 0, silenceShieldDuration)
				end
			else
				state.tileSurges[otherIdx] = {
					remaining = duration,
					attackSpeedBonus = attackSpeedBonus,
					attackBonus = attackBonus,
					energyRechargeBonus = energyRechargeBonus,
					energyRechargeRemaining = if energyRechargeBonus ~= nil then duration else nil,
					nextSkillDamageBonus = if prev ~= nil then prev.nextSkillDamageBonus else nil,
					nextSkillDamageRemaining = if prev ~= nil
						then prev.nextSkillDamageRemaining
						else nil,
					silenceShieldRemaining = silenceShieldDuration,
				}
			end
		end
	end

	if boostedAllyTiles > 0 and duration > 0 then
		CombatTelemetry.recordAuraUptime(state.telemetry, ctx.unitId, duration * boostedAllyTiles)
	end
end

local function grantAuraScopeEnergy(
	ctx: UnitActionContext,
	energyAmount: number,
	nextSkillDamageBonus: number?
): ()
	local state = ctx.state
	local srcIdx = ctx.tileIndex
	local cfg = ctx.def.auraConfig
	local scope: AuraScope = if cfg ~= nil
		then TargetingShapes.resolveAuraScope(cfg, ctx.unitInst.level)
		else "Adjacent"
	local radiusTiles = if cfg ~= nil then cfg.radiusTiles else 1
	local totalGranted = 0

	for otherIdx = 1, GameConfig.GRID_SIZE do
		if
			otherIdx ~= srcIdx
			and TargetingShapes.isTileInAuraScope(
				srcIdx,
				otherIdx,
				scope,
				radiusTiles,
				ctx.def.range,
				state.boardLayout
			)
		then
			local tile = state.tiles[otherIdx]
			if tile ~= nil and tile.count > 0 then
				local otherId: UnitId = tile.unitId
				local otherKit = KITS[otherId]
				-- Anti-loop rule: Energy batteries never feed Energy back to other batteries
				if otherKit == nil or otherKit.isEnergyBattery ~= true then
					local otherDef = GameConfig.getUnitDef(otherId)
					if otherDef.energyCost > 0 then
						for uIdx = 1, tile.count do
							local inst = tile.units[uIdx]
							if inst ~= nil then
								local prevEnergy = inst.energy
								inst.energy =
									math.min(otherDef.energyCost, inst.energy + energyAmount)
								totalGranted += math.max(0, inst.energy - prevEnergy)
							end
						end
						if nextSkillDamageBonus ~= nil and nextSkillDamageBonus > 0 then
							local prev = state.tileSurges[otherIdx]
							if prev ~= nil then
								prev.nextSkillDamageBonus =
									math.max(prev.nextSkillDamageBonus or 0, nextSkillDamageBonus)
								prev.nextSkillDamageRemaining =
									math.max(prev.nextSkillDamageRemaining or 0, 6.0)
							else
								state.tileSurges[otherIdx] = {
									remaining = 0,
									attackSpeedBonus = 0,
									nextSkillDamageBonus = nextSkillDamageBonus,
									nextSkillDamageRemaining = 6.0,
								}
							end
						end
					end
				end
			end
		end
	end

	if totalGranted > 0 then
		CombatTelemetry.recordEnergyGrant(state.telemetry, ctx.unitId, totalGranted)
	end
end

local function applyUnitWounded(
	ctx: UnitActionContext,
	enemy: EnemyState,
	duration: number,
	stacks: number?,
	maxStacksOverride: number?
): ()
	DebuffEngine.applyWounded(enemy, duration, stacks, maxStacksOverride)
	if enemy.hp > 0 and duration > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, ctx.unitId, 1, duration)
	end
end

local function applyUnitAcid(
	ctx: UnitActionContext,
	enemy: EnemyState,
	duration: number,
	dps: number?,
	stacks: number?,
	critChance: number?,
	critMult: number?
): ()
	local sourceId: TelemetrySourceId = ctx.unitId
	DebuffEngine.applyAcid(enemy, duration, dps, stacks, critChance, critMult, sourceId)
	if enemy.hp > 0 and duration > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, sourceId, 1, duration)
	end
end

local function applyUnitBurn(
	ctx: UnitActionContext,
	enemy: EnemyState,
	dps: number,
	duration: number,
	critChance: number?,
	critMult: number?,
	popDamage: number?,
	popRadius: number?,
	napalmLevel: number?,
	napalmDamage: number?,
	popRefresh: number?
): ()
	local sourceId: TelemetrySourceId = ctx.unitId
	DebuffEngine.applyBurn(
		enemy,
		dps,
		duration,
		critChance,
		critMult,
		popDamage,
		popRadius,
		napalmLevel,
		napalmDamage,
		popRefresh,
		sourceId
	)
	if enemy.hp > 0 and duration > 0 and dps > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, sourceId, 1, duration)
	end
end

local function applyUnitChill(
	ctx: UnitActionContext,
	enemy: EnemyState,
	slowPercent: number,
	duration: number,
	chillStacks: number?,
	shatterDamage: number?,
	shatterCritChance: number?,
	shatterCritMult: number?,
	shatterRadius: number?,
	shatterChillSlow: number?,
	shatterBossPctHp: number?,
	isExternalChill: boolean?
): boolean
	local sourceId: TelemetrySourceId = ctx.unitId
	local froze = DebuffEngine.applyChill(
		enemy,
		slowPercent,
		duration,
		chillStacks,
		shatterDamage,
		shatterCritChance,
		shatterCritMult,
		shatterRadius,
		shatterChillSlow,
		shatterBossPctHp,
		isExternalChill,
		sourceId
	)
	if enemy.hp > 0 and duration > 0 then
		CombatTelemetry.recordDebuff(
			ctx.state.telemetry,
			sourceId,
			1,
			duration + (if froze then GameConfig.FREEZE_DURATION else 0)
		)
	end
	return froze
end

local function applyUnitFreeze(
	ctx: UnitActionContext,
	enemy: EnemyState,
	duration: number,
	shatterDamage: number?,
	shatterCritChance: number?,
	shatterCritMult: number?,
	shatterRadius: number?,
	shatterChillSlow: number?,
	shatterBossPctHp: number?
): number
	local sourceId: TelemetrySourceId = ctx.unitId
	local effective = DebuffEngine.applyFreeze(
		enemy,
		duration,
		shatterDamage,
		shatterCritChance,
		shatterCritMult,
		shatterRadius,
		shatterChillSlow,
		shatterBossPctHp,
		sourceId
	)
	if effective > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, sourceId, 1, effective)
	end
	return effective
end

local function applyUnitStun(ctx: UnitActionContext, enemy: EnemyState, duration: number): number
	local effective = DebuffEngine.applyStun(enemy, duration)
	if effective > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, ctx.unitId, 1, effective)
	end
	return effective
end

local function applyUnitRoot(ctx: UnitActionContext, enemy: EnemyState, duration: number): number
	local effective = DebuffEngine.applyRoot(enemy, duration)
	if effective > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, ctx.unitId, 1, effective)
	end
	return effective
end

local function applyUnitContractMark(
	ctx: UnitActionContext,
	enemy: EnemyState,
	duration: number,
	damageAmp: number,
	sourceLevel: number,
	sourceTileIdx: number
): boolean
	local marked =
		DebuffEngine.applyContractMark(enemy, duration, damageAmp, sourceLevel, sourceTileIdx)
	if enemy.hp > 0 and duration > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, ctx.unitId, 1, duration)
	end
	return marked
end

local function applyUnitShieldRegenBlock(
	ctx: UnitActionContext,
	enemy: EnemyState,
	duration: number
): ()
	DebuffEngine.applyShieldRegenBlock(enemy, duration)
	if enemy.hp > 0 and duration > 0 then
		CombatTelemetry.recordDebuff(ctx.state.telemetry, ctx.unitId, 1, duration)
	end
end

local function spawnUnitFrostPocket(
	ctx: UnitActionContext,
	x: number,
	z: number,
	radius: number,
	duration: number,
	slowPercent: number,
	slowDuration: number
): ()
	DebuffEngine.spawnTrackZone(ctx.state, {
		id = ctx.state.nextZoneId,
		kind = "FrostPocket",
		sourceId = ctx.unitId,
		x = x,
		z = z,
		radius = radius,
		remaining = duration,
		slowPercent = slowPercent,
		slowDuration = slowDuration,
	})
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

local R1_TUNING = table.freeze({
	maxStacks = 5,
	asPerStack = 0.10,
	lv6HotBarrelsBonus = 12,
	lv12ExtraLineLength = 5.0,
})

local R2_TUNING = table.freeze({
	acidDuration = 4.5,
	acidDps = 5.0,
	lv6BurstRadius = 5.0,
	lv12Cadence = 4,
	lv12PerDebuffMult = 0.25,
})

local R3_TUNING = table.freeze({
	skillDamageMult = 1.75,
	recastBossDamageMult = 2.25,
	markDuration = 6.0,
	lv6DamageAmp = 0.15,
})

local R4_TUNING = table.freeze({
	surgeEnergyAmount = 22,
	lv12NextSkillBonus = 0.25,
})

local R5_TUNING = table.freeze({
	lv6BasicTargets = 3,
	skillBeamCount = 4,
	skillBeamMult = 1.45,
	repeatBeamScale = 0.45,
	lv12MicroSplashMult = 0.55,
	lv12MicroSplashRadius = 4.5,
})

local R6_TUNING = table.freeze({
	stunChance = 0.24,
	passiveStunDuration = 0.55,
	skillDamageMult = 1.6,
	skillTargets = 4,
	skillChainRadius = 8.0,
	lv6SkillTargets = 6,
	lv6ChainRadius = 10.5,
	skillStunDuration = 0.85,
	skillFalloff = 0.90,
})

local E1_TUNING = table.freeze({
	basicWoundedStacks = 2,
	woundedDuration = 5.5,
	skillWoundedDuration = 8.0,
	lv12WoundedDuration = 10.0,
	lv12MaxWounded = 5,
	lv12ExtraLineLength = 8.0,
	skillDamageMult = 2.3,
	skillRadius = 4.5,
	lv6SecondImpactMult = 1.25,
})

local E2_TUNING = table.freeze({
	shredCritChanceBonus = 0.15,
	shredCritMultBonus = 0.35,
	executeThreshold = 0.40,
	executeMult = 1.35,
	lv6GuaranteedCritCadence = 3,
	lv12KillAsBoost = 0.40,
	lv12KillAsDuration = 4.0,
})

local E3_TUNING = table.freeze({
	surgeAsBonus = 0.25,
	surgeAttackBonus = 0.25,
	surgeDuration = 4.5,
	lv12SurgeDuration = 5.5,
	lv12SilenceShieldDuration = 3.0,
})

local E4_TUNING = table.freeze({
	shieldBreakEnergy = 18,
	skillDamageMult = 2.5,
	skillRadius = 5.0,
	lv6FalloutDuration = 2.0,
	lv6FalloutDpsMult = 0.45,
	lv12AftershockDelay = 1.0,
	lv12AftershockMult = 1.45,
})

local E5_THERMITE_DEF = UnitCatalog.get("E5_Thermite")
local E5_TUNING = table.freeze({
	burnDpsRatio = 0.40,
	popDamageMult = 0.75,
	lv6PopRadius = 8.5,
	skillDamageMult = 1.35,
	skillRadius = 7.2,
	skillZoneDuration = E5_THERMITE_DEF.skillZoneDuration or 4.0,
	skillZoneDpsRatio = 0.45,
	skillBurnDpsRatio = 0.55,
	lv12EscalateRate = 0.35,
})

local E6_TUNING = table.freeze({
	passiveRootChance = 0.30,
	passiveRootDuration = 1.1,
	skillDamageMult = 1.85,
	skillRadius = 6.5,
	lv6SkillRadius = 8.0,
	skillStunDur = 0.70,
	lv6StunDur = 1.0,
	skillRootDur = 1.6,
	lv6RootDur = 2.2,
	skillPushback = 6.0,
	lv12Pushback = 9.0,
	lv12PulseMult = 0.75,
	lv12StaggerStun = 0.45,
})

local L1_TUNING = table.freeze({
	cleaveCadence = 5,
	lv6CleaveCadence = 4,
	cleaveRadius = 6.5,
	lv6CleaveRadius = 8.5,
	cleaveDamageMult = 1.65,
	woundedCritMultBonus = 0.50,
	asPerStack = 0.08,
	overdriveAsPerStack = 0.08,
	overdriveMaxStacks = 5,
})

local L2_TUNING = table.freeze({
	controlledBonusMult = 1.25,
	woundedDuration = 5.0,
	rockets = 6,
	lv6Rockets = 8,
	skillRadius = 5.8,
	lv6Radius = 8.0,
	rocketBaseMult = 0.45,
	bossPctMaxHp = 0.015,
	mobPctMaxHp = 0.03,
	pctHpCapPerRocket = 600,
})

local L3_TUNING = table.freeze({
	overchargeRadius = 6.0,
	overchargeMult = 1.25,
	overchargeEnergy = 20,
	bolts = 6,
	lv6Bolts = 8,
	boltBaseMult = 0.85,
	lv6UnshieldedPctHp = 0.015,
	lv6PctCapPerBolt = 450,
	lv12HyperAsBoost = 0.40,
	lv12HyperErBoost = 0.35,
	lv12HyperDuration = 4.0,
})

local L4_TUNING = table.freeze({
	lv6ChainTargets = 6,
	skillDamageMult = 2.1,
	skillRadius = 8.0,
	skillEnergyAmount = 24,
	lv6FeedbackRadius = 5.5,
	lv6FeedbackMult = 0.90,
})

local L5_CAUSTIC_DEF = UnitCatalog.get("L5_Caustic")
local L5_TUNING = table.freeze({
	acidDpsRatio = 0.14,
	burnDpsRatio = 0.25,
	puddleRadius = 5.5,
	puddleDuration = 2.0,
	puddleDpsRatio = 0.18,
	skillDamageMult = 1.4,
	skillRadius = 7.5,
	skillZoneDuration = L5_CAUSTIC_DEF.skillZoneDuration or 4.5,
	skillZoneDpsRatio = 0.42,
	skillAcidDpsRatio = 0.22,
	skillBurnDpsRatio = 0.45,
	lv6FlareInterval = 1.0,
	lv6FlareMult = 0.65,
	lv6FlareRadius = 5.5,
	lv12NapalmMult = 1.75,
})

local L6_TUNING = table.freeze({
	chillSlow = 0.35,
	chillDuration = 3.5,
	shatterMult = 1.45,
	shatterRadius = 6.0,
	lv6ShatterChillSlow = 0.35,
	lv12BossPctHp = 0.06,
	skillDamageMult = 1.9,
	skillRadius = 7.8,
})

local function triggerL3Overcharge(ctx: UnitActionContext, targetX: number, targetZ: number): ()
	local radius = L3_TUNING.overchargeRadius
	local radiusSq = radius * radius
	local enemies = ctx.state.enemies
	local enemyCount = math.min(#enemies, ctx.enemyPosCount)
	local dmg = ctx.baseDamage * L3_TUNING.overchargeMult
	local totalDmg = 0
	local anyCrit = false
	for eIdx = 1, enemyCount do
		local enemy = enemies[eIdx]
		if enemy.hp > 0 then
			local dx = ctx.enemyX[eIdx] - targetX
			local dz = ctx.enemyZ[eIdx] - targetZ
			if (dx * dx + dz * dz) <= radiusSq then
				local applied, isCrit = hitEnemy(ctx, enemy, eIdx, dmg)
				totalDmg += applied
				if isCrit then
					anyCrit = true
				end
			end
		end
	end
	ctx.unitInst.energy =
		math.min(ctx.def.energyCost, ctx.unitInst.energy + L3_TUNING.overchargeEnergy)
	if ctx.unitInst.level >= 12 then
		ctx.unitInst.attackCooldown = 0
		ctx.unitInst.selfAsBoost = L3_TUNING.lv12HyperAsBoost
		ctx.unitInst.selfErBoost = L3_TUNING.lv12HyperErBoost
		ctx.unitInst.selfBoostTimer = L3_TUNING.lv12HyperDuration
	end
	recordShot(
		ctx,
		ctx.primaryTarget.id,
		totalDmg,
		"Splash",
		false,
		anyCrit,
		targetX,
		targetZ,
		radius,
		0
	)
end

local function getL6ShatterParams(
	ctx: UnitActionContext
): (number, number, number, number, number, number)
	local critChance, critMult = getEffectiveCritStats(ctx)
	local shatterDmg = ctx.baseDamage * L6_TUNING.shatterMult
	local shatterRadius = L6_TUNING.shatterRadius
	local shatterChillSlow = if ctx.unitInst.level >= 6 then L6_TUNING.lv6ShatterChillSlow else 0
	local shatterBossPctHp = if ctx.unitInst.level >= 12 then L6_TUNING.lv12BossPctHp else 0
	return shatterDmg, critChance, critMult, shatterRadius, shatterChillSlow, shatterBossPctHp
end

KITS = table.freeze({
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
				applyUnitWounded(ctx, ctx.primaryTarget, woundedDuration)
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
				CombatTelemetry.recordEconomy(ctx.state.telemetry, ctx.unitId, goldProc, 0)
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
			applyAuraScopeSurge(
				ctx,
				C5_TUNING.surgeDuration,
				C5_TUNING.surgeAttackSpeedBonus,
				nil,
				energyRechargeBonus,
				false,
				nil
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
				applyUnitChill(
					ctx,
					ctx.primaryTarget,
					C6_TUNING.chillSlow,
					C6_TUNING.chillDuration * (1 + ctx.aura.controlProcBonus),
					0,
					nil,
					nil,
					nil,
					nil,
					nil,
					nil,
					true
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
							applyUnitChill(
								ctx,
								targetEnemy,
								C6_TUNING.frostSlow,
								effectiveSlowDuration,
								C6_TUNING.frostChillStacks
							)
						end
					end
				end
			end

			spawnUnitFrostPocket(
				ctx,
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
	R1_Gunner = table.freeze({
		tuning = R1_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			ctx.unitInst.spoolIdleTimer = 0
			local stacks = math.min(R1_TUNING.maxStacks, (ctx.unitInst.spoolStacks or 0) + 1)
			ctx.unitInst.spoolStacks = stacks
			local isMaxSpool = stacks >= R1_TUNING.maxStacks
			local bonusDmg = if isMaxSpool and ctx.unitInst.level >= 6
				then R1_TUNING.lv6HotBarrelsBonus
				else 0
			local dmg = ctx.baseDamage + bonusDmg

			if isMaxSpool and ctx.unitInst.level >= 12 then
				local dx = ctx.targetX - ctx.tileX
				local dz = ctx.targetZ - ctx.tileZ
				local targetDist = math.sqrt(dx * dx + dz * dz)
				local targetIndices = TargetingShapes.selectTargetsForShape(
					ctx.state.enemies,
					ctx.enemyX,
					ctx.enemyZ,
					ctx.tileX,
					ctx.tileZ,
					ctx.primaryIdx,
					ctx.def,
					ctx.effectiveRange,
					scratchTargets,
					prepareShapeOverrides(
						"Line",
						targetDist + R1_TUNING.lv12ExtraLineLength,
						ctx.def.lineWidth,
						nil,
						nil,
						nil
					)
				)
				for tPos = 1, #targetIndices do
					local hitIdx = targetIndices[tPos]
					local hitTarget = ctx.state.enemies[hitIdx]
					if hitTarget ~= nil and hitTarget.hp > 0 then
						local applied, isCrit = hitEnemy(ctx, hitTarget, hitIdx, dmg)
						recordShot(
							ctx,
							hitTarget.id,
							applied,
							"Line",
							false,
							isCrit,
							ctx.enemyX[hitIdx],
							ctx.enemyZ[hitIdx],
							0,
							0
						)
					end
				end
				return
			end

			local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, dmg)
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
	R2_Viper = table.freeze({
		tuning = R2_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			ctx.unitInst.shotCount += 1
			local critChance, critMult = getEffectiveCritStats(ctx)
			local dmg = ctx.baseDamage
			if
				ctx.unitInst.level >= 12 and (ctx.unitInst.shotCount % R2_TUNING.lv12Cadence == 0)
			then
				local distinctDebuffs = DebuffEngine.countDistinctDebuffs(ctx.primaryTarget.debuffs)
				dmg *= (1 + distinctDebuffs * R2_TUNING.lv12PerDebuffMult)
			end

			local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, dmg)
			if ctx.primaryTarget.hp > 0 then
				local wasAtMaxAcid = ctx.primaryTarget.debuffs.acidStacks
					>= GameConfig.ACID_MAX_STACKS
				applyUnitAcid(
					ctx,
					ctx.primaryTarget,
					R2_TUNING.acidDuration,
					R2_TUNING.acidDps,
					1,
					critChance,
					critMult
				)
				if
					ctx.unitInst.level >= 6
					and (
						wasAtMaxAcid
						or ctx.primaryTarget.debuffs.acidStacks >= GameConfig.ACID_MAX_STACKS
					)
				then
					local radiusSq = R2_TUNING.lv6BurstRadius * R2_TUNING.lv6BurstRadius
					local enemies = ctx.state.enemies
					local enemyCount = math.min(#enemies, ctx.enemyPosCount)
					for eIdx = 1, enemyCount do
						if eIdx ~= ctx.primaryIdx then
							local other = enemies[eIdx]
							if other.hp > 0 then
								local dx = ctx.enemyX[eIdx] - ctx.targetX
								local dz = ctx.enemyZ[eIdx] - ctx.targetZ
								if (dx * dx + dz * dz) <= radiusSq then
									applyUnitAcid(
										ctx,
										other,
										3.0,
										R2_TUNING.acidDps * 0.5,
										1,
										critChance,
										critMult
									)
								end
							end
						end
					end
				end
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
	R3_Fixer = table.freeze({
		tuning = R3_TUNING,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local targetIdx = ctx.primaryIdx
			local target = ctx.primaryTarget
			if target.debuffs.contractTimer > 0 and not target.isBoss then
				local bestUnmarkedIdx: number? = nil
				local bestScore = -1
				local enemies = ctx.state.enemies
				local enemyCount = math.min(#enemies, ctx.enemyPosCount)
				for eIdx = 1, enemyCount do
					local candidate = enemies[eIdx]
					if candidate.hp > 0 and candidate.debuffs.contractTimer <= 0 then
						local dx = ctx.enemyX[eIdx] - ctx.tileX
						local dz = ctx.enemyZ[eIdx] - ctx.tileZ
						if (dx * dx + dz * dz) <= ctx.rangeSq then
							local score = (if candidate.isBoss then 1e12 else 0)
								+ candidate.hp
								+ candidate.shield
							if score > bestScore then
								bestScore = score
								bestUnmarkedIdx = eIdx
							end
						end
					end
				end
				if bestUnmarkedIdx ~= nil then
					targetIdx = bestUnmarkedIdx
					target = enemies[bestUnmarkedIdx]
				end
			end

			local wasAlreadyMarked = target.debuffs.contractTimer > 0
			local mult = if wasAlreadyMarked and target.isBoss
				then R3_TUNING.recastBossDamageMult
				else R3_TUNING.skillDamageMult
			local damageAmp = if ctx.unitInst.level >= 6 then R3_TUNING.lv6DamageAmp else 0

			applyUnitContractMark(
				ctx,
				target,
				R3_TUNING.markDuration,
				damageAmp,
				ctx.unitInst.level,
				ctx.tileIndex
			)
			local applied, isCrit = hitEnemy(ctx, target, targetIdx, ctx.baseDamage * mult)
			recordShot(
				ctx,
				target.id,
				applied,
				"Single",
				true,
				isCrit,
				ctx.enemyX[targetIdx],
				ctx.enemyZ[targetIdx],
				0,
				0
			)
		end,
	}),
	R4_Capacitor = table.freeze({
		tuning = R4_TUNING,
		isEnergyBattery = true,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local nextSkillBonus = if ctx.unitInst.level >= 12
				then R4_TUNING.lv12NextSkillBonus
				else nil
			grantAuraScopeEnergy(ctx, R4_TUNING.surgeEnergyAmount, nextSkillBonus)

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				0,
				"Single",
				true,
				false,
				ctx.targetX,
				ctx.targetZ,
				0,
				0
			)
		end,
	}),
	R5_DroneOp = table.freeze({
		tuning = R5_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local targetCount = if ctx.unitInst.level >= 6
				then R5_TUNING.lv6BasicTargets
				else (ctx.def.multiTargetCount or 2)
			executeShapeHits(
				ctx,
				"MultiTarget",
				false,
				1.0,
				nil,
				prepareShapeOverrides("MultiTarget", nil, nil, nil, nil, targetCount)
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local beams = R5_TUNING.skillBeamCount

			local targetIndices = TargetingShapes.selectTargetsForShape(
				ctx.state.enemies,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.tileX,
				ctx.tileZ,
				ctx.primaryIdx,
				ctx.def,
				ctx.effectiveRange,
				scratchTargets,
				prepareShapeOverrides("MultiTarget", nil, nil, nil, nil, beams)
			)
			local uniqueCount = #targetIndices
			if uniqueCount == 0 then
				return
			end
			table.clear(scratchUniqueTargets)
			for i = 1, uniqueCount do
				scratchUniqueTargets[i] = targetIndices[i]
			end

			for b = 1, beams do
				local slot = ((b - 1) % uniqueCount) + 1
				local hitIdx = scratchUniqueTargets[slot]
				local target = ctx.state.enemies[hitIdx]
				if target ~= nil and target.hp > 0 then
					local isRepeat = b > uniqueCount
					local beamMult = R5_TUNING.skillBeamMult
						* (if isRepeat then R5_TUNING.repeatBeamScale else 1.0)
					local applied, isCrit = hitEnemy(ctx, target, hitIdx, ctx.baseDamage * beamMult)
					recordShot(
						ctx,
						target.id,
						applied,
						"MultiTarget",
						true,
						isCrit,
						ctx.enemyX[hitIdx],
						ctx.enemyZ[hitIdx],
						0,
						0
					)
				end
			end

			if ctx.unitInst.level >= 12 then
				local microDmg = ctx.baseDamage * R5_TUNING.lv12MicroSplashMult
				local radSq = R5_TUNING.lv12MicroSplashRadius * R5_TUNING.lv12MicroSplashRadius
				local enemies = ctx.state.enemies
				local enemyCount = math.min(#enemies, ctx.enemyPosCount)
				for i = 1, uniqueCount do
					local anchorIdx = scratchUniqueTargets[i]
					local ax = ctx.enemyX[anchorIdx]
					local az = ctx.enemyZ[anchorIdx]
					for eIdx = 1, enemyCount do
						local other = enemies[eIdx]
						if other.hp > 0 then
							local dx = ctx.enemyX[eIdx] - ax
							local dz = ctx.enemyZ[eIdx] - az
							if (dx * dx + dz * dz) <= radSq then
								hitEnemy(ctx, other, eIdx, microDmg)
							end
						end
					end
				end
			end
		end,
	}),
	R6_Arc = table.freeze({
		tuning = R6_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local targetIndices = TargetingShapes.selectTargetsForShape(
				ctx.state.enemies,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.tileX,
				ctx.tileZ,
				ctx.primaryIdx,
				ctx.def,
				ctx.effectiveRange,
				scratchTargets,
				nil
			)
			local falloff = ctx.def.chainFalloff or GameConfig.DEFAULT_CHAIN_FALLOFF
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
						"Chain",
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

			local stunChance = math.min(1, R6_TUNING.stunChance + ctx.aura.controlProcBonus)
			if MatchUtil.sampleRandom01(ctx.rng) < stunChance then
				local stunDur = R6_TUNING.passiveStunDuration * (1 + ctx.aura.controlProcBonus)
				if ctx.primaryTarget.hp > 0 then
					applyUnitStun(ctx, ctx.primaryTarget, stunDur)
				end
				if ctx.unitInst.level >= 12 and #targetIndices >= 2 then
					local secondTarget = ctx.state.enemies[targetIndices[2]]
					if secondTarget ~= nil and secondTarget.hp > 0 then
						applyUnitStun(ctx, secondTarget, stunDur)
					end
				end
			end
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local isLv6 = ctx.unitInst.level >= 6
			local targetIndices = TargetingShapes.selectTargetsForShape(
				ctx.state.enemies,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.tileX,
				ctx.tileZ,
				ctx.primaryIdx,
				ctx.def,
				ctx.effectiveRange,
				scratchTargets,
				prepareShapeOverrides(
					"Chain",
					nil,
					nil,
					if isLv6 then R6_TUNING.lv6SkillTargets else R6_TUNING.skillTargets,
					if isLv6 then R6_TUNING.lv6ChainRadius else R6_TUNING.skillChainRadius,
					nil
				)
			)
			local stunDur = R6_TUNING.skillStunDuration * (1 + ctx.aura.controlProcBonus)
			local mult = R6_TUNING.skillDamageMult
			for tPos = 1, #targetIndices do
				local hitIdx = targetIndices[tPos]
				local hitTarget = ctx.state.enemies[hitIdx]
				if hitTarget ~= nil and hitTarget.hp > 0 then
					local applied, isCrit = hitEnemy(ctx, hitTarget, hitIdx, ctx.baseDamage * mult)
					if hitTarget.hp > 0 then
						applyUnitStun(ctx, hitTarget, stunDur)
					end
					recordShot(
						ctx,
						hitTarget.id,
						applied,
						"Chain",
						true,
						isCrit,
						ctx.enemyX[hitIdx],
						ctx.enemyZ[hitIdx],
						0,
						0
					)
					mult *= R6_TUNING.skillFalloff
				end
			end
		end,
	}),
	E1_Siege = table.freeze({
		tuning = E1_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local isLv12 = ctx.unitInst.level >= 12
			local maxWounded = if isLv12
				then E1_TUNING.lv12MaxWounded
				else GameConfig.WOUNDED_MAX_STACKS
			local woundedDur = if isLv12
				then E1_TUNING.lv12WoundedDuration
				else E1_TUNING.woundedDuration

			local targetIndices = TargetingShapes.selectTargetsForShape(
				ctx.state.enemies,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.tileX,
				ctx.tileZ,
				ctx.primaryIdx,
				ctx.def,
				ctx.effectiveRange,
				scratchTargets,
				prepareShapeOverrides(
					"Line",
					ctx.effectiveRange + (if isLv12 then E1_TUNING.lv12ExtraLineLength else 0),
					ctx.def.lineWidth,
					nil,
					nil,
					nil
				)
			)
			for tPos = 1, #targetIndices do
				local hitIdx = targetIndices[tPos]
				local hitTarget = ctx.state.enemies[hitIdx]
				if hitTarget ~= nil and hitTarget.hp > 0 then
					local applied, isCrit = hitEnemy(ctx, hitTarget, hitIdx, ctx.baseDamage)
					if hitTarget.hp > 0 then
						applyUnitWounded(
							ctx,
							hitTarget,
							woundedDur,
							E1_TUNING.basicWoundedStacks,
							maxWounded
						)
					end
					recordShot(
						ctx,
						hitTarget.id,
						applied,
						"Line",
						false,
						isCrit,
						ctx.enemyX[hitIdx],
						ctx.enemyZ[hitIdx],
						0,
						0
					)
				end
			end
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local isLv12 = ctx.unitInst.level >= 12
			local maxWounded = if isLv12
				then E1_TUNING.lv12MaxWounded
				else GameConfig.WOUNDED_MAX_STACKS
			local woundedDur = if isLv12
				then E1_TUNING.lv12WoundedDuration
				else E1_TUNING.skillWoundedDuration
			local radius = E1_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local wasWounded = enemy.debuffs.woundedStacks > 0
							and enemy.debuffs.woundedTimer > 0
						local applied, isCrit = hitEnemy(
							ctx,
							enemy,
							eIdx,
							ctx.baseDamage * E1_TUNING.skillDamageMult,
							true
						)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							if ctx.unitInst.level >= 6 and wasWounded then
								local secondApplied, secondCrit = hitEnemy(
									ctx,
									enemy,
									eIdx,
									ctx.baseDamage * E1_TUNING.lv6SecondImpactMult,
									true
								)
								totalDmg += secondApplied
								if secondCrit then
									anyCrit = true
								end
							end
							if enemy.hp > 0 then
								applyUnitWounded(ctx, enemy, woundedDur, maxWounded, maxWounded)
							end
						end
					end
				end
			end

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
	E2_Deadeye = table.freeze({
		tuning = E2_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local inst = ctx.unitInst
			local target = ctx.primaryTarget
			if inst.lastTargetId == target.id then
				inst.consecutiveHits = (inst.consecutiveHits or 0) + 1
			else
				inst.lastTargetId = target.id
				inst.consecutiveHits = 1
			end

			local debuffs = target.debuffs
			local hasShred = (debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0)
				or (debuffs.acidStacks > 0 and debuffs.acidTimer > 0)
			local critChanceBonus = if hasShred then E2_TUNING.shredCritChanceBonus else 0
			local critMultBonus = if hasShred then E2_TUNING.shredCritMultBonus else 0
			local hpRatio = if target.maxHp > 0 then (target.hp / target.maxHp) else 1
			local executeMult = if hpRatio < E2_TUNING.executeThreshold
				then E2_TUNING.executeMult
				else 1.0
			local guaranteedCrit = inst.level >= 6
				and ((inst.consecutiveHits or 0) % E2_TUNING.lv6GuaranteedCritCadence == 0)

			local wasHighValue = isHighValueEnemy(target)
			local applied, isCrit = hitEnemy(
				ctx,
				target,
				ctx.primaryIdx,
				ctx.baseDamage * executeMult,
				guaranteedCrit,
				critChanceBonus,
				critMultBonus,
				guaranteedCrit
			)

			if inst.level >= 12 and target.hp <= 0 and wasHighValue then
				inst.attackCooldown = 0
				inst.selfAsBoost = E2_TUNING.lv12KillAsBoost
				inst.selfErBoost = 0
				inst.selfBoostTimer = E2_TUNING.lv12KillAsDuration
			end

			recordShot(
				ctx,
				target.id,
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
	E3_StimTech = table.freeze({
		tuning = E3_TUNING,
		basicAttack = nil,
		techSkill = function(ctx: UnitActionContext): ()
			local duration = if ctx.unitInst.level >= 12
				then E3_TUNING.lv12SurgeDuration
				else E3_TUNING.surgeDuration
			local silenceShield = if ctx.unitInst.level >= 12
				then E3_TUNING.lv12SilenceShieldDuration
				else nil
			applyAuraScopeSurge(
				ctx,
				duration,
				E3_TUNING.surgeAsBonus,
				E3_TUNING.surgeAttackBonus,
				nil,
				true,
				silenceShield
			)

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				0,
				"Single",
				true,
				false,
				ctx.targetX,
				ctx.targetZ,
				0,
				0
			)
		end,
	}),
	E4_Orbital = table.freeze({
		tuning = E4_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local prevShield = ctx.primaryTarget.shield
			local applied, isCrit = hitEnemy(ctx, ctx.primaryTarget, ctx.primaryIdx, ctx.baseDamage)
			if prevShield > 0 and ctx.primaryTarget.shield <= 0 then
				ctx.unitInst.energy =
					math.min(ctx.def.energyCost, ctx.unitInst.energy + E4_TUNING.shieldBreakEnergy)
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
			local radius = E4_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local rawDmg = ctx.baseDamage * E4_TUNING.skillDamageMult
			local totalDmg = 0
			local anyCrit = false
			local brokeAnyShield = false
			local hitAnyBoss = ctx.primaryTarget.isBoss

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						if enemy.isBoss then
							hitAnyBoss = true
						end
						local prevShield = enemy.shield
						local applied, isCrit = hitEnemy(ctx, enemy, eIdx, rawDmg)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if prevShield > 0 and enemy.shield <= 0 then
							brokeAnyShield = true
						end
						if ctx.unitInst.level >= 6 and enemy.hp > 0 then
							applyUnitShieldRegenBlock(ctx, enemy, 0.5)
						end
					end
				end
			end

			if ctx.unitInst.level >= 6 then
				local critChance, critMult = getEffectiveCritStats(ctx)
				local hasAftershock = ctx.unitInst.level >= 12 and (brokeAnyShield or hitAnyBoss)
				DebuffEngine.spawnTrackZone(ctx.state, {
					id = ctx.state.nextZoneId,
					kind = "EmpFallout",
					sourceId = ctx.unitId,
					x = ctx.targetX,
					z = ctx.targetZ,
					radius = radius,
					remaining = E4_TUNING.lv6FalloutDuration,
					slowPercent = 0,
					slowDuration = 0,
					dps = ctx.baseDamage * E4_TUNING.lv6FalloutDpsMult,
					empShieldMult = ctx.def.empShieldMult,
					bossDamageMult = ctx.def.bossDamageMult,
					critChance = critChance,
					critMult = critMult,
					aftershockDelay = if hasAftershock then E4_TUNING.lv12AftershockDelay else nil,
					aftershockDamage = if hasAftershock
						then ctx.baseDamage * E4_TUNING.lv12AftershockMult
						else nil,
					aftershockTargetId = if hasAftershock then ctx.primaryTarget.id else nil,
				})
			end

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
	E5_Thermite = table.freeze({
		tuning = E5_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local critChance, critMult = getEffectiveCritStats(ctx)
			local isLv6 = ctx.unitInst.level >= 6
			local popRadius = if isLv6
				then E5_TUNING.lv6PopRadius
				else GameConfig.BURN_SPREAD_RADIUS
			local popDamage = ctx.baseDamage * E5_TUNING.popDamageMult
			local popRefresh = if isLv6 then 1 else 0
			local burnDps = ctx.baseDamage * E5_TUNING.burnDpsRatio

			local radius = ctx.def.splashRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(ctx, enemy, eIdx, ctx.baseDamage)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							applyUnitBurn(
								ctx,
								enemy,
								burnDps,
								GameConfig.BURN_BASE_DURATION,
								critChance,
								critMult,
								popDamage,
								popRadius,
								nil,
								nil,
								popRefresh
							)
						end
					end
				end
			end

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				false,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local critChance, critMult = getEffectiveCritStats(ctx)
			local isLv6 = ctx.unitInst.level >= 6
			local popRadius = if isLv6
				then E5_TUNING.lv6PopRadius
				else GameConfig.BURN_SPREAD_RADIUS
			local popDamage = ctx.baseDamage * E5_TUNING.popDamageMult
			local popRefresh = if isLv6 then 1 else 0
			local burnDps = ctx.baseDamage * E5_TUNING.skillBurnDpsRatio

			local radius = E5_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit =
							hitEnemy(ctx, enemy, eIdx, ctx.baseDamage * E5_TUNING.skillDamageMult)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							applyUnitBurn(
								ctx,
								enemy,
								burnDps,
								GameConfig.BURN_BASE_DURATION,
								critChance,
								critMult,
								popDamage,
								popRadius,
								nil,
								nil,
								popRefresh
							)
						end
					end
				end
			end

			DebuffEngine.spawnTrackZone(ctx.state, {
				id = ctx.state.nextZoneId,
				kind = "ThermalBlanket",
				sourceId = ctx.unitId,
				x = ctx.targetX,
				z = ctx.targetZ,
				radius = radius,
				remaining = E5_TUNING.skillZoneDuration,
				slowPercent = 0,
				slowDuration = 0,
				dps = ctx.baseDamage * E5_TUNING.skillZoneDpsRatio,
				burnDps = burnDps,
				critChance = critChance,
				critMult = critMult,
				burnEscalateRate = if ctx.unitInst.level >= 12
					then E5_TUNING.lv12EscalateRate
					else nil,
			})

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
	E6_Impact = table.freeze({
		tuning = E6_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local radius = ctx.def.splashRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false
			local rootChance = math.min(1, E6_TUNING.passiveRootChance + ctx.aura.controlProcBonus)
			local rootDur = E6_TUNING.passiveRootDuration * (1 + ctx.aura.controlProcBonus)

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(ctx, enemy, eIdx, ctx.baseDamage, false)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 and MatchUtil.sampleRandom01(ctx.rng) < rootChance then
							applyUnitRoot(ctx, enemy, rootDur)
						end
					end
				end
			end

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				false,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local isLv6 = ctx.unitInst.level >= 6
			local isLv12 = ctx.unitInst.level >= 12
			local radius = if isLv6 then E6_TUNING.lv6SkillRadius else E6_TUNING.skillRadius
			local radiusSq = radius * radius
			local stunDur = (if isLv6 then E6_TUNING.lv6StunDur else E6_TUNING.skillStunDur)
				* (1 + ctx.aura.controlProcBonus)
			local rootDur = (if isLv6 then E6_TUNING.lv6RootDur else E6_TUNING.skillRootDur)
				* (1 + ctx.aura.controlProcBonus)
			local pushback = if isLv12 then E6_TUNING.lv12Pushback else E6_TUNING.skillPushback
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(
							ctx,
							enemy,
							eIdx,
							ctx.baseDamage * E6_TUNING.skillDamageMult,
							true
						)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							enemy.totalDistanceTraveled =
								math.max(0, enemy.totalDistanceTraveled - pushback)
							applyUnitStun(ctx, enemy, stunDur)
							applyUnitRoot(ctx, enemy, rootDur)
						end
						if isLv12 and enemy.hp > 0 then
							local pulseDmg, pulseCrit = hitEnemy(
								ctx,
								enemy,
								eIdx,
								ctx.baseDamage * E6_TUNING.lv12PulseMult,
								true
							)
							totalDmg += pulseDmg
							if pulseCrit then
								anyCrit = true
							end
							if enemy.hp > 0 and (enemy.isBoss or enemy.isElite == true) then
								applyUnitStun(
									ctx,
									enemy,
									E6_TUNING.lv12StaggerStun * (1 + ctx.aura.controlProcBonus)
								)
							end
						end
					end
				end
			end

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
	L1_Goliath = table.freeze({
		tuning = L1_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			ctx.unitInst.shotCount += 1
			local cadence = if ctx.unitInst.level >= 6
				then L1_TUNING.lv6CleaveCadence
				else L1_TUNING.cleaveCadence
			local isCleave = (ctx.unitInst.shotCount % cadence == 0)

			if isCleave then
				local cleaveRadius = if ctx.unitInst.level >= 6
					then L1_TUNING.lv6CleaveRadius
					else L1_TUNING.cleaveRadius
				local radiusSq = cleaveRadius * cleaveRadius
				local enemies = ctx.state.enemies
				local enemyCount = math.min(#enemies, ctx.enemyPosCount)
				local cleaveDmg = ctx.baseDamage * L1_TUNING.cleaveDamageMult
				local totalDmg = 0
				local anyCrit = false
				local gainedTempo = false

				for eIdx = 1, enemyCount do
					local enemy = enemies[eIdx]
					if enemy.hp > 0 then
						local dx = ctx.enemyX[eIdx] - ctx.targetX
						local dz = ctx.enemyZ[eIdx] - ctx.targetZ
						if (dx * dx + dz * dz) <= radiusSq then
							local isWounded = enemy.debuffs.woundedStacks > 0
								and enemy.debuffs.woundedTimer > 0
							local critMultBonus = if isWounded
								then L1_TUNING.woundedCritMultBonus
								else 0
							local applied, isCrit =
								hitEnemy(ctx, enemy, eIdx, cleaveDmg, true, 0, critMultBonus, false)
							totalDmg += applied
							if isCrit then
								anyCrit = true
							end
							if enemy.hp <= 0 or enemy.isBoss then
								gainedTempo = true
							end
						end
					end
				end

				if ctx.unitInst.level >= 12 and gainedTempo then
					ctx.unitInst.spoolIdleTimer = 0
					ctx.unitInst.spoolStacks =
						math.min(L1_TUNING.overdriveMaxStacks, (ctx.unitInst.spoolStacks or 0) + 1)
				end

				recordShot(
					ctx,
					ctx.primaryTarget.id,
					totalDmg,
					"Splash",
					false,
					anyCrit,
					ctx.targetX,
					ctx.targetZ,
					cleaveRadius,
					0
				)
				return
			end

			local target = ctx.primaryTarget
			local isWounded = target.debuffs.woundedStacks > 0 and target.debuffs.woundedTimer > 0
			local critMultBonus = if isWounded then L1_TUNING.woundedCritMultBonus else 0
			local applied, isCrit = hitEnemy(
				ctx,
				target,
				ctx.primaryIdx,
				ctx.baseDamage,
				false,
				0,
				critMultBonus,
				false
			)
			if ctx.unitInst.level >= 12 and (target.hp <= 0 or target.isBoss) then
				ctx.unitInst.spoolIdleTimer = 0
				ctx.unitInst.spoolStacks =
					math.min(L1_TUNING.overdriveMaxStacks, (ctx.unitInst.spoolStacks or 0) + 1)
			end
			recordShot(
				ctx,
				target.id,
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
	L2_Barrage = table.freeze({
		tuning = L2_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local radius = ctx.def.splashRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local mult = if DebuffEngine.isControlled(enemy.debuffs)
							then L2_TUNING.controlledBonusMult
							else 1.0
						-- Basic hits deliberately do NOT break Freeze early (breaksFreeze = false)
						local applied, isCrit =
							hitEnemy(ctx, enemy, eIdx, ctx.baseDamage * mult, false)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							applyUnitWounded(ctx, enemy, L2_TUNING.woundedDuration, 1)
						end
					end
				end
			end

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				false,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local isLv6 = ctx.unitInst.level >= 6
			local isLv12 = ctx.unitInst.level >= 12
			local rockets = if isLv6 then L2_TUNING.lv6Rockets else L2_TUNING.rockets
			local radius = if isLv6 then L2_TUNING.lv6Radius else L2_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for r = 1, rockets do
				local isBunkerBuster = isLv12 and r == rockets
				for eIdx = 1, enemyCount do
					local enemy = enemies[eIdx]
					if enemy.hp > 0 then
						local dx = ctx.enemyX[eIdx] - ctx.targetX
						local dz = ctx.enemyZ[eIdx] - ctx.targetZ
						if (dx * dx + dz * dz) <= radiusSq then
							local pctRate = if enemy.isBoss
								then L2_TUNING.bossPctMaxHp
								else L2_TUNING.mobPctMaxHp
							local cap = L2_TUNING.pctHpCapPerRocket
							if isBunkerBuster and enemy.isBoss then
								pctRate *= 2
								cap *= 2
							end
							local pctDmg = math.min(cap, enemy.maxHp * pctRate)
							local ctrlBonus = if DebuffEngine.isControlled(enemy.debuffs)
								then L2_TUNING.controlledBonusMult
								else 1.0
							local rawDmg = (ctx.baseDamage * L2_TUNING.rocketBaseMult + pctDmg)
								* ctrlBonus
							local applied, isCrit = hitEnemy(ctx, enemy, eIdx, rawDmg, true)
							totalDmg += applied
							if isCrit then
								anyCrit = true
							end
							if enemy.hp > 0 then
								applyUnitWounded(
									ctx,
									enemy,
									if isBunkerBuster then 9.0 else L2_TUNING.woundedDuration,
									1
								)
							end
						end
					end
				end
			end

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
	L3_Cipher = table.freeze({
		tuning = L3_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local target = ctx.primaryTarget
			local prevShield = target.shield
			local applied, isCrit = hitEnemy(ctx, target, ctx.primaryIdx, ctx.baseDamage)
			local brokeShield = prevShield > 0 and target.shield <= 0
			local sixthBossHit = false
			if prevShield <= 0 and isHighValueEnemy(target) then
				ctx.unitInst.shotCount += 1
				sixthBossHit = (ctx.unitInst.shotCount % 6 == 0)
			end

			recordShot(
				ctx,
				target.id,
				applied,
				"Single",
				false,
				isCrit,
				ctx.targetX,
				ctx.targetZ,
				0,
				0
			)

			if brokeShield or sixthBossHit then
				triggerL3Overcharge(ctx, ctx.targetX, ctx.targetZ)
			end
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local isLv6 = ctx.unitInst.level >= 6
			local bolts = if isLv6 then L3_TUNING.lv6Bolts else L3_TUNING.bolts

			local targetIndices = TargetingShapes.selectTargetsForShape(
				ctx.state.enemies,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.tileX,
				ctx.tileZ,
				ctx.primaryIdx,
				ctx.def,
				ctx.effectiveRange,
				scratchTargets,
				prepareShapeOverrides("MultiTarget", nil, nil, nil, nil, 3)
			)
			local uniqueCount = #targetIndices
			if uniqueCount == 0 then
				return
			end
			table.clear(scratchUniqueTargets)
			for i = 1, uniqueCount do
				scratchUniqueTargets[i] = targetIndices[i]
			end

			for b = 1, bolts do
				local slot = ((b - 1) % uniqueCount) + 1
				local tIdx = scratchUniqueTargets[slot]
				local target = ctx.state.enemies[tIdx]
				if target == nil or target.hp <= 0 then
					local fallback = TargetingShapes.selectPrimaryTarget(
						ctx.state.enemies,
						ctx.enemyX,
						ctx.enemyZ,
						ctx.tileX,
						ctx.tileZ,
						ctx.rangeSq,
						ctx.def.targeting,
						ctx.def.preferShielded
					)
					if fallback ~= nil then
						tIdx = fallback
						target = ctx.state.enemies[fallback]
					end
				end

				if target ~= nil and target.hp > 0 then
					local prevShield = target.shield
					local unshieldedPct = if isLv6 and target.shield <= 0
						then math.min(
							L3_TUNING.lv6PctCapPerBolt,
							target.maxHp * L3_TUNING.lv6UnshieldedPctHp
						)
						else 0
					local rawDmg = ctx.baseDamage * L3_TUNING.boltBaseMult + unshieldedPct
					local applied, isCrit = hitEnemy(ctx, target, tIdx, rawDmg)
					if target.hp > 0 then
						applyUnitShieldRegenBlock(ctx, target, 4.0)
					end
					recordShot(
						ctx,
						target.id,
						applied,
						"MultiTarget",
						true,
						isCrit,
						ctx.enemyX[tIdx],
						ctx.enemyZ[tIdx],
						0,
						0
					)
					if prevShield > 0 and target.shield <= 0 then
						triggerL3Overcharge(ctx, ctx.enemyX[tIdx], ctx.enemyZ[tIdx])
					end
				end
			end
		end,
	}),
	L4_Helios = table.freeze({
		tuning = L4_TUNING,
		isEnergyBattery = true,
		basicAttack = function(ctx: UnitActionContext): ()
			local chainTargets = if ctx.unitInst.level >= 6
				then L4_TUNING.lv6ChainTargets
				else (ctx.def.chainTargets or 4)
			executeShapeHits(
				ctx,
				"Chain",
				false,
				1.0,
				nil,
				prepareShapeOverrides("Chain", nil, nil, chainTargets, ctx.def.chainRadius, nil)
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			grantAuraScopeEnergy(ctx, L4_TUNING.skillEnergyAmount, nil)

			local radius = L4_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false
			local isLv6 = ctx.unitInst.level >= 6
			if isLv6 then
				table.clear(scratchFeedbackIndices)
			end

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local prevShield = enemy.shield
						local applied, isCrit =
							hitEnemy(ctx, enemy, eIdx, ctx.baseDamage * L4_TUNING.skillDamageMult)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if isLv6 and prevShield > 0 and enemy.shield <= 0 then
							table.insert(scratchFeedbackIndices, eIdx)
						end
					end
				end
			end

			if isLv6 and #scratchFeedbackIndices > 0 then
				local fbRadSq = L4_TUNING.lv6FeedbackRadius * L4_TUNING.lv6FeedbackRadius
				local fbDmg = ctx.baseDamage * L4_TUNING.lv6FeedbackMult
				for i = 1, #scratchFeedbackIndices do
					local anchorIdx = scratchFeedbackIndices[i]
					local ax = ctx.enemyX[anchorIdx]
					local az = ctx.enemyZ[anchorIdx]
					for eIdx = 1, enemyCount do
						if eIdx ~= anchorIdx then
							local other = enemies[eIdx]
							if other.hp > 0 then
								local dx = ctx.enemyX[eIdx] - ax
								local dz = ctx.enemyZ[eIdx] - az
								if (dx * dx + dz * dz) <= fbRadSq then
									local applied = hitEnemy(ctx, other, eIdx, fbDmg)
									totalDmg += applied
								end
							end
						end
					end
				end
			end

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
	L5_Caustic = table.freeze({
		tuning = L5_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local critChance, critMult = getEffectiveCritStats(ctx)
			local isLv6 = ctx.unitInst.level >= 6
			local napalmLevel = ctx.unitInst.level
			local napalmDamage = ctx.baseDamage * L5_TUNING.lv12NapalmMult
			local acidDps = ctx.baseDamage * L5_TUNING.acidDpsRatio
			local burnDps = ctx.baseDamage * L5_TUNING.burnDpsRatio

			local radius = ctx.def.splashRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(ctx, enemy, eIdx, ctx.baseDamage)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							applyUnitAcid(ctx, enemy, 4.0, acidDps, 1, critChance, critMult)
							applyUnitBurn(
								ctx,
								enemy,
								burnDps,
								GameConfig.BURN_BASE_DURATION,
								critChance,
								critMult,
								nil,
								nil,
								napalmLevel,
								napalmDamage
							)
						end
					end
				end
			end

			DebuffEngine.spawnTrackZone(ctx.state, {
				id = ctx.state.nextZoneId,
				kind = "AcidFire",
				sourceId = ctx.unitId,
				x = ctx.targetX,
				z = ctx.targetZ,
				radius = L5_TUNING.puddleRadius,
				remaining = L5_TUNING.puddleDuration,
				slowPercent = 0,
				slowDuration = 0,
				dps = ctx.baseDamage * L5_TUNING.puddleDpsRatio,
				acidDps = acidDps,
				burnDps = burnDps,
				critChance = critChance,
				critMult = critMult,
				flareInterval = if isLv6 then L5_TUNING.lv6FlareInterval else nil,
				flareTimer = if isLv6 then L5_TUNING.lv6FlareInterval else nil,
				flareDamage = if isLv6 then ctx.baseDamage * L5_TUNING.lv6FlareMult else nil,
				flareRadius = if isLv6 then L5_TUNING.lv6FlareRadius else nil,
			})

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				false,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local critChance, critMult = getEffectiveCritStats(ctx)
			local isLv6 = ctx.unitInst.level >= 6
			local napalmLevel = ctx.unitInst.level
			local napalmDamage = ctx.baseDamage * L5_TUNING.lv12NapalmMult
			local acidDps = ctx.baseDamage * L5_TUNING.skillAcidDpsRatio
			local burnDps = ctx.baseDamage * L5_TUNING.skillBurnDpsRatio

			local radius = L5_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit =
							hitEnemy(ctx, enemy, eIdx, ctx.baseDamage * L5_TUNING.skillDamageMult)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							applyUnitAcid(ctx, enemy, 5.0, acidDps, 2, critChance, critMult)
							applyUnitBurn(
								ctx,
								enemy,
								burnDps,
								4.0,
								critChance,
								critMult,
								nil,
								nil,
								napalmLevel,
								napalmDamage
							)
						end
					end
				end
			end

			DebuffEngine.spawnTrackZone(ctx.state, {
				id = ctx.state.nextZoneId,
				kind = "AcidFire",
				sourceId = ctx.unitId,
				x = ctx.targetX,
				z = ctx.targetZ,
				radius = radius,
				remaining = L5_TUNING.skillZoneDuration,
				slowPercent = 0,
				slowDuration = 0,
				dps = ctx.baseDamage * L5_TUNING.skillZoneDpsRatio,
				acidDps = acidDps,
				burnDps = burnDps,
				critChance = critChance,
				critMult = critMult,
				flareInterval = if isLv6 then 0.85 else nil,
				flareTimer = if isLv6 then 0.85 else nil,
				flareDamage = if isLv6 then ctx.baseDamage * 0.80 else nil,
				flareRadius = if isLv6 then 6.0 else nil,
			})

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
	L6_Zero = table.freeze({
		tuning = L6_TUNING,
		basicAttack = function(ctx: UnitActionContext): ()
			local shatterDmg, critChance, critMult, shatterRadius, shatterChillSlow, shatterBossPctHp =
				getL6ShatterParams(ctx)

			local radius = ctx.def.splashRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit = hitEnemy(ctx, enemy, eIdx, ctx.baseDamage)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							local chillStacks = if enemy.debuffs.hasExternalChill
									and enemy.debuffs.freezeTimer <= 0
								then GameConfig.CHILL_FREEZE_THRESHOLD
								else 1
							applyUnitChill(
								ctx,
								enemy,
								L6_TUNING.chillSlow,
								L6_TUNING.chillDuration * (1 + ctx.aura.controlProcBonus),
								chillStacks,
								shatterDmg,
								critChance,
								critMult,
								shatterRadius,
								shatterChillSlow,
								shatterBossPctHp
							)
						end
					end
				end
			end

			recordShot(
				ctx,
				ctx.primaryTarget.id,
				totalDmg,
				"Splash",
				false,
				anyCrit,
				ctx.targetX,
				ctx.targetZ,
				radius,
				0
			)
		end,
		techSkill = function(ctx: UnitActionContext): ()
			local shatterDmg, critChance, critMult, shatterRadius, shatterChillSlow, shatterBossPctHp =
				getL6ShatterParams(ctx)

			local radius = L6_TUNING.skillRadius
			local radiusSq = radius * radius
			local enemies = ctx.state.enemies
			local enemyCount = math.min(#enemies, ctx.enemyPosCount)
			local totalDmg = 0
			local anyCrit = false

			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = ctx.enemyX[eIdx] - ctx.targetX
					local dz = ctx.enemyZ[eIdx] - ctx.targetZ
					if (dx * dx + dz * dz) <= radiusSq then
						local applied, isCrit =
							hitEnemy(ctx, enemy, eIdx, ctx.baseDamage * L6_TUNING.skillDamageMult)
						totalDmg += applied
						if isCrit then
							anyCrit = true
						end
						if enemy.hp > 0 then
							local debuffs = enemy.debuffs
							if debuffs.freezeTimer > 0 then
								debuffs.freezeShatterDamage =
									math.max(debuffs.freezeShatterDamage, shatterDmg)
								debuffs.freezeCritChance =
									math.max(debuffs.freezeCritChance, critChance)
								debuffs.freezeCritMult = math.max(debuffs.freezeCritMult, critMult)
								debuffs.freezeShatterRadius =
									math.max(debuffs.freezeShatterRadius, shatterRadius)
								debuffs.freezeShatterChillSlow =
									math.max(debuffs.freezeShatterChillSlow, shatterChillSlow)
								debuffs.freezeShatterBossPctHp =
									math.max(debuffs.freezeShatterBossPctHp, shatterBossPctHp)

								totalDmg += DamageResolver.resolveFreezeShatter(
									populateShatterReq(
										ctx,
										enemy,
										eIdx,
										GameConfig.EARLY_SHATTER_MULT
									)
								)
							else
								applyUnitFreeze(
									ctx,
									enemy,
									GameConfig.FREEZE_DURATION,
									shatterDmg,
									critChance,
									critMult,
									shatterRadius,
									shatterChillSlow,
									shatterBossPctHp
								)
							end
						end
					end
				end
			end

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

function UnitBehaviorRegistry.stepInstanceTimers(unitInst: UnitInstanceState, dt: number): ()
	if unitInst.selfBoostTimer ~= nil and unitInst.selfBoostTimer > 0 then
		unitInst.selfBoostTimer -= dt
		if unitInst.selfBoostTimer <= 0 then
			unitInst.selfBoostTimer = nil
			unitInst.selfAsBoost = nil
			unitInst.selfErBoost = nil
		end
	end

	if unitInst.spoolStacks ~= nil and unitInst.spoolStacks > 0 then
		local idle = (unitInst.spoolIdleTimer or 0) + dt
		while idle >= 3.5 and unitInst.spoolStacks > 0 do
			unitInst.spoolStacks -= 1
			idle -= 1.0
		end
		if unitInst.spoolStacks <= 0 then
			unitInst.spoolStacks = 0
			unitInst.spoolIdleTimer = 0
		else
			unitInst.spoolIdleTimer = idle
		end
	end
end

function UnitBehaviorRegistry.getInstanceModifiers(
	unitId: UnitId,
	unitInst: UnitInstanceState
): (number, number)
	local asBonus = if unitInst.selfBoostTimer ~= nil and unitInst.selfBoostTimer > 0
		then (unitInst.selfAsBoost or 0)
		else 0
	local erBonus = if unitInst.selfBoostTimer ~= nil and unitInst.selfBoostTimer > 0
		then (unitInst.selfErBoost or 0)
		else 0

	local spoolStacks = unitInst.spoolStacks or 0
	if spoolStacks > 0 then
		local kit = KITS[unitId]
		local perStack = if kit ~= nil then kit.tuning.asPerStack else nil
		if perStack ~= nil then
			asBonus += spoolStacks * perStack
		end
	end

	return asBonus, erBonus
end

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
