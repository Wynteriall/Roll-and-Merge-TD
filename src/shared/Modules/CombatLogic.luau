--!strict
-- Pure deterministic 3-damage-type combat engine, wave spawner, Tech Skills,
-- debuff/aura simulation, and 10s Mob Cap overflow loss logic.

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
		chillTimer = 0,
		freezeTimer = 0,
		acidStacks = 0,
		acidTimer = 0,
		burnDps = 0,
		burnTimer = 0,
		stunTimer = 0,
		rootTimer = 0,
	}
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

function CombatLogic.getTileAttackSpeedMultiplier(state: MatchState, tileIndex: number): number
	local col1, row1 = getTileColRow(tileIndex)
	local bonus = 0

	for otherIdx = 1, GameConfig.GRID_SIZE do
		if otherIdx ~= tileIndex then
			local otherTile = state.tiles[otherIdx]
			if otherTile ~= nil and otherTile.unitId == "C5_Relay" and otherTile.count > 0 then
				local col2, row2 = getTileColRow(otherIdx)
				if math.max(math.abs(col1 - col2), math.abs(row1 - row2)) <= 1 then
					bonus += otherTile.count * GameConfig.RELAY_ADJACENT_AS_BONUS
				end
			end
		end
	end

	local surge = state.tileSurges[tileIndex]
	if surge ~= nil and surge.remaining > 0 then
		bonus += surge.attackSpeedBonus
	end

	bonus = math.min(bonus, GameConfig.MAX_ATTACK_SPEED_BONUS)
	return 1 + bonus
end

local function spawnOneEnemy(state: MatchState): ()
	local baseHp = GameConfig.getWaveEnemyHp(state.wave)
	local isBoss = (state.wave % GameConfig.BOSS_WAVE_INTERVAL == 0)
		and (state.spawnedInWave == GameConfig.ENEMIES_PER_WAVE)
	local maxHp = if isBoss then math.floor(baseHp * GameConfig.BOSS_HP_MULT) else baseHp
	local maxShield = 0
	if isBoss then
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
		baseSpeed = GameConfig.ENEMY_BASE_SPEED,
		totalDistanceTraveled = 0,
		killGold = GameConfig.getEnemyKillGold(state.wave),
		isBoss = isBoss,
		debuffs = CombatLogic.createEnemyDebuffs(),
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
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

local function applyWounded(debuffs: EnemyDebuffState, duration: number): ()
	debuffs.woundedStacks = math.min(GameConfig.WOUNDED_MAX_STACKS, debuffs.woundedStacks + 1)
	debuffs.woundedTimer = math.max(debuffs.woundedTimer, duration)
end

local function applyChill(debuffs: EnemyDebuffState, slowPercent: number, duration: number): ()
	if debuffs.chillTimer <= 0 or slowPercent > debuffs.chillSlow then
		debuffs.chillSlow = slowPercent
		debuffs.chillTimer = duration
	elseif slowPercent == debuffs.chillSlow then
		debuffs.chillTimer = math.max(debuffs.chillTimer, duration)
	end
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

local function applyDamageToEnemy(
	state: MatchState,
	enemy: EnemyState,
	rawDamage: number,
	def: UnitDefinition,
	result: CombatStepResult,
	rng: RngFn?
): (number, boolean)
	local dmg = rawDamage
	local debuffs = enemy.debuffs

	-- Physical amplified by Wounded
	if def.damageType == "Physical" and debuffs.woundedStacks > 0 and debuffs.woundedTimer > 0 then
		dmg *= (1 + debuffs.woundedStacks * GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK)
	end

	-- All damage types amplified by Acid
	if debuffs.acidStacks > 0 and debuffs.acidTimer > 0 then
		dmg *= (1 + debuffs.acidStacks * GameConfig.ACID_ALL_AMP_PER_STACK)
	end

	-- Boss damage multiplier
	if enemy.isBoss then
		dmg *= def.bossDamageMult
	end

	-- Crit roll (applies to Physical, EMP, and Elemental)
	local isCrit = false
	if def.critChance > 0 and sampleRandom01(rng) < def.critChance then
		isCrit = true
		dmg *= def.critMult
	end

	-- Shield absorption (EMP deals empShieldMult to shields; leftover spills to HP)
	local wasAlive = enemy.hp > 0
	local appliedDamage = 0
	if enemy.shield > 0 then
		local shieldMult = if def.damageType == "EMP" then def.empShieldMult else 1.0
		local shieldDamage = dmg * shieldMult
		if shieldDamage <= enemy.shield then
			enemy.shield -= shieldDamage
			appliedDamage = shieldDamage
		else
			local absorbed = enemy.shield
			local remainingBase = (shieldDamage - absorbed) / shieldMult
			enemy.shield = 0
			enemy.hp -= remainingBase
			appliedDamage = absorbed + remainingBase
		end
	else
		enemy.hp -= dmg
		appliedDamage = dmg
	end

	if wasAlive and enemy.hp <= 0 then
		state.gold += enemy.killGold
		table.insert(result.kills, {
			enemyId = enemy.id,
			goldAwarded = enemy.killGold,
		})
	end

	return appliedDamage, isCrit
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
	onHit: ((EnemyState) -> ())?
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
				local applied, isCrit =
					applyDamageToEnemy(state, enemy, rawDamage, def, result, rng)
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

	-- 1. Tick tile surges
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local surge = state.tileSurges[tileIdx]
		if surge ~= nil then
			surge.remaining -= dt
			if surge.remaining <= 0 then
				state.tileSurges[tileIdx] = nil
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

	-- 3. Tick enemy debuff timers, apply active FrostPocket zones, and advance enemies
	local zoneCount = #state.trackZones
	for i = 1, #state.enemies do
		local enemy = state.enemies[i]
		local debuffs = enemy.debuffs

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
			end
		end

		if debuffs.freezeTimer > 0 then
			debuffs.freezeTimer = math.max(0, debuffs.freezeTimer - dt)
		end

		if debuffs.acidTimer > 0 then
			debuffs.acidTimer -= dt
			if debuffs.acidTimer <= 0 then
				debuffs.acidTimer = 0
				debuffs.acidStacks = 0
			end
		end

		if debuffs.burnTimer > 0 then
			debuffs.burnTimer -= dt
			if debuffs.burnTimer <= 0 then
				debuffs.burnTimer = 0
				debuffs.burnDps = 0
			end
		end

		if debuffs.stunTimer > 0 then
			debuffs.stunTimer = math.max(0, debuffs.stunTimer - dt)
		end

		if debuffs.rootTimer > 0 then
			debuffs.rootTimer = math.max(0, debuffs.rootTimer - dt)
		end

		if zoneCount > 0 then
			local sample = TrackGeometry.sampleTrackPosition(enemy.totalDistanceTraveled)
			for zIdx = 1, zoneCount do
				local zone = state.trackZones[zIdx]
				if zone.kind == "FrostPocket" then
					local dx = sample.x - zone.x
					local dz = sample.z - zone.z
					if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
						applyChill(debuffs, zone.slowPercent, zone.slowDuration)
					end
				end
			end
		end

		local isImmobilized = debuffs.freezeTimer > 0
			or debuffs.stunTimer > 0
			or debuffs.rootTimer > 0
		local effectiveSpeed = if isImmobilized
			then 0
			else enemy.baseSpeed * math.max(0, 1 - debuffs.chillSlow)
		enemy.totalDistanceTraveled += effectiveSpeed * dt
	end

	-- 4. Wave cadence timer (capped at MAX_WAVES)
	if state.wave < GameConfig.MAX_WAVES then
		state.nextWaveCountdown -= dt
		if state.nextWaveCountdown <= 0 then
			state.wave += 1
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
			local effectiveAsMult = CombatLogic.getTileAttackSpeedMultiplier(state, tileIdx)
			local upgradeMult = GameConfig.getDamageMultiplierForRarity(def.rarity, state.upgrades)
			local baseDamage = def.damage * upgradeMult
			local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
			local rangeSq = def.range * def.range

			for uIdx = 1, tile.count do
				local unitInst = tile.units[uIdx]
				if unitInst ~= nil then
					if def.energyCost > 0 and def.energyPerSec > 0 then
						unitInst.energy =
							math.min(def.energyCost, unitInst.energy + def.energyPerSec * dt)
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

							if def.energyCost > 0 and unitInst.energy >= def.energyCost then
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
											rng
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
										nil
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
												state.tileSurges[otherIdx] = {
													remaining = GameConfig.RELAY_SURGE_DURATION,
													attackSpeedBonus = GameConfig.RELAY_SURGE_AS_BONUS,
												}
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
										nil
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
											applyChill(
												hitEnemy.debuffs,
												GameConfig.FROST_POCKET_SLOW,
												GameConfig.FROST_POCKET_SLOW_DURATION
											)
										end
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
										rng
									)
									if primaryTarget.hp > 0 then
										applyWounded(primaryTarget.debuffs, woundedDuration)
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
										rng
									)
									local goldProc = 0
									if sampleRandom01(rng) < GameConfig.COLLECTOR_PROC_CHANCE then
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
										nil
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
										rng
									)
									if primaryTarget.hp > 0 then
										applyChill(
											primaryTarget.debuffs,
											GameConfig.COOLANT_CHILL_SLOW,
											GameConfig.COOLANT_CHILL_DURATION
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
								else
									local applied, isCrit = applyDamageToEnemy(
										state,
										primaryTarget,
										baseDamage,
										def,
										result,
										rng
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

								if def.energyCost > 0 and def.energyOnHit > 0 then
									unitInst.energy =
										math.min(def.energyCost, unitInst.energy + def.energyOnHit)
								end
							end
						end
					end
				end
			end
		end
	end

	-- 7. Compact dead enemies
	if #result.kills > 0 then
		compactAliveEnemies(state.enemies)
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
		then
			state.status = "Won"
			state.endReason = "VictoryWave50"
			result.wonNow = true
		end
	end

	return result
end

return CombatLogic
