--!strict
-- Pure internal debuff creation, Boss CC diminishing returns, bitmask encoding, and debuff helpers.

local GameConfig = require("../GameConfig")
local MatchTypes = require("../MatchTypes")

type EnemyDebuffState = MatchTypes.EnemyDebuffState
type EnemyState = MatchTypes.EnemyState

local DebuffRules = {}

function DebuffRules.createEnemyDebuffs(): EnemyDebuffState
	return {
		woundedStacks = 0,
		woundedTimer = 0,
		chillSlow = 0,
		chillStacks = 0,
		chillTimer = 0,
		freezeTimer = 0,
		freezeShatterDamage = 0,
		freezeCritChance = 0,
		freezeCritMult = 1.5,
		acidStacks = 0,
		acidDps = 0,
		acidCritChance = 0,
		acidCritMult = 1.5,
		acidTimer = 0,
		burnDps = 0,
		burnCritChance = 0,
		burnCritMult = 1.5,
		burnTimer = 0,
		stunTimer = 0,
		rootTimer = 0,
		hardCcDrCount = 0,
		rootDrCount = 0,
	}
end

function DebuffRules.clearEnemyDebuffs(debuffs: EnemyDebuffState): ()
	debuffs.woundedStacks = 0
	debuffs.woundedTimer = 0
	debuffs.chillSlow = 0
	debuffs.chillStacks = 0
	debuffs.chillTimer = 0
	debuffs.freezeTimer = 0
	debuffs.freezeShatterDamage = 0
	debuffs.freezeCritChance = 0
	debuffs.freezeCritMult = 1.5
	debuffs.acidStacks = 0
	debuffs.acidDps = 0
	debuffs.acidCritChance = 0
	debuffs.acidCritMult = 1.5
	debuffs.acidTimer = 0
	debuffs.burnDps = 0
	debuffs.burnCritChance = 0
	debuffs.burnCritMult = 1.5
	debuffs.burnTimer = 0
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

function DebuffRules.applyWounded(enemy: EnemyState, duration: number, stacks: number?): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	local addStacks = if stacks ~= nil then math.max(1, math.floor(stacks)) else 1
	local debuffs = enemy.debuffs
	debuffs.woundedStacks =
		math.min(GameConfig.WOUNDED_MAX_STACKS, debuffs.woundedStacks + addStacks)
	debuffs.woundedTimer = math.max(debuffs.woundedTimer, duration)
end

function DebuffRules.applyAcid(
	enemy: EnemyState,
	duration: number,
	dps: number?,
	stacks: number?,
	critChance: number?,
	critMult: number?
): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	local addStacks = if stacks ~= nil then math.max(1, math.floor(stacks)) else 1
	local appliedDps = if dps ~= nil then math.max(0, dps) else GameConfig.ACID_BASE_DPS
	local debuffs = enemy.debuffs
	debuffs.acidStacks = math.min(GameConfig.ACID_MAX_STACKS, debuffs.acidStacks + addStacks)
	debuffs.acidDps = math.max(debuffs.acidDps, appliedDps)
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
	critMult: number?
): ()
	if enemy.hp <= 0 or duration <= 0 or dps <= 0 then
		return
	end
	local debuffs = enemy.debuffs
	if dps >= debuffs.burnDps then
		debuffs.burnDps = dps
	end
	debuffs.burnTimer = math.max(debuffs.burnTimer, duration)
	if critChance ~= nil and critChance > debuffs.burnCritChance then
		debuffs.burnCritChance = critChance
	end
	if critMult ~= nil and critMult > debuffs.burnCritMult then
		debuffs.burnCritMult = critMult
	end
end

function DebuffRules.applyChill(
	enemy: EnemyState,
	slowPercent: number,
	duration: number,
	chillStacks: number?,
	shatterDamage: number?,
	shatterCritChance: number?,
	shatterCritMult: number?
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

	local addStacks = if chillStacks ~= nil then math.max(0, math.floor(chillStacks)) else 0
	if addStacks > 0 and debuffs.freezeTimer <= 0 then
		debuffs.chillStacks += addStacks
		if debuffs.chillStacks >= GameConfig.CHILL_FREEZE_THRESHOLD then
			debuffs.chillStacks = 0
			local mult = DebuffRules.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
			if enemy.isBoss then
				debuffs.hardCcDrCount += 1
			end
			debuffs.freezeTimer = math.max(debuffs.freezeTimer, GameConfig.FREEZE_DURATION * mult)
			debuffs.freezeShatterDamage = math.max(
				debuffs.freezeShatterDamage,
				if shatterDamage ~= nil then shatterDamage else GameConfig.SHATTER_BASE_DAMAGE
			)
			if shatterCritChance ~= nil and shatterCritChance > debuffs.freezeCritChance then
				debuffs.freezeCritChance = shatterCritChance
			end
			if shatterCritMult ~= nil and shatterCritMult > debuffs.freezeCritMult then
				debuffs.freezeCritMult = shatterCritMult
			end
			return true
		end
	end
	return false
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
