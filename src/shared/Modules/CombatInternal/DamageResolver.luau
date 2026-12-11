--!strict
-- Pure internal damage resolution: Wounded/Acid amps, crits, Shield absorption/spill,
-- Freeze Shatter breaks, Burn spread on death, BountyZone payouts, and Boss death hooks.

local ChapterLogic = require("../ChapterLogic")
local GameConfig = require("../GameConfig")
local DebuffRules = require("../MatchInternal/DebuffRules")
local MatchUtil = require("../MatchInternal/MatchUtil")
local MatchTypes = require("../MatchTypes")
local TrackGeometry = require("../TrackGeometry")

type CombatStepResult = MatchTypes.CombatStepResult
type DamageType = MatchTypes.DamageType
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type UnitDefinition = MatchTypes.UnitDefinition
type UnitId = MatchTypes.UnitId

export type DamageContext = {
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	damageType: DamageType,
	result: CombatStepResult,
	rng: RngFn?,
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
	breaksFreeze: boolean?,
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
	result: CombatStepResult,
	rng: RngFn?,
}

local DamageResolver = {}

local scratchHitCtx: DamageContext? = nil
local scratchDotCtx: DamageContext? = nil
local scratchShatterCtx: DamageContext? = nil
local scratchEarlyShatterReq: FreezeShatterRequest? = nil
local scratchSplashHitReq: UnitHitRequest? = nil

local function populateDamageContext(
	existing: DamageContext?,
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	damageType: DamageType,
	result: CombatStepResult,
	rng: RngFn?,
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
	enemyIdx: number?
): (number, number)
	if enemyX ~= nil and enemyZ ~= nil and enemyIdx ~= nil and enemyIdx >= 1 then
		local count = if enemyPosCount ~= nil then enemyPosCount else #enemyX
		if enemyIdx <= count then
			return enemyX[enemyIdx], enemyZ[enemyIdx]
		end
	end
	return TrackGeometry.sampleTrackXZ(enemy.totalDistanceTraveled)
end

local function spreadBurnOnDeath(
	state: MatchState,
	dyingEnemy: EnemyState,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number?,
	dyingIdx: number?
): ()
	local debuffs = dyingEnemy.debuffs
	if debuffs.burnDps <= 0 or debuffs.burnTimer <= 0 then
		return
	end
	local originX, originZ = getEnemyXZ(dyingEnemy, enemyX, enemyZ, enemyPosCount, dyingIdx)
	local radiusSq = GameConfig.BURN_SPREAD_RADIUS * GameConfig.BURN_SPREAD_RADIUS

	for i = 1, #state.enemies do
		local other = state.enemies[i]
		if other ~= dyingEnemy and other.hp > 0 then
			local ox, oz = getEnemyXZ(other, enemyX, enemyZ, enemyPosCount, i)
			local dx = ox - originX
			local dz = oz - originZ
			if (dx * dx + dz * dz) <= radiusSq then
				DebuffRules.applyBurn(
					other,
					debuffs.burnDps,
					debuffs.burnTimer,
					debuffs.burnCritChance,
					debuffs.burnCritMult
				)
			end
		end
	end
end

function DamageResolver.resolveFreezeShatter(req: FreezeShatterRequest): number
	local enemy = req.enemy
	local debuffs = enemy.debuffs
	local shatterBase = if debuffs.freezeShatterDamage > 0
		then debuffs.freezeShatterDamage
		else GameConfig.SHATTER_BASE_DAMAGE
	local critChance = debuffs.freezeCritChance
	local critMult = debuffs.freezeCritMult
	debuffs.freezeTimer = 0
	debuffs.freezeShatterDamage = 0
	debuffs.freezeCritChance = 0
	debuffs.freezeCritMult = 1.5

	local ctx = populateDamageContext(
		scratchShatterCtx,
		req.state,
		enemy,
		shatterBase * req.damageMultiplier,
		"Elemental",
		req.result,
		req.rng,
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
		debuffs.chillSlow = GameConfig.POST_SHATTER_CHILL_SLOW
		debuffs.chillTimer = math.max(debuffs.chillTimer, GameConfig.POST_SHATTER_CHILL_DURATION)
		debuffs.chillStacks = 0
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
	if enemy.shield > 0 then
		local empMult = if ctx.empShieldMult ~= nil
			then ctx.empShieldMult
			else GameConfig.EMP_SHIELD_BONUS_DEFAULT
		local shieldMult = if damageType == "EMP" then math.max(1.0, empMult) else 1.0
		local shieldDamage = dmg * shieldMult
		if shieldDamage <= enemy.shield then
			enemy.shield = math.max(0, enemy.shield - shieldDamage)
			appliedDamage = shieldDamage
		else
			local absorbed = enemy.shield
			local remainingBase = (shieldDamage - absorbed) / shieldMult
			enemy.shield = 0
			enemy.hp = math.max(0, enemy.hp - remainingBase)
			appliedDamage = absorbed + remainingBase
		end
	else
		enemy.hp = math.max(0, enemy.hp - dmg)
		appliedDamage = dmg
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
		spreadBurnOnDeath(state, enemy, ctx.enemyX, ctx.enemyZ, ctx.enemyPosCount, ctx.enemyIdx)
		DebuffRules.clearEnemyDebuffs(enemy.debuffs)
		state.gold += enemy.killGold

		-- Broker BountyZone bonus Gold/Dice on kill inside zone
		if #state.trackZones > 0 then
			local ex, ez =
				getEnemyXZ(enemy, ctx.enemyX, ctx.enemyZ, ctx.enemyPosCount, ctx.enemyIdx)
			for zIdx = 1, #state.trackZones do
				local zone = state.trackZones[zIdx]
				if zone.kind == "BountyZone" and zone.remaining > 0 then
					local dx = ex - zone.x
					local dz = ez - zone.z
					if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
						state.gold += zone.bonusGold or 0
						state.dice += zone.bonusDice or 0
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
	local critChance = def.critChance
	local critMult = def.critMult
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
	critChance = math.min(GameConfig.MAX_CRIT_CHANCE, math.max(0, critChance))

	local ctx = populateDamageContext(
		scratchHitCtx,
		state,
		req.enemy,
		req.rawDamage,
		def.damageType,
		req.result,
		req.rng,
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
						breaksFreeze = false,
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
					hitReq.breaksFreeze = false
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
