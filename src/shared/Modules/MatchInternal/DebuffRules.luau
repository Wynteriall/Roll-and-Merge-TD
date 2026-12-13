--!strict
-- Pure internal debuff creation, Boss CC diminishing returns, bitmask encoding, and debuff helpers.

local GameConfig = require("../GameConfig")
local MatchTypes = require("../MatchTypes")

type EnemyDebuffState = MatchTypes.EnemyDebuffState
type EnemyState = MatchTypes.EnemyState
type TelemetrySourceId = MatchTypes.TelemetrySourceId

local DebuffRules = {}

function DebuffRules.createEnemyDebuffs(): EnemyDebuffState
	return {
		woundedStacks = 0,
		woundedTimer = 0,
		woundedMaxCap = 0,
		chillSlow = 0,
		chillStacks = 0,
		chillTimer = 0,
		hasExternalChill = false,
		freezeTimer = 0,
		freezeShatterDamage = 0,
		freezeCritChance = 0,
		freezeCritMult = 1.5,
		freezeShatterRadius = 0,
		freezeShatterChillSlow = 0,
		freezeShatterBossPctHp = 0,
		freezeSourceId = nil,
		acidStacks = 0,
		acidDps = 0,
		acidCritChance = 0,
		acidCritMult = 1.5,
		acidTimer = 0,
		acidSourceId = nil,
		burnDps = 0,
		burnCritChance = 0,
		burnCritMult = 1.5,
		burnTimer = 0,
		burnPopDamage = 0,
		burnPopRadius = 0,
		burnPopRefresh = 0,
		napalmDeathLevel = 0,
		napalmDeathDamage = 0,
		burnSourceId = nil,
		contractTimer = 0,
		contractDamageAmp = 0,
		contractSourceLevel = 0,
		contractNextHpThreshold = 0,
		contractSourceTileIdx = 0,
		shieldRegenBlockTimer = 0,
		stunTimer = 0,
		rootTimer = 0,
		hardCcDrCount = 0,
		rootDrCount = 0,
	}
end

function DebuffRules.clearEnemyDebuffs(debuffs: EnemyDebuffState): ()
	debuffs.woundedStacks = 0
	debuffs.woundedTimer = 0
	debuffs.woundedMaxCap = 0
	debuffs.chillSlow = 0
	debuffs.chillStacks = 0
	debuffs.chillTimer = 0
	debuffs.hasExternalChill = false
	debuffs.freezeTimer = 0
	debuffs.freezeShatterDamage = 0
	debuffs.freezeCritChance = 0
	debuffs.freezeCritMult = 1.5
	debuffs.freezeShatterRadius = 0
	debuffs.freezeShatterChillSlow = 0
	debuffs.freezeShatterBossPctHp = 0
	debuffs.freezeSourceId = nil
	debuffs.acidStacks = 0
	debuffs.acidDps = 0
	debuffs.acidCritChance = 0
	debuffs.acidCritMult = 1.5
	debuffs.acidTimer = 0
	debuffs.acidSourceId = nil
	debuffs.burnDps = 0
	debuffs.burnCritChance = 0
	debuffs.burnCritMult = 1.5
	debuffs.burnTimer = 0
	debuffs.burnPopDamage = 0
	debuffs.burnPopRadius = 0
	debuffs.burnPopRefresh = 0
	debuffs.napalmDeathLevel = 0
	debuffs.napalmDeathDamage = 0
	debuffs.burnSourceId = nil
	debuffs.contractTimer = 0
	debuffs.contractDamageAmp = 0
	debuffs.contractSourceLevel = 0
	debuffs.contractNextHpThreshold = 0
	debuffs.contractSourceTileIdx = 0
	debuffs.shieldRegenBlockTimer = 0
	debuffs.stunTimer = 0
	debuffs.rootTimer = 0
end

function DebuffRules.getBossControlMultiplier(isBoss: boolean, drCount: number): number
	if not isBoss then
		return 1.0
	end
	local idx = math.max(1, math.floor(drCount) + 1)
	local step = GameConfig.BOSS_CC_DR_STEPS[idx]
	if step ~= nil then
		return step
	end
	return GameConfig.BOSS_CC_DR_MIN
end

function DebuffRules.computeDebuffMask(debuffs: EnemyDebuffState): number
	local flags = MatchTypes.DebuffFlags
	local mask = 0
	if debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0 then
		mask += flags.WOUNDED
	end
	if debuffs.acidStacks > 0 and debuffs.acidTimer > 0 then
		mask += flags.ACID
	end
	if debuffs.burnDps > 0 and debuffs.burnTimer > 0 then
		mask += flags.BURN
	end
	if debuffs.chillSlow > 0 and debuffs.chillTimer > 0 then
		mask += flags.CHILL
	end
	if debuffs.freezeTimer > 0 then
		mask += flags.FREEZE
	end
	if debuffs.stunTimer > 0 then
		mask += flags.STUN
	end
	if debuffs.rootTimer > 0 then
		mask += flags.ROOT
	end
	return mask
end

function DebuffRules.isControlled(debuffs: EnemyDebuffState): boolean
	return debuffs.chillTimer > 0
		or debuffs.freezeTimer > 0
		or debuffs.stunTimer > 0
		or debuffs.rootTimer > 0
end

function DebuffRules.countDistinctDebuffs(debuffs: EnemyDebuffState): number
	local count = 0
	if debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0 then
		count += 1
	end
	if debuffs.acidStacks > 0 and debuffs.acidTimer > 0 then
		count += 1
	end
	if debuffs.burnDps > 0 and debuffs.burnTimer > 0 then
		count += 1
	end
	if (debuffs.chillSlow > 0 and debuffs.chillTimer > 0) or debuffs.freezeTimer > 0 then
		count += 1
	end
	if debuffs.stunTimer > 0 then
		count += 1
	end
	if debuffs.rootTimer > 0 then
		count += 1
	end
	return count
end

function DebuffRules.applyWounded(
	enemy: EnemyState,
	duration: number,
	stacks: number?,
	maxStacksOverride: number?
): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	local addStacks = if stacks ~= nil then math.max(1, math.floor(stacks)) else 1
	local debuffs = enemy.debuffs
	if maxStacksOverride ~= nil and maxStacksOverride > debuffs.woundedMaxCap then
		debuffs.woundedMaxCap = math.floor(maxStacksOverride)
	end
	local cap = math.max(GameConfig.WOUNDED_MAX_STACKS, debuffs.woundedMaxCap)
	if debuffs.woundedStacks < cap then
		debuffs.woundedStacks = math.min(cap, debuffs.woundedStacks + addStacks)
	end
	debuffs.woundedTimer = math.max(debuffs.woundedTimer, duration)
end

function DebuffRules.applyAcid(
	enemy: EnemyState,
	duration: number,
	dps: number?,
	stacks: number?,
	critChance: number?,
	critMult: number?,
	sourceId: TelemetrySourceId?
): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	local addStacks = if stacks ~= nil then math.max(1, math.floor(stacks)) else 1
	local appliedDps = if dps ~= nil then math.max(0, dps) else GameConfig.ACID_BASE_DPS
	local debuffs = enemy.debuffs
	debuffs.acidStacks = math.min(GameConfig.ACID_MAX_STACKS, debuffs.acidStacks + addStacks)
	if appliedDps >= debuffs.acidDps then
		debuffs.acidDps = appliedDps
		if sourceId ~= nil then
			debuffs.acidSourceId = sourceId
		end
	elseif sourceId ~= nil and debuffs.acidSourceId == nil then
		debuffs.acidSourceId = sourceId
	end
	if critChance ~= nil and critChance > debuffs.acidCritChance then
		debuffs.acidCritChance = critChance
	end
	if critMult ~= nil and critMult > debuffs.acidCritMult then
		debuffs.acidCritMult = critMult
	end
	debuffs.acidTimer = math.max(debuffs.acidTimer, duration)
end

function DebuffRules.applyBurn(
	enemy: EnemyState,
	dps: number,
	duration: number,
	critChance: number?,
	critMult: number?,
	popDamage: number?,
	popRadius: number?,
	napalmLevel: number?,
	napalmDamage: number?,
	popRefresh: number?,
	sourceId: TelemetrySourceId?
): ()
	if enemy.hp <= 0 or duration <= 0 or dps <= 0 then
		return
	end
	local debuffs = enemy.debuffs
	if dps >= debuffs.burnDps then
		debuffs.burnDps = dps
		if sourceId ~= nil then
			debuffs.burnSourceId = sourceId
		end
	elseif sourceId ~= nil and debuffs.burnSourceId == nil then
		debuffs.burnSourceId = sourceId
	end
	debuffs.burnTimer = math.max(debuffs.burnTimer, duration)
	if critChance ~= nil and critChance > debuffs.burnCritChance then
		debuffs.burnCritChance = critChance
	end
	if critMult ~= nil and critMult > debuffs.burnCritMult then
		debuffs.burnCritMult = critMult
	end
	if popDamage ~= nil and popDamage > debuffs.burnPopDamage then
		debuffs.burnPopDamage = popDamage
	end
	if popRadius ~= nil and popRadius > debuffs.burnPopRadius then
		debuffs.burnPopRadius = popRadius
	end
	if popRefresh ~= nil and popRefresh > debuffs.burnPopRefresh then
		debuffs.burnPopRefresh = popRefresh
	end
	if napalmLevel ~= nil and napalmLevel > debuffs.napalmDeathLevel then
		debuffs.napalmDeathLevel = napalmLevel
	end
	if napalmDamage ~= nil and napalmDamage > debuffs.napalmDeathDamage then
		debuffs.napalmDeathDamage = napalmDamage
	end
end

local function applyFreezeMetadata(
	debuffs: EnemyDebuffState,
	shatterDamage: number?,
	shatterCritChance: number?,
	shatterCritMult: number?,
	shatterRadius: number?,
	shatterChillSlow: number?,
	shatterBossPctHp: number?,
	sourceId: TelemetrySourceId?
): ()
	local nextShatter = if shatterDamage ~= nil
		then shatterDamage
		else GameConfig.SHATTER_BASE_DAMAGE
	if nextShatter >= debuffs.freezeShatterDamage then
		debuffs.freezeShatterDamage = nextShatter
		if sourceId ~= nil then
			debuffs.freezeSourceId = sourceId
		end
	elseif sourceId ~= nil and debuffs.freezeSourceId == nil then
		debuffs.freezeSourceId = sourceId
	end
	if shatterCritChance ~= nil and shatterCritChance > debuffs.freezeCritChance then
		debuffs.freezeCritChance = shatterCritChance
	end
	if shatterCritMult ~= nil and shatterCritMult > debuffs.freezeCritMult then
		debuffs.freezeCritMult = shatterCritMult
	end
	if shatterRadius ~= nil and shatterRadius > debuffs.freezeShatterRadius then
		debuffs.freezeShatterRadius = shatterRadius
	end
	if shatterChillSlow ~= nil and shatterChillSlow > debuffs.freezeShatterChillSlow then
		debuffs.freezeShatterChillSlow = shatterChillSlow
	end
	if shatterBossPctHp ~= nil and shatterBossPctHp > debuffs.freezeShatterBossPctHp then
		debuffs.freezeShatterBossPctHp = shatterBossPctHp
	end
end

function DebuffRules.applyChill(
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
	isExternalChill: boolean?,
	sourceId: TelemetrySourceId?
): boolean
	if enemy.hp <= 0 or duration <= 0 then
		return false
	end
	local debuffs = enemy.debuffs
	if debuffs.chillTimer <= 0 or slowPercent > debuffs.chillSlow then
		debuffs.chillSlow = slowPercent
		debuffs.chillTimer = duration
	elseif slowPercent == debuffs.chillSlow then
		debuffs.chillTimer = math.max(debuffs.chillTimer, duration)
	end
	if isExternalChill == true then
		debuffs.hasExternalChill = true
	end

	local addStacks = if chillStacks ~= nil then math.max(0, math.floor(chillStacks)) else 0
	if addStacks > 0 and debuffs.freezeTimer <= 0 then
		debuffs.chillStacks += addStacks
		if debuffs.chillStacks >= GameConfig.CHILL_FREEZE_THRESHOLD then
			debuffs.chillStacks = 0
			debuffs.hasExternalChill = false
			local mult = DebuffRules.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
			if enemy.isBoss then
				debuffs.hardCcDrCount += 1
			end
			debuffs.freezeTimer = math.max(debuffs.freezeTimer, GameConfig.FREEZE_DURATION * mult)
			applyFreezeMetadata(
				debuffs,
				shatterDamage,
				shatterCritChance,
				shatterCritMult,
				shatterRadius,
				shatterChillSlow,
				shatterBossPctHp,
				sourceId
			)
			return true
		end
	end
	return false
end

function DebuffRules.applyFreeze(
	enemy: EnemyState,
	duration: number,
	shatterDamage: number?,
	shatterCritChance: number?,
	shatterCritMult: number?,
	shatterRadius: number?,
	shatterChillSlow: number?,
	shatterBossPctHp: number?,
	sourceId: TelemetrySourceId?
): number
	if enemy.hp <= 0 or duration <= 0 then
		return 0
	end
	local debuffs = enemy.debuffs
	local mult = DebuffRules.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
	if enemy.isBoss then
		debuffs.hardCcDrCount += 1
	end
	local effective = duration * mult
	debuffs.freezeTimer = math.max(debuffs.freezeTimer, effective)
	debuffs.chillStacks = 0
	debuffs.hasExternalChill = false
	if debuffs.chillTimer <= 0 or 0.35 > debuffs.chillSlow then
		debuffs.chillSlow = math.max(debuffs.chillSlow, 0.35)
		debuffs.chillTimer = math.max(debuffs.chillTimer, 3.5)
	end
	applyFreezeMetadata(
		debuffs,
		shatterDamage,
		shatterCritChance,
		shatterCritMult,
		shatterRadius,
		shatterChillSlow,
		shatterBossPctHp,
		sourceId
	)
	return effective
end

function DebuffRules.applyContractMark(
	enemy: EnemyState,
	duration: number,
	damageAmp: number,
	sourceLevel: number,
	sourceTileIdx: number
): boolean
	if enemy.hp <= 0 or duration <= 0 then
		return false
	end
	local debuffs = enemy.debuffs
	local wasMarked = debuffs.contractTimer > 0
	debuffs.contractTimer = math.max(debuffs.contractTimer, duration)
	debuffs.contractDamageAmp = math.max(debuffs.contractDamageAmp, damageAmp)
	debuffs.contractSourceLevel = math.max(debuffs.contractSourceLevel, sourceLevel)
	debuffs.contractSourceTileIdx = sourceTileIdx

	if not wasMarked then
		local step = GameConfig.CONTRACT_MARK_HP_STEP
		local hpRatio = if enemy.maxHp > 0 then (enemy.hp / enemy.maxHp) else 0
		local nextStep = math.floor((hpRatio - 1e-6) / step) * step
		if nextStep < step - 1e-6 then
			nextStep = 0
		end
		debuffs.contractNextHpThreshold = nextStep
		return true
	end

	return false
end

function DebuffRules.applyShieldRegenBlock(enemy: EnemyState, duration: number): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	enemy.debuffs.shieldRegenBlockTimer = math.max(enemy.debuffs.shieldRegenBlockTimer, duration)
end

function DebuffRules.applyStun(enemy: EnemyState, duration: number): number
	if enemy.hp <= 0 or duration <= 0 then
		return 0
	end
	local debuffs = enemy.debuffs
	local mult = DebuffRules.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
	if enemy.isBoss then
		debuffs.hardCcDrCount += 1
	end
	local effective = duration * mult
	debuffs.stunTimer = math.max(debuffs.stunTimer, effective)
	return effective
end

function DebuffRules.applyRoot(enemy: EnemyState, duration: number): number
	if enemy.hp <= 0 or duration <= 0 then
		return 0
	end
	local debuffs = enemy.debuffs
	local mult = DebuffRules.getBossControlMultiplier(enemy.isBoss, debuffs.rootDrCount)
	if enemy.isBoss then
		debuffs.rootDrCount += 1
	end
	local effective = duration * mult
	debuffs.rootTimer = math.max(debuffs.rootTimer, effective)
	return effective
end

return table.freeze(DebuffRules)
