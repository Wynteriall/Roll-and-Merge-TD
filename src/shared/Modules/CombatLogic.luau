--!strict
-- Pure deterministic 3-damage-type combat engine, wave spawner, Tech Skills,
-- debuff/aura simulation, and 10s Mob Cap overflow loss logic.

local AvatarClassLogic = require("./AvatarClassLogic")
local BountyMissionLogic = require("./BountyMissionLogic")
local ChapterLogic = require("./ChapterLogic")
local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")

type MatchState = MatchTypes.MatchState
type EnemyState = MatchTypes.EnemyState
type EnemyDebuffState = MatchTypes.EnemyDebuffState
type UnitDefinition = MatchTypes.UnitDefinition
type ShotEvent = MatchTypes.ShotEvent
type KillEvent = MatchTypes.KillEvent
type GoldProcEvent = MatchTypes.GoldProcEvent
type CombatStepResult = MatchTypes.CombatStepResult
type TargetingMode = MatchTypes.TargetingMode
type UnitId = MatchTypes.UnitId
type RngFn = MatchTypes.RngFn

export type TypedDamageOptions = {
	bossDamageMult: number?,
	empShieldMult: number?,
	critChance: number?,
	critMult: number?,
	breaksFreeze: boolean?,
}

local CombatLogic = {}

local function sampleRandom01(rng: RngFn?): number
	local value = if rng ~= nil then rng() else math.random()
	if value < 0 then
		return 0
	end
	if value >= 1 then
		return 0.999999999
	end
	return value
end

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

function CombatLogic.createEnemyDebuffs(): EnemyDebuffState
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

function CombatLogic.clearEnemyDebuffs(debuffs: EnemyDebuffState): ()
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

function CombatLogic.getBossControlMultiplier(isBoss: boolean, drCount: number): number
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

function CombatLogic.computeDebuffMask(debuffs: EnemyDebuffState): number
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

local function zeroAuraStats(stats: MatchTypes.TileAuraStats): ()
	stats.attackBonus = 0
	stats.attackSpeedBonus = 0
	stats.critChanceBonus = 0
	stats.critDamageBonus = 0
	stats.energyRechargeBonus = 0
	stats.rangeBonus = 0
	stats.bossDamageBonus = 0
	stats.procRateBonus = 0
end

function CombatLogic.recomputeBoardAuras(state: MatchState): ()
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
				procRateBonus = 0,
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

function CombatLogic.getTileAuraStats(
	state: MatchState,
	tileIndex: number
): MatchTypes.TileAuraStats
	if state.aurasDirty or state.tileAuras[tileIndex] == nil then
		CombatLogic.recomputeBoardAuras(state)
	end
	return state.tileAuras[tileIndex]
end

function CombatLogic.getTileAttackSpeedMultiplier(state: MatchState, tileIndex: number): number
	local aura = CombatLogic.getTileAuraStats(state, tileIndex)
	local bonus = aura.attackSpeedBonus

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		bonus += surge.attackSpeedBonus
	end

	bonus = math.min(bonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
	return 1 + bonus
end

function CombatLogic.getTileEnergyRechargeMultiplier(state: MatchState, tileIndex: number): number
	local aura = CombatLogic.getTileAuraStats(state, tileIndex)
	local bonus = aura.energyRechargeBonus

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 and surge.energyRechargeBonus ~= nil then
		bonus += surge.energyRechargeBonus
	end

	bonus = math.min(bonus, GameConfig.MAX_ENERGY_RECHARGE_BONUS)
	return math.max(0.1, 1 + bonus)
end

function CombatLogic.applyEnergyDrain(state: MatchState, tileIndex: number, amount: number): boolean
	if amount <= 0 then
		return false
	end
	local tile = state.tiles[tileIndex]
	if tile == nil or tile.count <= 0 then
		return false
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	if def.energyCost <= 0 then
		return false
	end
	for i = 1, tile.count do
		local unitInst = tile.units[i]
		if unitInst ~= nil then
			unitInst.energy = math.max(0, unitInst.energy - amount)
		end
	end
	return true
end

function CombatLogic.applyTileSilence(
	state: MatchState,
	tileIndex: number,
	duration: number
): boolean
	if duration <= 0 then
		return false
	end
	local tile = state.tiles[tileIndex]
	if tile == nil or tile.count <= 0 then
		return false
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	if def.energyCost <= 0 then
		return false
	end
	local existing = state.tileSilences[tileIndex] or 0
	state.tileSilences[tileIndex] = math.max(existing, duration)
	return true
end

function CombatLogic.selectTargetsForShape(
	state: MatchState,
	enemyX: { number },
	enemyZ: { number },
	tileX: number,
	tileZ: number,
	primaryIdx: number,
	def: UnitDefinition,
	effectiveRangeOverride: number?
): { number }
	local enemies = state.enemies
	local enemyCount = #enemies
	if primaryIdx < 1 or primaryIdx > enemyCount or enemies[primaryIdx].hp <= 0 then
		return {}
	end
	local effectiveRange = if effectiveRangeOverride ~= nil
		then effectiveRangeOverride
		else def.range

	local shape = def.shape
	if shape == "Single" then
		return { primaryIdx }
	end

	if shape == "Splash" then
		local cx = enemyX[primaryIdx]
		local cz = enemyZ[primaryIdx]
		local radius = def.splashRadius
		local radiusSq = radius * radius
		local hits: { number } = {}
		for eIdx = 1, enemyCount do
			if enemies[eIdx].hp > 0 then
				local dx = enemyX[eIdx] - cx
				local dz = enemyZ[eIdx] - cz
				if (dx * dx + dz * dz) <= radiusSq then
					table.insert(hits, eIdx)
				end
			end
		end
		return hits
	end

	if shape == "Line" then
		local dxLine = enemyX[primaryIdx] - tileX
		local dzLine = enemyZ[primaryIdx] - tileZ
		local len = math.sqrt(dxLine * dxLine + dzLine * dzLine)
		if len < 1e-5 then
			return { primaryIdx }
		end
		local dirX = dxLine / len
		local dirZ = dzLine / len
		local maxLen = math.max(effectiveRange, len)
		local halfWidth = (
			if def.lineWidth ~= nil then def.lineWidth else GameConfig.DEFAULT_LINE_WIDTH
		) * 0.5

		local hits: { number } = { primaryIdx }
		for eIdx = 1, enemyCount do
			if eIdx ~= primaryIdx and enemies[eIdx].hp > 0 then
				local rx = enemyX[eIdx] - tileX
				local rz = enemyZ[eIdx] - tileZ
				local proj = rx * dirX + rz * dirZ
				if proj >= 0 and proj <= maxLen then
					local perp = math.abs(rx * dirZ - rz * dirX)
					if perp <= halfWidth then
						table.insert(hits, eIdx)
					end
				end
			end
		end
		return hits
	end

	if shape == "Chain" then
		local maxTargets = if def.chainTargets ~= nil
			then def.chainTargets
			else GameConfig.DEFAULT_CHAIN_TARGETS
		local chainRadius = if def.chainRadius ~= nil
			then def.chainRadius
			else GameConfig.DEFAULT_CHAIN_RADIUS
		local chainRadiusSq = chainRadius * chainRadius

		local hits: { number } = { primaryIdx }
		local visited: { [number]: boolean } = { [primaryIdx] = true }
		local curIdx = primaryIdx

		while #hits < maxTargets do
			local cx = enemyX[curIdx]
			local cz = enemyZ[curIdx]
			local bestNext: number? = nil
			local bestDistSq = math.huge
			local bestProgress = -1

			for eIdx = 1, enemyCount do
				if not visited[eIdx] and enemies[eIdx].hp > 0 then
					local dx = enemyX[eIdx] - cx
					local dz = enemyZ[eIdx] - cz
					local dSq = dx * dx + dz * dz
					if dSq <= chainRadiusSq then
						local prog = enemies[eIdx].totalDistanceTraveled
						if
							dSq < bestDistSq - 1e-4
							or (math.abs(dSq - bestDistSq) <= 1e-4 and prog > bestProgress)
						then
							bestDistSq = dSq
							bestProgress = prog
							bestNext = eIdx
						end
					end
				end
			end

			if bestNext == nil then
				break
			end
			visited[bestNext] = true
			table.insert(hits, bestNext)
			curIdx = bestNext
		end
		return hits
	end

	-- MultiTarget: pick up to multiTargetCount distinct in-range enemies ordered by targeting priority
	local maxCount = if def.multiTargetCount ~= nil
		then def.multiTargetCount
		else GameConfig.DEFAULT_MULTI_TARGET_COUNT
	local rangeSq = effectiveRange * effectiveRange
	local hits: { number } = { primaryIdx }
	local visited: { [number]: boolean } = { [primaryIdx] = true }

	while #hits < maxCount do
		local bestIdx: number? = nil
		local bestScore = -1
		local bestProgress = -1
		for eIdx = 1, enemyCount do
			if not visited[eIdx] and enemies[eIdx].hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					local e = enemies[eIdx]
					local score = if def.targeting == "First"
						then e.totalDistanceTraveled
						elseif def.targeting == "BossPriority" then (if e.isBoss
							then 1e12
							else 0) + e.hp + e.shield
						else e.hp + e.shield
					if
						score > bestScore
						or (score == bestScore and e.totalDistanceTraveled > bestProgress)
					then
						bestScore = score
						bestProgress = e.totalDistanceTraveled
						bestIdx = eIdx
					end
				end
			end
		end
		if bestIdx == nil then
			break
		end
		visited[bestIdx] = true
		table.insert(hits, bestIdx)
	end
	return hits
end

local function spawnOneEnemy(state: MatchState): ()
	local baseHp = GameConfig.getWaveEnemyHp(state.wave)
	local isChapterBoss = (state.wave > 0)
		and (state.wave % GameConfig.CHAPTER_SIZE == 0)
		and (state.spawnedInWave == GameConfig.ENEMIES_PER_WAVE)
	local isMiniBoss = not isChapterBoss
		and (state.wave > 0)
		and (state.wave % GameConfig.BOSS_WAVE_INTERVAL == 0)
		and (state.spawnedInWave == GameConfig.ENEMIES_PER_WAVE)
	local isBoss = isChapterBoss or isMiniBoss

	local maxHp = baseHp
	local maxShield = 0
	local baseSpeed = GameConfig.ENEMY_BASE_SPEED
	local bossChapter: number? = nil
	local bossArchetype: MatchTypes.BossArchetype = "None"
	local disruptorCooldown = 0

	if isChapterBoss then
		local chapter = ChapterLogic.getChapterForWave(state.wave)
		bossChapter = chapter
		bossArchetype = ChapterLogic.getChapterArchetype(chapter)
		local stats = ChapterLogic.getArchetypeStats(bossArchetype)
		maxHp = math.floor(baseHp * stats.hpMult)
		maxShield = math.floor(maxHp * stats.shieldRatio)
		baseSpeed = GameConfig.ENEMY_BASE_SPEED * stats.speedMult
		if bossArchetype == "Disruptor" then
			disruptorCooldown = GameConfig.DISRUPTOR_SILENCE_INTERVAL
		end
	elseif isMiniBoss then
		maxHp = math.floor(baseHp * GameConfig.BOSS_HP_MULT)
		maxShield = math.floor(maxHp * GameConfig.BOSS_SHIELD_RATIO)
	elseif state.wave >= GameConfig.SHIELD_START_WAVE and (state.spawnedInWave % 3 == 0) then
		maxShield = math.floor(maxHp * GameConfig.SHIELD_HP_RATIO)
	end

	local enemy: EnemyState = {
		id = state.nextEnemyId,
		hp = maxHp,
		maxHp = maxHp,
		shield = maxShield,
		maxShield = maxShield,
		baseSpeed = baseSpeed,
		totalDistanceTraveled = 0,
		killGold = GameConfig.getEnemyKillGold(state.wave),
		isBoss = isBoss,
		isMiniBoss = isMiniBoss,
		isChapterBoss = isChapterBoss,
		bossChapter = bossChapter,
		bossArchetype = bossArchetype,
		disruptorCooldown = disruptorCooldown,
		specialization = if maxShield > 0 then "Shielded" else "Basic",
		debuffs = CombatLogic.createEnemyDebuffs(),
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)

	if isChapterBoss then
		local stats = ChapterLogic.getArchetypeStats(bossArchetype)
		state.activeBossEnemyId = enemy.id
		state.bossTimerRemaining = stats.timerSeconds
		state.bossTimerMax = stats.timerSeconds

		if bossArchetype == "Swarm" then
			local addHp = math.max(10, math.floor(baseHp * 0.45))
			for a = 1, GameConfig.SWARM_BOSS_ADD_COUNT do
				local addEnemy: EnemyState = {
					id = state.nextEnemyId,
					hp = addHp,
					maxHp = addHp,
					shield = 0,
					maxShield = 0,
					baseSpeed = GameConfig.ENEMY_BASE_SPEED * 1.25,
					totalDistanceTraveled = a * 1.5,
					killGold = math.max(
						1,
						math.floor(GameConfig.getEnemyKillGold(state.wave) * 0.5)
					),
					isBoss = false,
					isMiniBoss = false,
					isChapterBoss = false,
					bossArchetype = "None",
					disruptorCooldown = 0,
					specialization = "Runner",
					debuffs = CombatLogic.createEnemyDebuffs(),
				}
				state.nextEnemyId += 1
				table.insert(state.enemies, addEnemy)
			end
		end
	end
end

local function compactAliveEnemies(enemies: { EnemyState }): ()
	local writeIdx = 1
	for readIdx = 1, #enemies do
		local enemy = enemies[readIdx]
		if enemy.hp > 0 then
			if writeIdx ~= readIdx then
				enemies[writeIdx] = enemy
			end
			writeIdx += 1
		end
	end
	for clearIdx = writeIdx, #enemies do
		enemies[clearIdx] = nil
	end
end

function CombatLogic.applyWounded(enemy: EnemyState, duration: number, stacks: number?): ()
	if enemy.hp <= 0 or duration <= 0 then
		return
	end
	local addStacks = if stacks ~= nil then math.max(1, math.floor(stacks)) else 1
	local debuffs = enemy.debuffs
	debuffs.woundedStacks =
		math.min(GameConfig.WOUNDED_MAX_STACKS, debuffs.woundedStacks + addStacks)
	debuffs.woundedTimer = math.max(debuffs.woundedTimer, duration)
end

function CombatLogic.applyAcid(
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

function CombatLogic.applyBurn(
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
		debuffs.burnTimer = math.max(debuffs.burnTimer, duration)
	else
		debuffs.burnTimer = math.max(debuffs.burnTimer, duration)
	end
	if critChance ~= nil and critChance > debuffs.burnCritChance then
		debuffs.burnCritChance = critChance
	end
	if critMult ~= nil and critMult > debuffs.burnCritMult then
		debuffs.burnCritMult = critMult
	end
end

function CombatLogic.applyChill(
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
			local mult = CombatLogic.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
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

function CombatLogic.applyStun(enemy: EnemyState, duration: number): number
	if enemy.hp <= 0 or duration <= 0 then
		return 0
	end
	local debuffs = enemy.debuffs
	local mult = CombatLogic.getBossControlMultiplier(enemy.isBoss, debuffs.hardCcDrCount)
	if enemy.isBoss then
		debuffs.hardCcDrCount += 1
	end
	local effective = duration * mult
	debuffs.stunTimer = math.max(debuffs.stunTimer, effective)
	return effective
end

function CombatLogic.applyRoot(enemy: EnemyState, duration: number): number
	if enemy.hp <= 0 or duration <= 0 then
		return 0
	end
	local debuffs = enemy.debuffs
	local mult = CombatLogic.getBossControlMultiplier(enemy.isBoss, debuffs.rootDrCount)
	if enemy.isBoss then
		debuffs.rootDrCount += 1
	end
	local effective = duration * mult
	debuffs.rootTimer = math.max(debuffs.rootTimer, effective)
	return effective
end

local function selectTarget(
	state: MatchState,
	enemyX: { number },
	enemyZ: { number },
	tileX: number,
	tileZ: number,
	rangeSq: number,
	targeting: TargetingMode
): number?
	local enemyCount = #state.enemies
	local bestIdx: number? = nil

	if targeting == "First" then
		local bestDist = -1
		for eIdx = 1, enemyCount do
			local enemy = state.enemies[eIdx]
			if enemy.hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					if enemy.totalDistanceTraveled > bestDist then
						bestDist = enemy.totalDistanceTraveled
						bestIdx = eIdx
					end
				end
			end
		end
		return bestIdx
	end

	if targeting == "BossPriority" then
		local bestBossIdx: number? = nil
		local bestBossDist = -1
		local bestStrongIdx: number? = nil
		local bestStrongPool = -1
		local bestStrongDist = -1

		for eIdx = 1, enemyCount do
			local enemy = state.enemies[eIdx]
			if enemy.hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					if enemy.isBoss then
						if enemy.totalDistanceTraveled > bestBossDist then
							bestBossDist = enemy.totalDistanceTraveled
							bestBossIdx = eIdx
						end
					end
					local effectivePool = enemy.hp + enemy.shield
					if
						effectivePool > bestStrongPool
						or (
							effectivePool == bestStrongPool
							and enemy.totalDistanceTraveled > bestStrongDist
						)
					then
						bestStrongPool = effectivePool
						bestStrongDist = enemy.totalDistanceTraveled
						bestStrongIdx = eIdx
					end
				end
			end
		end

		return if bestBossIdx ~= nil then bestBossIdx else bestStrongIdx
	end

	-- Strongest
	local bestPool = -1
	local bestDist = -1
	for eIdx = 1, enemyCount do
		local enemy = state.enemies[eIdx]
		if enemy.hp > 0 then
			local dx = enemyX[eIdx] - tileX
			local dz = enemyZ[eIdx] - tileZ
			if (dx * dx + dz * dz) <= rangeSq then
				local effectivePool = enemy.hp + enemy.shield
				if
					effectivePool > bestPool
					or (effectivePool == bestPool and enemy.totalDistanceTraveled > bestDist)
				then
					bestPool = effectivePool
					bestDist = enemy.totalDistanceTraveled
					bestIdx = eIdx
				end
			end
		end
	end
	return bestIdx
end

local function spreadBurnOnDeath(
	state: MatchState,
	dyingEnemy: EnemyState,
	enemyX: { number }?,
	enemyZ: { number }?,
	dyingIdx: number?
): ()
	local debuffs = dyingEnemy.debuffs
	if debuffs.burnDps <= 0 or debuffs.burnTimer <= 0 then
		return
	end
	local originX: number
	local originZ: number
	if enemyX ~= nil and enemyZ ~= nil and dyingIdx ~= nil and enemyX[dyingIdx] ~= nil then
		originX = enemyX[dyingIdx]
		originZ = enemyZ[dyingIdx]
	else
		local sample = TrackGeometry.sampleTrackPosition(dyingEnemy.totalDistanceTraveled)
		originX = sample.x
		originZ = sample.z
	end

	local radiusSq = GameConfig.BURN_SPREAD_RADIUS * GameConfig.BURN_SPREAD_RADIUS
	for i = 1, #state.enemies do
		local other = state.enemies[i]
		if other ~= dyingEnemy and other.hp > 0 then
			local ox: number
			local oz: number
			if enemyX ~= nil and enemyZ ~= nil and enemyX[i] ~= nil then
				ox = enemyX[i]
				oz = enemyZ[i]
			else
				local s = TrackGeometry.sampleTrackPosition(other.totalDistanceTraveled)
				ox = s.x
				oz = s.z
			end
			local dx = ox - originX
			local dz = oz - originZ
			if (dx * dx + dz * dz) <= radiusSq then
				CombatLogic.applyBurn(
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

local function resolveFreezeShatter(
	state: MatchState,
	enemy: EnemyState,
	damageMultiplier: number,
	result: CombatStepResult,
	rng: RngFn?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyIdx: number?
): number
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

	local shatterDmg =
		CombatLogic.applyTypedDamage(state, enemy, shatterBase * damageMultiplier, "Elemental", {
			critChance = critChance,
			critMult = critMult,
		}, result, rng, enemyX, enemyZ, enemyIdx)

	if enemy.hp > 0 then
		debuffs.chillSlow = GameConfig.POST_SHATTER_CHILL_SLOW
		debuffs.chillTimer = math.max(debuffs.chillTimer, GameConfig.POST_SHATTER_CHILL_DURATION)
		debuffs.chillStacks = 0
	end
	return shatterDmg
end

function CombatLogic.applyTypedDamage(
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	damageType: MatchTypes.DamageType,
	opts: TypedDamageOptions?,
	result: CombatStepResult,
	rng: RngFn?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyIdx: number?
): (number, boolean)
	if enemy.hp <= 0 or rawDamage <= 0 then
		return 0, false
	end

	local dmg = rawDamage
	local debuffs = enemy.debuffs

	-- Physical amplified by Wounded
	if damageType == "Physical" and debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0 then
		dmg *= (1 + debuffs.woundedStacks * GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK)
	end

	-- All damage types amplified by Acid
	if debuffs.acidStacks > 0 and debuffs.acidTimer > 0 then
		dmg *= (1 + debuffs.acidStacks * GameConfig.ACID_ALL_AMP_PER_STACK)
	end

	-- Boss damage multiplier
	local bossMult = if opts ~= nil and opts.bossDamageMult ~= nil then opts.bossDamageMult else 1.0
	if enemy.isBoss and bossMult ~= 1.0 then
		dmg *= bossMult
	end

	-- Crit roll (applies to Physical, EMP, and Elemental including DoTs/bursts)
	local critChance = if opts ~= nil and opts.critChance ~= nil then opts.critChance else 0
	local critMult = if opts ~= nil and opts.critMult ~= nil then opts.critMult else 1.5
	local isCrit = false
	if critChance > 0 and sampleRandom01(rng) < critChance then
		isCrit = true
		dmg *= critMult
	end

	-- Shield absorption (EMP deals empShieldMult to shields; Physical/Elemental deal 1x — zero hard immunities)
	local wasAlive = enemy.hp > 0
	local appliedDamage = 0
	if enemy.shield > 0 then
		local empMult = if opts ~= nil and opts.empShieldMult ~= nil
			then opts.empShieldMult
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
	if opts ~= nil and opts.breaksFreeze == true and enemy.hp > 0 and debuffs.freezeTimer > 0 then
		local shatterDmg = resolveFreezeShatter(
			state,
			enemy,
			GameConfig.EARLY_SHATTER_MULT,
			result,
			rng,
			enemyX,
			enemyZ,
			enemyIdx
		)
		appliedDamage += shatterDmg
		-- Inner resolveFreezeShatter -> applyTypedDamage already handled kill/gold/Burn spread if Shatter killed enemy.
		if enemy.hp <= 0 then
			return appliedDamage, isCrit
		end
	end

	if wasAlive and enemy.hp <= 0 then
		spreadBurnOnDeath(state, enemy, enemyX, enemyZ, enemyIdx)
		CombatLogic.clearEnemyDebuffs(enemy.debuffs)
		state.gold += enemy.killGold

		-- Broker BountyZone bonus Gold/Dice on kill inside zone
		if #state.trackZones > 0 then
			local ex: number
			local ez: number
			if enemyX ~= nil and enemyZ ~= nil and enemyIdx ~= nil and enemyX[enemyIdx] ~= nil then
				ex = enemyX[enemyIdx]
				ez = enemyZ[enemyIdx]
			else
				local s = TrackGeometry.sampleTrackPosition(enemy.totalDistanceTraveled)
				ex = s.x
				ez = s.z
			end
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
			local unitId, bonusDice = ChapterLogic.grantMiniBossEnhancedPull(state, rng)
			result.miniBossRewardUnitId = unitId :: UnitId?
			result.miniBossBonusDice += bonusDice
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
				ChapterLogic.openPostBossDraft(state, defeatedChapter, rng)
			end
		end
	end

	return appliedDamage, isCrit
end

local function applyDamageToEnemy(
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	def: UnitDefinition,
	result: CombatStepResult,
	rng: RngFn?,
	breaksFreeze: boolean?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyIdx: number?,
	tileIdx: number?
): (number, boolean)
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
	return CombatLogic.applyTypedDamage(state, enemy, rawDamage, def.damageType, {
		bossDamageMult = bossMult,
		empShieldMult = def.empShieldMult,
		critChance = critChance,
		critMult = critMult,
		breaksFreeze = breaksFreeze,
	}, result, rng, enemyX, enemyZ, enemyIdx)
end

local function applySplashDamage(
	state: MatchState,
	enemyX: { number },
	enemyZ: { number },
	centerX: number,
	centerZ: number,
	radius: number,
	rawDamage: number,
	def: UnitDefinition,
	result: CombatStepResult,
	rng: RngFn?,
	onHit: ((EnemyState) -> ())?,
	tileIdx: number?
): (number, boolean)
	local radiusSq = radius * radius
	local totalDamage = 0
	local anyCrit = false
	local enemyCount = #state.enemies
	for eIdx = 1, enemyCount do
		local enemy = state.enemies[eIdx]
		if enemy.hp > 0 then
			local dx = enemyX[eIdx] - centerX
			local dz = enemyZ[eIdx] - centerZ
			if (dx * dx + dz * dz) <= radiusSq then
				local applied, isCrit = applyDamageToEnemy(
					state,
					enemy,
					rawDamage,
					def,
					result,
					rng,
					false,
					enemyX,
					enemyZ,
					eIdx,
					tileIdx
				)
				totalDamage += applied
				if isCrit then
					anyCrit = true
				end
				if onHit ~= nil and enemy.hp > 0 then
					onHit(enemy)
				end
			end
		end
	end
	return totalDamage, anyCrit
end

function CombatLogic.stepCombat(state: MatchState, dt: number, rng: RngFn?): CombatStepResult
	local result = makeEmptyResult()
	if state.status ~= "Active" or dt <= 0 then
		return result
	end

	state.elapsedSeconds += dt

	-- 1. Recompute cached auras only when dirty, and tick tile surges / silences / draft timeout / avatar cooldown
	if state.aurasDirty then
		CombatLogic.recomputeBoardAuras(state)
	end
	AvatarClassLogic.stepAvatarCooldown(state, dt)
	if state.pendingDraft ~= nil then
		state.pendingDraft.remainingSeconds -= dt
		if state.pendingDraft.remainingSeconds <= 0 then
			ChapterLogic.selectDraftPick(state, 1)
		end
	end
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local surge = state.tileSurges[tileIdx]
		if surge ~= nil then
			surge.remaining -= dt
			if surge.remaining <= 0 then
				state.tileSurges[tileIdx] = nil
			end
		end
		local silence = state.tileSilences[tileIdx]
		if silence ~= nil then
			silence -= dt
			if silence <= 0 then
				state.tileSilences[tileIdx] = nil
			else
				state.tileSilences[tileIdx] = silence
			end
		end
	end

	-- 2. Tick track zones and compact expired ones
	if #state.trackZones > 0 then
		local writeIdx = 1
		for readIdx = 1, #state.trackZones do
			local zone = state.trackZones[readIdx]
			zone.remaining -= dt
			if zone.remaining > 0 then
				if writeIdx ~= readIdx then
					state.trackZones[writeIdx] = zone
				end
				writeIdx += 1
			end
		end
		for clearIdx = writeIdx, #state.trackZones do
			state.trackZones[clearIdx] = nil
		end
	end

	-- 3. Tick enemy debuff timers, apply DoTs / FrostPocket zones, and advance enemies
	local preCount = #state.enemies
	local preEnemyX = table.create(preCount) :: { number }
	local preEnemyZ = table.create(preCount) :: { number }
	for i = 1, preCount do
		local sample = TrackGeometry.sampleTrackPosition(state.enemies[i].totalDistanceTraveled)
		preEnemyX[i] = sample.x
		preEnemyZ[i] = sample.z
	end

	local zoneCount = #state.trackZones
	for i = 1, preCount do
		local enemy = state.enemies[i]
		if enemy.hp > 0 then
			local debuffs = enemy.debuffs

			-- Tick Acid Elemental DoT before timer decrement
			if debuffs.acidTimer > 0 and debuffs.acidDps > 0 and enemy.hp > 0 then
				local acidDt = math.min(dt, debuffs.acidTimer)
				CombatLogic.applyTypedDamage(state, enemy, debuffs.acidDps * acidDt, "Elemental", {
					critChance = debuffs.acidCritChance,
					critMult = debuffs.acidCritMult,
				}, result, rng, preEnemyX, preEnemyZ, i)
			end

			-- Tick Burn Elemental DoT before timer decrement
			if debuffs.burnTimer > 0 and debuffs.burnDps > 0 and enemy.hp > 0 then
				local burnDt = math.min(dt, debuffs.burnTimer)
				CombatLogic.applyTypedDamage(state, enemy, debuffs.burnDps * burnDt, "Elemental", {
					critChance = debuffs.burnCritChance,
					critMult = debuffs.burnCritMult,
				}, result, rng, preEnemyX, preEnemyZ, i)
			end

			if enemy.hp > 0 then
				if debuffs.woundedTimer > 0 then
					debuffs.woundedTimer -= dt
					if debuffs.woundedTimer <= 0 then
						debuffs.woundedTimer = 0
						debuffs.woundedStacks = 0
					end
				end

				if debuffs.chillTimer > 0 then
					debuffs.chillTimer -= dt
					if debuffs.chillTimer <= 0 then
						debuffs.chillTimer = 0
						debuffs.chillSlow = 0
						debuffs.chillStacks = 0
					end
				end

				local wasFrozen = debuffs.freezeTimer > 0
				if wasFrozen then
					debuffs.freezeTimer = math.max(0, debuffs.freezeTimer - dt)
					if debuffs.freezeTimer <= 0 then
						resolveFreezeShatter(
							state,
							enemy,
							1.0,
							result,
							rng,
							preEnemyX,
							preEnemyZ,
							i
						)
					end
				end

				if debuffs.acidTimer > 0 then
					debuffs.acidTimer -= dt
					if debuffs.acidTimer <= 0 then
						debuffs.acidTimer = 0
						debuffs.acidStacks = 0
						debuffs.acidDps = 0
						debuffs.acidCritChance = 0
					end
				end

				if debuffs.burnTimer > 0 then
					debuffs.burnTimer -= dt
					if debuffs.burnTimer <= 0 then
						debuffs.burnTimer = 0
						debuffs.burnDps = 0
						debuffs.burnCritChance = 0
					end
				end

				if debuffs.stunTimer > 0 then
					debuffs.stunTimer = math.max(0, debuffs.stunTimer - dt)
				end

				if debuffs.rootTimer > 0 then
					debuffs.rootTimer = math.max(0, debuffs.rootTimer - dt)
				end

				if enemy.hp > 0 and zoneCount > 0 then
					local ex = preEnemyX[i]
					local ez = preEnemyZ[i]
					for zIdx = 1, zoneCount do
						local zone = state.trackZones[zIdx]
						if zone.kind == "FrostPocket" then
							local dx = ex - zone.x
							local dz = ez - zone.z
							if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
								CombatLogic.applyChill(
									enemy,
									zone.slowPercent,
									zone.slowDuration,
									0
								)
							end
						end
					end
				end

				if enemy.hp > 0 then
					local isImmobilized = debuffs.freezeTimer > 0
						or debuffs.stunTimer > 0
						or debuffs.rootTimer > 0
					local effectiveSpeed = if isImmobilized
						then 0
						else enemy.baseSpeed * math.max(0, 1 - debuffs.chillSlow)
					enemy.totalDistanceTraveled += effectiveSpeed * dt

					-- Disruptor Chapter Boss periodically silences an Energy tile unless Stunned/Frozen
					if
						enemy.isChapterBoss
						and enemy.bossArchetype == "Disruptor"
						and debuffs.stunTimer <= 0
						and debuffs.freezeTimer <= 0
					then
						local cd = (
							enemy.disruptorCooldown or GameConfig.DISRUPTOR_SILENCE_INTERVAL
						) - dt
						if cd <= 0 then
							local energyTiles: { number } = {}
							for tIdx = 1, GameConfig.GRID_SIZE do
								local tile = state.tiles[tIdx]
								if tile ~= nil and tile.count > 0 then
									local def = GameConfig.getUnitDef(tile.unitId)
									if def.energyCost > 0 then
										table.insert(energyTiles, tIdx)
									end
								end
							end
							if #energyTiles > 0 then
								local pick = math.clamp(
									math.floor(sampleRandom01(rng) * #energyTiles) + 1,
									1,
									#energyTiles
								)
								CombatLogic.applyTileSilence(
									state,
									energyTiles[pick],
									GameConfig.DISRUPTOR_SILENCE_DURATION
								)
							end
							cd = GameConfig.DISRUPTOR_SILENCE_INTERVAL
						end
						enemy.disruptorCooldown = cd
					end
				end
			end
		end
	end

	-- 4. Wave cadence timer (capped at MAX_WAVES)
	if state.wave < GameConfig.MAX_WAVES then
		state.nextWaveCountdown -= dt
		if state.nextWaveCountdown <= 0 then
			state.wave += 1
			if state.pendingDraft == nil and state.activeBossEnemyId == nil then
				ChapterLogic.syncChapterForecast(state, state.wave)
			end
			if state.wave >= GameConfig.MAX_WAVES then
				state.nextWaveCountdown = 0
			else
				state.nextWaveCountdown += GameConfig.WAVE_INTERVAL_SECONDS
				if state.nextWaveCountdown < 0 then
					state.nextWaveCountdown = GameConfig.WAVE_INTERVAL_SECONDS
				end
			end
			local waveGold = GameConfig.getWaveSpawnGold(state.wave)
			state.gold += waveGold
			result.waveStarted = state.wave
			result.waveGoldAwarded = waveGold

			local wasIdle = state.pendingWaveSpawns <= 0
			state.pendingWaveSpawns += GameConfig.ENEMIES_PER_WAVE
			state.spawnedInWave = 0
			if wasIdle then
				state.spawnCooldown = 0
			end
		end
	else
		state.nextWaveCountdown = 0
	end

	-- 5. Staggered enemy spawning
	if state.pendingWaveSpawns > 0 then
		if result.waveStarted == nil then
			state.spawnCooldown -= dt
		end
		while state.pendingWaveSpawns > 0 and state.spawnCooldown <= 1e-6 do
			state.spawnedInWave += 1
			spawnOneEnemy(state)
			state.pendingWaveSpawns -= 1
			state.spawnCooldown += GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS
		end
	end

	-- 6. Independent unit ticking and combat
	local enemyCount = #state.enemies
	local enemyX = table.create(enemyCount) :: { number }
	local enemyZ = table.create(enemyCount) :: { number }
	for i = 1, enemyCount do
		local sample = TrackGeometry.sampleTrackPosition(state.enemies[i].totalDistanceTraveled)
		enemyX[i] = sample.x
		enemyZ[i] = sample.z
	end

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local aura = CombatLogic.getTileAuraStats(state, tileIdx)
			local surge = state.tileSurges[tileIdx]
			local surgeAttackBonus = if surge ~= nil
					and surge.remaining > 0
					and surge.attackBonus ~= nil
				then surge.attackBonus
				else 0
			local effectiveAsMult = CombatLogic.getTileAttackSpeedMultiplier(state, tileIdx)
			local energyRechargeMult = CombatLogic.getTileEnergyRechargeMultiplier(state, tileIdx)
			local isSilenced = def.energyCost > 0
				and state.tileSilences[tileIdx] ~= nil
				and (state.tileSilences[tileIdx] :: number) > 0
			local upgradeMult = GameConfig.getDamageMultiplierForRarity(def.rarity, state.upgrades)
			local baseDamage = def.damage * upgradeMult * (1 + aura.attackBonus + surgeAttackBonus)
			local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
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
						local primaryIdx = selectTarget(
							state,
							enemyX,
							enemyZ,
							tilePos.x,
							tilePos.z,
							rangeSq,
							def.targeting
						)

						if primaryIdx ~= nil then
							unitInst.attackCooldown = 1 / def.attackRate
							local primaryTarget = state.enemies[primaryIdx]
							local targetX = enemyX[primaryIdx]
							local targetZ = enemyZ[primaryIdx]

							if
								not isSilenced
								and def.energyCost > 0
								and unitInst.energy >= def.energyCost
							then
								-- Cast Tech Skill
								unitInst.energy = 0

								if unitId == "C1_Trooper" then
									local currentIdx: number? = primaryIdx
									for _ = 1, 5 do
										if
											currentIdx == nil
											or state.enemies[currentIdx].hp <= 0
										then
											currentIdx = selectTarget(
												state,
												enemyX,
												enemyZ,
												tilePos.x,
												tilePos.z,
												rangeSq,
												"First"
											)
										end
										if currentIdx == nil then
											break
										end
										local roundTarget = state.enemies[currentIdx]
										local applied, isCrit = applyDamageToEnemy(
											state,
											roundTarget,
											baseDamage * 1.15,
											def,
											result,
											rng,
											false,
											enemyX,
											enemyZ,
											currentIdx,
											tileIdx
										)
										table.insert(result.shots, {
											tileIndex = tileIdx,
											enemyId = roundTarget.id,
											damage = applied,
											unitId = unitId,
											damageType = def.damageType,
											shape = "Single",
											isSkill = true,
											isCrit = isCrit,
											targetX = enemyX[currentIdx],
											targetZ = enemyZ[currentIdx],
											radius = 0,
											goldProc = 0,
										})
									end
								elseif unitId == "C4_Scatter" then
									local totalDmg, anyCrit = applySplashDamage(
										state,
										enemyX,
										enemyZ,
										targetX,
										targetZ,
										GameConfig.BREACH_SALVO_RADIUS,
										baseDamage * 2.2,
										def,
										result,
										rng,
										nil,
										tileIdx
									)
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = totalDmg,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Splash",
										isSkill = true,
										isCrit = anyCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = GameConfig.BREACH_SALVO_RADIUS,
										goldProc = 0,
									})
								elseif unitId == "C5_Relay" then
									local col1, row1 = getTileColRow(tileIdx)
									for otherIdx = 1, GameConfig.GRID_SIZE do
										if otherIdx ~= tileIdx then
											local col2, row2 = getTileColRow(otherIdx)
											if
												math.max(
													math.abs(col1 - col2),
													math.abs(row1 - row2)
												) <= 1
											then
												local prev = state.tileSurges[otherIdx]
												if prev ~= nil and prev.remaining > 0 then
													prev.remaining = math.max(
														prev.remaining,
														GameConfig.RELAY_SURGE_DURATION
													)
													prev.attackSpeedBonus = math.max(
														prev.attackSpeedBonus,
														GameConfig.RELAY_SURGE_AS_BONUS
													)
												else
													state.tileSurges[otherIdx] = {
														remaining = GameConfig.RELAY_SURGE_DURATION,
														attackSpeedBonus = GameConfig.RELAY_SURGE_AS_BONUS,
													}
												end
											end
										end
									end

									local totalDmg, anyCrit = applySplashDamage(
										state,
										enemyX,
										enemyZ,
										targetX,
										targetZ,
										GameConfig.TEMPO_OVERCLOCK_RADIUS,
										baseDamage * 1.6,
										def,
										result,
										rng,
										nil,
										tileIdx
									)
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = totalDmg,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Splash",
										isSkill = true,
										isCrit = anyCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = GameConfig.TEMPO_OVERCLOCK_RADIUS,
										goldProc = 0,
									})
								elseif unitId == "C6_Coolant" then
									local totalDmg, anyCrit = applySplashDamage(
										state,
										enemyX,
										enemyZ,
										targetX,
										targetZ,
										GameConfig.FROST_POCKET_RADIUS,
										baseDamage * 1.5,
										def,
										result,
										rng,
										function(hitEnemy: EnemyState)
											CombatLogic.applyChill(
												hitEnemy,
												GameConfig.FROST_POCKET_SLOW,
												GameConfig.FROST_POCKET_SLOW_DURATION,
												1
											)
										end,
										tileIdx
									)
									table.insert(state.trackZones, {
										id = state.nextZoneId,
										kind = "FrostPocket",
										x = targetX,
										z = targetZ,
										radius = GameConfig.FROST_POCKET_RADIUS,
										remaining = GameConfig.FROST_POCKET_ZONE_DURATION,
										slowPercent = GameConfig.FROST_POCKET_SLOW,
										slowDuration = GameConfig.FROST_POCKET_SLOW_DURATION,
									})
									state.nextZoneId += 1

									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = totalDmg,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Splash",
										isSkill = true,
										isCrit = anyCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = GameConfig.FROST_POCKET_RADIUS,
										goldProc = 0,
									})
								end
							else
								-- Basic Attack
								if unitId == "C2_Marksman" then
									unitInst.shotCount += 1
									local isHeavyBurst = (unitInst.shotCount % 4 == 0)
									local mult = if isHeavyBurst then 1.9 else 1.0
									local woundedDuration = if isHeavyBurst
										then GameConfig.WOUNDED_BURST_DURATION
										else GameConfig.WOUNDED_BASE_DURATION

									local applied, isCrit = applyDamageToEnemy(
										state,
										primaryTarget,
										baseDamage * mult,
										def,
										result,
										rng,
										false,
										enemyX,
										enemyZ,
										primaryIdx,
										tileIdx
									)
									if primaryTarget.hp > 0 then
										CombatLogic.applyWounded(primaryTarget, woundedDuration)
									end
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = applied,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Single",
										isSkill = false,
										isCrit = isCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = 0,
										goldProc = 0,
									})
								elseif unitId == "C3_Collector" then
									local applied, isCrit = applyDamageToEnemy(
										state,
										primaryTarget,
										baseDamage,
										def,
										result,
										rng,
										false,
										enemyX,
										enemyZ,
										primaryIdx,
										tileIdx
									)
									local goldProc = 0
									local procChance = math.min(
										1,
										GameConfig.COLLECTOR_PROC_CHANCE + aura.procRateBonus
									)
									if sampleRandom01(rng) < procChance then
										goldProc = GameConfig.COLLECTOR_PROC_GOLD
										state.gold += goldProc
										table.insert(result.goldProcs, {
											tileIndex = tileIdx,
											enemyId = primaryTarget.id,
											amount = goldProc,
										})
									end
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = applied,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Single",
										isSkill = false,
										isCrit = isCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = 0,
										goldProc = goldProc,
									})
								elseif def.shape == "Splash" then
									local totalDmg, anyCrit = applySplashDamage(
										state,
										enemyX,
										enemyZ,
										targetX,
										targetZ,
										def.splashRadius,
										baseDamage,
										def,
										result,
										rng,
										nil,
										tileIdx
									)
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = totalDmg,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Splash",
										isSkill = false,
										isCrit = anyCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = def.splashRadius,
										goldProc = 0,
									})
								elseif unitId == "C6_Coolant" then
									local applied, isCrit = applyDamageToEnemy(
										state,
										primaryTarget,
										baseDamage,
										def,
										result,
										rng,
										false,
										enemyX,
										enemyZ,
										primaryIdx,
										tileIdx
									)
									if primaryTarget.hp > 0 then
										CombatLogic.applyChill(
											primaryTarget,
											GameConfig.COOLANT_CHILL_SLOW,
											GameConfig.COOLANT_CHILL_DURATION
												* (1 + aura.procRateBonus),
											0
										)
									end
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = applied,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Single",
										isSkill = false,
										isCrit = isCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = 0,
										goldProc = 0,
									})
								elseif
									def.shape == "Line"
									or def.shape == "Chain"
									or def.shape == "MultiTarget"
								then
									local targetIndices = CombatLogic.selectTargetsForShape(
										state,
										enemyX,
										enemyZ,
										tilePos.x,
										tilePos.z,
										primaryIdx,
										def,
										effectiveRange
									)
									local falloff = if def.shape == "Chain"
										then (if def.chainFalloff ~= nil
											then def.chainFalloff
											else GameConfig.DEFAULT_CHAIN_FALLOFF)
										else 1.0
									local mult = 1.0
									for tPos = 1, #targetIndices do
										local hitIdx = targetIndices[tPos]
										local hitEnemy = state.enemies[hitIdx]
										if hitEnemy ~= nil and hitEnemy.hp > 0 then
											local applied, isCrit = applyDamageToEnemy(
												state,
												hitEnemy,
												baseDamage * mult,
												def,
												result,
												rng,
												false,
												enemyX,
												enemyZ,
												hitIdx,
												tileIdx
											)
											table.insert(result.shots, {
												tileIndex = tileIdx,
												enemyId = hitEnemy.id,
												damage = applied,
												unitId = unitId,
												damageType = def.damageType,
												shape = def.shape,
												isSkill = false,
												isCrit = isCrit,
												targetX = enemyX[hitIdx],
												targetZ = enemyZ[hitIdx],
												radius = 0,
												goldProc = 0,
											})
											mult *= falloff
										end
									end
								else
									local applied, isCrit = applyDamageToEnemy(
										state,
										primaryTarget,
										baseDamage,
										def,
										result,
										rng,
										false,
										enemyX,
										enemyZ,
										primaryIdx,
										tileIdx
									)
									table.insert(result.shots, {
										tileIndex = tileIdx,
										enemyId = primaryTarget.id,
										damage = applied,
										unitId = unitId,
										damageType = def.damageType,
										shape = "Single",
										isSkill = false,
										isCrit = isCrit,
										targetX = targetX,
										targetZ = targetZ,
										radius = 0,
										goldProc = 0,
									})
								end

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

	-- 7. Compact dead enemies & step active Bounty
	if #result.kills > 0 then
		compactAliveEnemies(state.enemies)
	end
	BountyMissionLogic.stepBounty(state, dt, result.kills)

	-- 7b. Chapter Boss lethal timer
	if state.activeBossEnemyId ~= nil then
		state.bossTimerRemaining = math.max(0, state.bossTimerRemaining - dt)
		if state.bossTimerRemaining <= 0 then
			state.status = "Lost"
			state.endReason = "BossTimer"
			result.lostNow = true
			return result
		end
	end

	-- 8. 10s Mob Cap overflow countdown & Wave-50 Victory check
	if #state.enemies >= GameConfig.MOB_CAP then
		if state.overflowCountdown <= 0 then
			state.overflowCountdown = GameConfig.MOB_CAP_OVERFLOW_SECONDS
		end
		state.overflowCountdown -= dt
		if state.overflowCountdown <= 0 then
			state.overflowCountdown = 0
			state.status = "Lost"
			state.endReason = "OverflowCountdown"
			result.lostNow = true
		end
	else
		state.overflowCountdown = 0
		if
			state.wave >= GameConfig.MAX_WAVES
			and state.pendingWaveSpawns <= 0
			and #state.enemies == 0
			and state.activeBossEnemyId == nil
		then
			state.status = "Won"
			state.endReason = "VictoryWave50"
			result.wonNow = true
		end
	end

	return result
end

return CombatLogic
