--!strict
-- Pure internal damage resolution: Wounded/Acid/Contract amps, crits, Shield absorption/spill,
-- Freeze Shatter breaks & AoE chains, Burn death-pops, Napalm eruptions, BountyZone payouts, and Boss hooks.

local ChapterLogic = require("../ChapterLogic")
local CombatTelemetry = require("../CombatTelemetry")
local EnemyCatalog = require("../EnemyCatalog")
local EnemyModifiers = require("../EnemyModifiers")
local GameConfig = require("../GameConfig")
local DebuffRules = require("../MatchInternal/DebuffRules")
local EnemyFactory = require("../MatchInternal/EnemyFactory")
local MatchUtil = require("../MatchInternal/MatchUtil")
local MatchTypes = require("../MatchTypes")
local TrackGeometry = require("../TrackGeometry")

type CombatStepResult = MatchTypes.CombatStepResult
type DamageType = MatchTypes.DamageType
type EnemyDebuffState = MatchTypes.EnemyDebuffState
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TelemetrySourceId = MatchTypes.TelemetrySourceId
type UnitDefinition = MatchTypes.UnitDefinition
type UnitId = MatchTypes.UnitId

export type DamageContext = {
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	damageType: DamageType,
	result: CombatStepResult,
	rng: RngFn?,
	sourceId: TelemetrySourceId?,
	bossDamageMult: number?,
	empShieldMult: number?,
	critChance: number?,
	critMult: number?,
	breaksFreeze: boolean?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?,
}

export type FreezeShatterRequest = {
	state: MatchState,
	enemy: EnemyState,
	damageMultiplier: number,
	result: CombatStepResult,
	rng: RngFn?,
	sourceId: TelemetrySourceId?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?,
}

export type DotDamageRequest = {
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	critChance: number,
	critMult: number,
	result: CombatStepResult,
	rng: RngFn?,
	sourceId: TelemetrySourceId?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?,
}

export type UnitHitRequest = {
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	def: UnitDefinition,
	tileIndex: number?,
	sourceId: TelemetrySourceId?,
	breaksFreeze: boolean?,
	critChanceBonus: number?,
	critMultBonus: number?,
	guaranteedCrit: boolean?,
	result: CombatStepResult,
	rng: RngFn?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?,
}

export type UnitSplashRequest = {
	state: MatchState,
	enemyX: { number },
	enemyZ: { number },
	enemyPosCount: number,
	centerX: number,
	centerZ: number,
	radius: number,
	rawDamage: number,
	def: UnitDefinition,
	tileIndex: number?,
	sourceId: TelemetrySourceId?,
	breaksFreeze: boolean?,
	result: CombatStepResult,
	rng: RngFn?,
}

local DamageResolver = {}

local scratchHitCtx: DamageContext? = nil
local scratchDotCtx: DamageContext? = nil
local scratchShatterCtx: DamageContext? = nil
local scratchShatterAoeCtx: DamageContext? = nil
local scratchEarlyShatterReq: FreezeShatterRequest? = nil
local scratchSplashHitReq: UnitHitRequest? = nil
local scratchPopCtxPool: { DamageContext? } = { nil, nil, nil }
local burnPopDepth = 0

local function populateDamageContext(
	existing: DamageContext?,
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	damageType: DamageType,
	result: CombatStepResult,
	rng: RngFn?,
	sourceId: TelemetrySourceId?,
	bossDamageMult: number?,
	empShieldMult: number?,
	critChance: number?,
	critMult: number?,
	breaksFreeze: boolean?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?
): DamageContext
	if existing == nil then
		return {
			state = state,
			enemy = enemy,
			rawDamage = rawDamage,
			damageType = damageType,
			result = result,
			rng = rng,
			sourceId = sourceId,
			bossDamageMult = bossDamageMult,
			empShieldMult = empShieldMult,
			critChance = critChance,
			critMult = critMult,
			breaksFreeze = breaksFreeze,
			enemyX = enemyX,
			enemyZ = enemyZ,
			enemyPosCount = enemyPosCount,
			enemyIdx = enemyIdx,
		}
	end
	existing.state = state
	existing.enemy = enemy
	existing.rawDamage = rawDamage
	existing.damageType = damageType
	existing.result = result
	existing.rng = rng
	existing.sourceId = sourceId
	existing.bossDamageMult = bossDamageMult
	existing.empShieldMult = empShieldMult
	existing.critChance = critChance
	existing.critMult = critMult
	existing.breaksFreeze = breaksFreeze
	existing.enemyX = enemyX
	existing.enemyZ = enemyZ
	existing.enemyPosCount = enemyPosCount
	existing.enemyIdx = enemyIdx
	return existing
end

local function getEnemyXZ(
	enemy: EnemyState,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	enemyIdx: number?,
	boardLayout: MatchTypes.BoardLayoutId?
): (number, number)
	if enemyX ~= nil and enemyZ ~= nil and enemyIdx ~= nil and enemyIdx >= 1 then
		local count = if enemyPosCount ~= nil then enemyPosCount else #enemyX
		if enemyIdx <= count then
			return enemyX[enemyIdx], enemyZ[enemyIdx]
		end
	end
	return TrackGeometry.sampleTrackXZ(enemy.totalDistanceTraveled, boardLayout)
end

local function awardContractPayout(
	state: MatchState,
	debuffs: EnemyDebuffState,
	isHighValue: boolean
): ()
	local isLv12Bonus = debuffs.contractSourceLevel >= 12 and isHighValue
	local diceAmount = GameConfig.CONTRACT_MARK_BASE_DICE * (if isLv12Bonus then 2 else 1)
	state.dice += diceAmount
	CombatTelemetry.recordEconomy(state.telemetry, "R3_Fixer" :: TelemetrySourceId, 0, diceAmount)

	if isLv12Bonus and MatchUtil.isValidTileIndex(debuffs.contractSourceTileIdx) then
		local tile = state.tiles[debuffs.contractSourceTileIdx]
		if tile ~= nil and tile.unitId == "R3_Fixer" then
			local def = GameConfig.getUnitDef("R3_Fixer")
			for i = 1, tile.count do
				local inst = tile.units[i]
				if inst ~= nil then
					inst.energy = math.min(
						def.energyCost,
						inst.energy + GameConfig.CONTRACT_MARK_LV12_ENERGY_REFUND
					)
				end
			end
		end
	end
end

local function spreadBurnOnDeath(
	state: MatchState,
	dyingEnemy: EnemyState,
	result: CombatStepResult,
	rng: RngFn?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	dyingIdx: number?
): ()
	local debuffs = dyingEnemy.debuffs
	local burnDps = debuffs.burnDps
	local burnTimer = debuffs.burnTimer
	if burnDps <= 0 or burnTimer <= 0 then
		return
	end
	if burnPopDepth >= GameConfig.MAX_BURN_POP_DEPTH then
		return
	end

	local burnCritChance = debuffs.burnCritChance
	local burnCritMult = debuffs.burnCritMult
	local burnPopDamage = debuffs.burnPopDamage
	local burnPopRadius = debuffs.burnPopRadius
	local burnPopRefresh = debuffs.burnPopRefresh
	local burnSourceId: TelemetrySourceId? = debuffs.burnSourceId
	local hasAcid = debuffs.acidStacks > 0 and debuffs.acidTimer > 0
	local acidDps = debuffs.acidDps
	local acidCritChance = debuffs.acidCritChance
	local acidCritMult = debuffs.acidCritMult
	local acidSourceId: TelemetrySourceId? = debuffs.acidSourceId
	local napalmLevel = debuffs.napalmDeathLevel
	local napalmDamage = debuffs.napalmDeathDamage

	local originX, originZ =
		getEnemyXZ(dyingEnemy, enemyX, enemyZ, enemyPosCount, dyingIdx, state.boardLayout)
	local spreadRadius = if burnPopRadius > 0 then burnPopRadius else GameConfig.BURN_SPREAD_RADIUS
	local radiusSq = spreadRadius * spreadRadius

	burnPopDepth += 1
	local depthIdx = burnPopDepth

	for i = 1, #state.enemies do
		local other = state.enemies[i]
		if other ~= dyingEnemy and other.hp > 0 then
			local ox, oz = getEnemyXZ(other, enemyX, enemyZ, enemyPosCount, i, state.boardLayout)
			local dx = ox - originX
			local dz = oz - originZ
			if (dx * dx + dz * dz) <= radiusSq then
				if burnPopDamage > 0 then
					local popCtx = populateDamageContext(
						scratchPopCtxPool[depthIdx],
						state,
						other,
						burnPopDamage,
						"Elemental",
						result,
						rng,
						burnSourceId,
						nil,
						nil,
						burnCritChance,
						burnCritMult,
						false,
						enemyX,
						enemyZ,
						enemyPosCount,
						i
					)
					scratchPopCtxPool[depthIdx] = popCtx
					DamageResolver.applyDamage(popCtx)
				end
				if other.hp > 0 then
					local spreadDuration = if burnPopRefresh > 0
						then GameConfig.BURN_BASE_DURATION
						else burnTimer
					DebuffRules.applyBurn(
						other,
						burnDps,
						spreadDuration,
						burnCritChance,
						burnCritMult,
						burnPopDamage,
						burnPopRadius,
						napalmLevel,
						napalmDamage,
						burnPopRefresh,
						burnSourceId
					)
					if spreadDuration > 0 then
						CombatTelemetry.recordDebuff(
							state.telemetry,
							burnSourceId,
							1,
							spreadDuration
						)
					end
				end
			end
		end
	end

	-- L5_Caustic Lv 12: Acid + Burn death erupts in Napalm-Acid blast + spawns fresh AcidFire puddle
	if hasAcid and napalmLevel >= 12 and napalmDamage > 0 then
		local napalmRadius = 8.0
		local napalmRadiusSq = napalmRadius * napalmRadius
		local napalmSource: TelemetrySourceId = (
			acidSourceId
			or burnSourceId
			or "L5_Caustic"
		) :: TelemetrySourceId
		for i = 1, #state.enemies do
			local other = state.enemies[i]
			if other ~= dyingEnemy and other.hp > 0 then
				local ox, oz =
					getEnemyXZ(other, enemyX, enemyZ, enemyPosCount, i, state.boardLayout)
				local dx = ox - originX
				local dz = oz - originZ
				if (dx * dx + dz * dz) <= napalmRadiusSq then
					local napalmCtx = populateDamageContext(
						scratchPopCtxPool[depthIdx],
						state,
						other,
						napalmDamage,
						"Elemental",
						result,
						rng,
						napalmSource,
						nil,
						nil,
						math.max(acidCritChance, burnCritChance),
						math.max(acidCritMult, burnCritMult),
						false,
						enemyX,
						enemyZ,
						enemyPosCount,
						i
					)
					scratchPopCtxPool[depthIdx] = napalmCtx
					DamageResolver.applyDamage(napalmCtx)
					if other.hp > 0 then
						local resolvedAcidSource: TelemetrySourceId = acidSourceId or napalmSource
						local resolvedBurnSource: TelemetrySourceId = burnSourceId or napalmSource
						DebuffRules.applyAcid(
							other,
							4.0,
							acidDps,
							1,
							acidCritChance,
							acidCritMult,
							resolvedAcidSource
						)
						CombatTelemetry.recordDebuff(state.telemetry, resolvedAcidSource, 1, 4.0)
						DebuffRules.applyBurn(
							other,
							burnDps,
							3.0,
							burnCritChance,
							burnCritMult,
							burnPopDamage,
							burnPopRadius,
							napalmLevel,
							napalmDamage,
							burnPopRefresh,
							resolvedBurnSource
						)
						CombatTelemetry.recordDebuff(state.telemetry, resolvedBurnSource, 1, 3.0)
					end
				end
			end
		end

		MatchUtil.appendCappedTrackZone(state, {
			id = state.nextZoneId,
			kind = "AcidFire",
			sourceId = napalmSource,
			x = originX,
			z = originZ,
			radius = 6.5,
			remaining = 3.0,
			slowPercent = 0,
			slowDuration = 0,
			dps = napalmDamage * 0.25,
			acidDps = math.max(GameConfig.ACID_BASE_DPS, acidDps),
			burnDps = burnDps,
			critChance = math.max(acidCritChance, burnCritChance),
			critMult = math.max(acidCritMult, burnCritMult),
		})
	end

	burnPopDepth -= 1
end

function DamageResolver.resolveFreezeShatter(req: FreezeShatterRequest): number
	local enemy = req.enemy
	local debuffs = enemy.debuffs
	local shatterBase = if debuffs.freezeShatterDamage > 0
		then debuffs.freezeShatterDamage
		else GameConfig.SHATTER_BASE_DAMAGE
	local critChance = debuffs.freezeCritChance
	local critMult = debuffs.freezeCritMult
	local shatterRadius = debuffs.freezeShatterRadius
	local shatterChillSlow = debuffs.freezeShatterChillSlow
	local shatterBossPctHp = debuffs.freezeShatterBossPctHp
	local sourceId: TelemetrySourceId? = req.sourceId or debuffs.freezeSourceId

	debuffs.freezeTimer = 0
	debuffs.freezeShatterDamage = 0
	debuffs.freezeCritChance = 0
	debuffs.freezeCritMult = 1.5
	debuffs.freezeShatterRadius = 0
	debuffs.freezeShatterChillSlow = 0
	debuffs.freezeShatterBossPctHp = 0
	debuffs.freezeSourceId = nil

	local bossPctBonus = if enemy.isBoss and shatterBossPctHp > 0
		then enemy.maxHp * shatterBossPctHp
		else 0
	local primaryRaw = shatterBase * req.damageMultiplier + bossPctBonus

	local ctx = populateDamageContext(
		scratchShatterCtx,
		req.state,
		enemy,
		primaryRaw,
		"Elemental",
		req.result,
		req.rng,
		sourceId,
		nil,
		nil,
		critChance,
		critMult,
		false,
		req.enemyX,
		req.enemyZ,
		req.enemyPosCount,
		req.enemyIdx
	)
	scratchShatterCtx = ctx

	local shatterDmg = DamageResolver.applyDamage(ctx)
	if enemy.hp > 0 then
		debuffs.chillSlow = math.max(GameConfig.POST_SHATTER_CHILL_SLOW, shatterChillSlow)
		debuffs.chillTimer = math.max(debuffs.chillTimer, GameConfig.POST_SHATTER_CHILL_DURATION)
		debuffs.chillStacks = 0
	end

	-- AoE Shatter splash + Lv 6 chain-Chill spread (L6_Zero)
	if shatterRadius > 0 then
		local ox, oz = getEnemyXZ(
			enemy,
			req.enemyX,
			req.enemyZ,
			req.enemyPosCount,
			req.enemyIdx,
			req.state.boardLayout
		)
		local radiusSq = shatterRadius * shatterRadius
		local enemies = req.state.enemies
		for i = 1, #enemies do
			local other = enemies[i]
			if other ~= enemy and other.hp > 0 then
				local ex, ez = getEnemyXZ(
					other,
					req.enemyX,
					req.enemyZ,
					req.enemyPosCount,
					i,
					req.state.boardLayout
				)
				local dx = ex - ox
				local dz = ez - oz
				if (dx * dx + dz * dz) <= radiusSq then
					local otherBossBonus = if other.isBoss and shatterBossPctHp > 0
						then other.maxHp * shatterBossPctHp
						else 0
					local aoeRaw = shatterBase * req.damageMultiplier * 0.75 + otherBossBonus
					local aoeCtx = populateDamageContext(
						scratchShatterAoeCtx,
						req.state,
						other,
						aoeRaw,
						"Elemental",
						req.result,
						req.rng,
						sourceId,
						nil,
						nil,
						critChance,
						critMult,
						false,
						req.enemyX,
						req.enemyZ,
						req.enemyPosCount,
						i
					)
					scratchShatterAoeCtx = aoeCtx
					local aoeDmg = DamageResolver.applyDamage(aoeCtx)
					shatterDmg += aoeDmg
					if other.hp > 0 and shatterChillSlow > 0 then
						DebuffRules.applyChill(
							other,
							shatterChillSlow,
							3.0,
							1,
							shatterBase,
							critChance,
							critMult,
							shatterRadius,
							shatterChillSlow,
							shatterBossPctHp,
							nil,
							sourceId
						)
						CombatTelemetry.recordDebuff(req.state.telemetry, sourceId, 1, 3.0)
					end
				end
			end
		end
	end

	return shatterDmg
end

function DamageResolver.applyDamage(ctx: DamageContext): (number, boolean)
	local state = ctx.state
	local enemy = ctx.enemy
	local rawDamage = ctx.rawDamage
	local result = ctx.result

	if enemy.hp <= 0 or rawDamage <= 0 then
		return 0, false
	end

	local dmg = rawDamage
	local debuffs = enemy.debuffs
	local damageType = ctx.damageType

	-- Physical amplified by Wounded
	if damageType == "Physical" and debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0 then
		dmg *= (1 + debuffs.woundedStacks * GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK)
	end

	-- All damage types amplified by Acid
	if debuffs.acidStacks > 0 and debuffs.acidTimer > 0 then
		dmg *= (1 + debuffs.acidStacks * GameConfig.ACID_ALL_AMP_PER_STACK)
	end

	-- All damage types amplified by Contract Mark (R3_Fixer Lv 6+)
	if debuffs.contractTimer > 0 and debuffs.contractDamageAmp > 0 then
		dmg *= (1 + debuffs.contractDamageAmp)
	end

	-- Boss damage multiplier
	local bossMult = if ctx.bossDamageMult ~= nil then ctx.bossDamageMult else 1.0
	if enemy.isBoss and bossMult ~= 1.0 then
		dmg *= bossMult
	end

	-- Crit roll (applies to Physical, EMP, and Elemental including DoTs/bursts)
	local critChance = if ctx.critChance ~= nil then ctx.critChance else 0
	local critMult = if ctx.critMult ~= nil then ctx.critMult else 1.5
	local isCrit = false
	if critChance > 0 and MatchUtil.sampleRandom01(ctx.rng) < critChance then
		isCrit = true
		dmg *= critMult
	end

	-- Shield absorption (EMP deals empShieldMult to shields; Physical/Elemental deal 1x — zero hard immunities)
	local wasAlive = enemy.hp > 0
	local appliedDamage = 0
	local shieldPart = 0
	if enemy.shield > 0 then
		enemy.shieldRegenDelay = GameConfig.OVERCHARGE_SHIELD_REGEN_DELAY
		local empMult = if ctx.empShieldMult ~= nil
			then ctx.empShieldMult
			else GameConfig.EMP_SHIELD_BONUS_DEFAULT
		local shieldMult = if damageType == "EMP" then math.max(1.0, empMult) else 1.0
		local shieldDamage = dmg * shieldMult
		if shieldDamage <= enemy.shield then
			enemy.shield = math.max(0, enemy.shield - shieldDamage)
			appliedDamage = shieldDamage
			shieldPart = shieldDamage
		else
			local absorbed = enemy.shield
			local remainingBase = (shieldDamage - absorbed) / shieldMult
			enemy.shield = 0
			enemy.hp = math.max(0, enemy.hp - remainingBase)
			appliedDamage = absorbed + remainingBase
			shieldPart = absorbed
		end
	else
		enemy.hp = math.max(0, enemy.hp - dmg)
		appliedDamage = dmg
	end

	local killedHere = wasAlive and enemy.hp <= 0
	if ctx.sourceId ~= nil then
		CombatTelemetry.recordDamage(
			state.telemetry,
			ctx.sourceId,
			appliedDamage,
			shieldPart,
			enemy.isBoss or enemy.isBounty == true,
			killedHere
		)
	end

	-- R3_Fixer Contract Mark Boss HP-threshold Dice payout (every 25% Max HP lost while marked)
	local isHighValue = enemy.isBoss or enemy.isElite == true
	if enemy.isBoss and debuffs.contractTimer > 0 and enemy.maxHp > 0 then
		local hpRatio = enemy.hp / enemy.maxHp
		while
			debuffs.contractNextHpThreshold >= 0.24
			and hpRatio <= debuffs.contractNextHpThreshold
		do
			awardContractPayout(state, debuffs, true)
			debuffs.contractNextHpThreshold -= GameConfig.CONTRACT_MARK_HP_STEP
		end
	end

	-- Heavy Physical early Freeze break -> amplified Shatter + drop back to baseline Chill
	if ctx.breaksFreeze == true and enemy.hp > 0 and debuffs.freezeTimer > 0 then
		local shatterReq: FreezeShatterRequest
		local existingReq = scratchEarlyShatterReq
		if existingReq == nil then
			shatterReq = {
				state = state,
				enemy = enemy,
				damageMultiplier = GameConfig.EARLY_SHATTER_MULT,
				result = result,
				rng = ctx.rng,
				sourceId = ctx.sourceId or debuffs.freezeSourceId,
				enemyX = ctx.enemyX,
				enemyZ = ctx.enemyZ,
				enemyPosCount = ctx.enemyPosCount,
				enemyIdx = ctx.enemyIdx,
			}
			scratchEarlyShatterReq = shatterReq
		else
			shatterReq = existingReq
			shatterReq.state = state
			shatterReq.enemy = enemy
			shatterReq.damageMultiplier = GameConfig.EARLY_SHATTER_MULT
			shatterReq.result = result
			shatterReq.rng = ctx.rng
			shatterReq.sourceId = ctx.sourceId or debuffs.freezeSourceId
			shatterReq.enemyX = ctx.enemyX
			shatterReq.enemyZ = ctx.enemyZ
			shatterReq.enemyPosCount = ctx.enemyPosCount
			shatterReq.enemyIdx = ctx.enemyIdx
		end
		local shatterDmg = DamageResolver.resolveFreezeShatter(shatterReq)
		appliedDamage += shatterDmg
		-- Inner resolveFreezeShatter -> applyDamage already handled kill/gold/Burn spread if Shatter killed enemy.
		if enemy.hp <= 0 then
			return appliedDamage, isCrit
		end
	end

	if wasAlive and enemy.hp <= 0 then
		enemy.jammerTelegraphRemaining = 0
		enemy.jammerTelegraphDuration = 0
		enemy.jammerTelegraphTiles = nil

		if debuffs.contractTimer > 0 then
			awardContractPayout(state, debuffs, isHighValue)
		end

		-- On-death Splitter (MOB_Pod / MOD_Fission Elites) spawns staggered MOB_Broodlings BEFORE Burn spread
		local splitId = enemy.onDeathSplitEnemyId
		local splitCount = enemy.onDeathSplitCount or 0
		if splitId ~= nil and splitCount > 0 then
			local splitDef = EnemyCatalog.tryGet(splitId)
			if splitDef ~= nil then
				local waveNum = math.max(1, state.wave)
				local baseHp = GameConfig.getWaveEnemyHp(waveNum)
				local baseGold = GameConfig.getEnemyKillGold(waveNum)
				local isBossSummoned = enemy.isBoss or enemy.isBossSummoned == true
				local broodGold = if isBossSummoned or splitDef.goldFactor <= 0
					then 0
					else math.max(1, math.floor(baseGold * splitDef.goldFactor))
				local splitHp = math.max(1, math.floor(baseHp * splitDef.hpFactor))
				local splitSpeed = GameConfig.ENEMY_BASE_SPEED * splitDef.speedFactor
				for k = 1, splitCount do
					local offset = (k - (splitCount + 1) * 0.5)
						* GameConfig.SPLIT_BROODLING_STAGGER_STUDS
					local dist = math.max(0, enemy.totalDistanceTraveled + offset)
					local childParams: EnemyFactory.EnemySpawnParams = {
						enemyId = splitDef.id,
						hp = splitHp,
						shield = 0,
						baseSpeed = splitSpeed,
						totalDistanceTraveled = dist,
						killGold = broodGold,
						mobCapWeight = splitDef.mobCapWeight,
						isBoss = false,
						isMiniBoss = false,
						isChapterBoss = false,
						isElite = false,
						isBossSummoned = isBossSummoned,
						bossArchetype = "None",
						secondaryBossArchetype = "None",
						disruptorCooldown = 0,
						specialization = splitDef.specialization,
					}
					EnemyModifiers.applyToEnemySpawn(
						childParams,
						state.enemyCurve,
						state.activeModifiers
					)
					EnemyFactory.spawnEnemy(state, childParams)
				end
			end
		end

		spreadBurnOnDeath(
			state,
			enemy,
			result,
			ctx.rng,
			ctx.enemyX,
			ctx.enemyZ,
			ctx.enemyPosCount,
			ctx.enemyIdx
		)
		DebuffRules.clearEnemyDebuffs(enemy.debuffs)
		state.gold += enemy.killGold

		-- Broker BountyZone bonus Gold/Dice on kill inside zone
		if #state.trackZones > 0 then
			local ex, ez = getEnemyXZ(
				enemy,
				ctx.enemyX,
				ctx.enemyZ,
				ctx.enemyPosCount,
				ctx.enemyIdx,
				state.boardLayout
			)
			for zIdx = 1, #state.trackZones do
				local zone = state.trackZones[zIdx]
				if zone.kind == "BountyZone" and zone.remaining > 0 then
					local dx = ex - zone.x
					local dz = ez - zone.z
					if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
						local bonusGold = zone.bonusGold or 0
						local bonusDice = zone.bonusDice or 0
						state.gold += bonusGold
						state.dice += bonusDice
						CombatTelemetry.recordEconomy(
							state.telemetry,
							zone.sourceId or ("Avatar_Broker" :: TelemetrySourceId),
							bonusGold,
							bonusDice
						)
						break
					end
				end
			end
		end

		table.insert(result.kills, {
			enemyId = enemy.id,
			goldAwarded = enemy.killGold,
		})

		if enemy.isMiniBoss then
			local unitId, bonusDice = ChapterLogic.grantMiniBossEnhancedPull(state, ctx.rng)
			result.miniBossRewardUnitId = unitId :: UnitId?
			result.miniBossBonusDice += bonusDice
			if unitId ~= nil then
				state.aurasDirty = true
			end
		elseif enemy.isChapterBoss then
			local defeatedChapter = enemy.bossChapter or ChapterLogic.getChapterForWave(state.wave)
			state.gold += GameConfig.CHAPTER_BOSS_KILL_GOLD_BASE * defeatedChapter
			state.dice += GameConfig.CHAPTER_BOSS_KILL_DICE_BASE
			if state.activeBossEnemyId == enemy.id then
				state.activeBossEnemyId = nil
				state.bossTimerRemaining = 0
				state.bossTimerMax = 0
			end
			result.chapterBossDefeated = defeatedChapter
			if defeatedChapter * GameConfig.CHAPTER_SIZE < GameConfig.MAX_WAVES then
				ChapterLogic.openPostBossDraft(state, defeatedChapter, ctx.rng)
			end
		end
	end

	return appliedDamage, isCrit
end

function DamageResolver.applyDotDamage(req: DotDamageRequest): (number, boolean)
	local ctx = populateDamageContext(
		scratchDotCtx,
		req.state,
		req.enemy,
		req.rawDamage,
		"Elemental",
		req.result,
		req.rng,
		req.sourceId,
		nil,
		nil,
		req.critChance,
		req.critMult,
		false,
		req.enemyX,
		req.enemyZ,
		req.enemyPosCount,
		req.enemyIdx
	)
	scratchDotCtx = ctx
	return DamageResolver.applyDamage(ctx)
end

function DamageResolver.applyUnitHit(req: UnitHitRequest): (number, boolean)
	local state = req.state
	local def = req.def
	local tileIdx = req.tileIndex
	local critChance = def.critChance + (req.critChanceBonus or 0)
	local critMult = def.critMult + (req.critMultBonus or 0)
	local bossMult = def.bossDamageMult
	if tileIdx ~= nil then
		local aura = state.tileAuras[tileIdx]
		if aura ~= nil then
			critChance += aura.critChanceBonus
			critMult += aura.critDamageBonus
			bossMult += aura.bossDamageBonus
		end
		local surge = state.tileSurges[tileIdx]
		if surge ~= nil and surge.remaining > 0 then
			if surge.critChanceBonus ~= nil then
				critChance += surge.critChanceBonus
			end
			if surge.critDamageBonus ~= nil then
				critMult += surge.critDamageBonus
			end
		end
	end
	if req.guaranteedCrit == true then
		critChance = 1.0
	else
		critChance = math.min(GameConfig.MAX_CRIT_CHANCE, math.max(0, critChance))
	end

	local sourceId: TelemetrySourceId = req.sourceId or def.id
	local ctx = populateDamageContext(
		scratchHitCtx,
		state,
		req.enemy,
		req.rawDamage,
		def.damageType,
		req.result,
		req.rng,
		sourceId,
		bossMult,
		def.empShieldMult,
		critChance,
		critMult,
		req.breaksFreeze == true,
		req.enemyX,
		req.enemyZ,
		req.enemyPosCount,
		req.enemyIdx
	)
	scratchHitCtx = ctx
	return DamageResolver.applyDamage(ctx)
end

function DamageResolver.applyUnitSplash(req: UnitSplashRequest): (number, boolean)
	local state = req.state
	local radiusSq = req.radius * req.radius
	local totalDamage = 0
	local anyCrit = false
	local enemyCount = math.min(#state.enemies, req.enemyPosCount)
	local breaksFreeze = req.breaksFreeze == true
	local sourceId: TelemetrySourceId = req.sourceId or req.def.id
	for eIdx = 1, enemyCount do
		local enemy = state.enemies[eIdx]
		if enemy.hp > 0 then
			local dx = req.enemyX[eIdx] - req.centerX
			local dz = req.enemyZ[eIdx] - req.centerZ
			if (dx * dx + dz * dz) <= radiusSq then
				local hitReq: UnitHitRequest
				local existing = scratchSplashHitReq
				if existing == nil then
					hitReq = {
						state = state,
						enemy = enemy,
						rawDamage = req.rawDamage,
						def = req.def,
						tileIndex = req.tileIndex,
						sourceId = sourceId,
						breaksFreeze = breaksFreeze,
						critChanceBonus = nil,
						critMultBonus = nil,
						guaranteedCrit = nil,
						result = req.result,
						rng = req.rng,
						enemyX = req.enemyX,
						enemyZ = req.enemyZ,
						enemyPosCount = req.enemyPosCount,
						enemyIdx = eIdx,
					}
					scratchSplashHitReq = hitReq
				else
					hitReq = existing
					hitReq.state = state
					hitReq.enemy = enemy
					hitReq.rawDamage = req.rawDamage
					hitReq.def = req.def
					hitReq.tileIndex = req.tileIndex
					hitReq.sourceId = sourceId
					hitReq.breaksFreeze = breaksFreeze
					hitReq.critChanceBonus = nil
					hitReq.critMultBonus = nil
					hitReq.guaranteedCrit = nil
					hitReq.result = req.result
					hitReq.rng = req.rng
					hitReq.enemyX = req.enemyX
					hitReq.enemyZ = req.enemyZ
					hitReq.enemyPosCount = req.enemyPosCount
					hitReq.enemyIdx = eIdx
				end
				local applied, isCrit = DamageResolver.applyUnitHit(hitReq)
				totalDamage += applied
				if isCrit then
					anyCrit = true
				end
			end
		end
	end
	return totalDamage, anyCrit
end

return table.freeze(DamageResolver)
