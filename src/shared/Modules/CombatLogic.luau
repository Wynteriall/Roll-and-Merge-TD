--!strict
-- Pure deterministic wave spawner, enemy movement, unified-target stack combat, and Mob Cap loss logic.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")

type MatchState = MatchTypes.MatchState
type EnemyState = MatchTypes.EnemyState
type ShotEvent = MatchTypes.ShotEvent
type KillEvent = MatchTypes.KillEvent
type CombatStepResult = MatchTypes.CombatStepResult
type UnitId = MatchTypes.UnitId

local CombatLogic = {}

local function makeEmptyResult(): CombatStepResult
	return {
		shots = {},
		kills = {},
		waveStarted = nil,
		waveGoldAwarded = 0,
		lostNow = false,
	}
end

local function spawnOneEnemy(state: MatchState): ()
	local maxHp = GameConfig.getWaveEnemyHp(state.wave)
	local enemy: EnemyState = {
		id = state.nextEnemyId,
		hp = maxHp,
		maxHp = maxHp,
		speed = GameConfig.ENEMY_BASE_SPEED,
		totalDistanceTraveled = 0,
		killGold = GameConfig.getEnemyKillGold(state.wave),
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

function CombatLogic.stepCombat(state: MatchState, dt: number): CombatStepResult
	local result = makeEmptyResult()
	if state.status ~= "Active" or dt <= 0 then
		return result
	end

	-- 1. Advance existing enemies along the oval loop
	for i = 1, #state.enemies do
		local enemy = state.enemies[i]
		enemy.totalDistanceTraveled += enemy.speed * dt
	end

	-- 2. Wave cadence timer
	state.nextWaveCountdown -= dt
	if state.nextWaveCountdown <= 0 then
		state.wave += 1
		state.nextWaveCountdown += GameConfig.WAVE_INTERVAL_SECONDS
		if state.nextWaveCountdown < 0 then
			state.nextWaveCountdown = GameConfig.WAVE_INTERVAL_SECONDS
		end
		local waveGold = GameConfig.getWaveSpawnGold(state.wave)
		state.gold += waveGold
		result.waveStarted = state.wave
		result.waveGoldAwarded = waveGold

		local wasIdle = state.pendingWaveSpawns <= 0
		state.pendingWaveSpawns += GameConfig.ENEMIES_PER_WAVE
		if wasIdle then
			state.spawnCooldown = 0
		end
	end

	-- 3. Staggered enemy spawning
	if state.pendingWaveSpawns > 0 then
		if result.waveStarted == nil then
			state.spawnCooldown -= dt
		end
		while state.pendingWaveSpawns > 0 and state.spawnCooldown <= 1e-6 do
			spawnOneEnemy(state)
			state.pendingWaveSpawns -= 1
			state.spawnCooldown += GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS
			if #state.enemies >= GameConfig.MOB_CAP then
				state.status = "Lost"
				result.lostNow = true
				return result
			end
		end
	end

	if #state.enemies >= GameConfig.MOB_CAP then
		state.status = "Lost"
		result.lostNow = true
		return result
	end

	-- 4. Tick unit attack cooldowns even during empty inter-wave gaps
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[tileIdx]
		if tile ~= nil and tile.attackCooldown > 0 then
			tile.attackCooldown = math.max(0, tile.attackCooldown - dt)
		end
	end

	-- 5. Unified-target stack combat
	local enemyCount = #state.enemies
	if enemyCount > 0 then
		local enemyX = table.create(enemyCount) :: { number }
		local enemyZ = table.create(enemyCount) :: { number }
		for i = 1, enemyCount do
			local sample = TrackGeometry.sampleTrackPosition(state.enemies[i].totalDistanceTraveled)
			enemyX[i] = sample.x
			enemyZ[i] = sample.z
		end

		for tileIdx = 1, GameConfig.GRID_SIZE do
			local tile = state.tiles[tileIdx]
			if tile ~= nil and tile.count > 0 and tile.attackCooldown <= 0 then
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
				local rangeSq = def.range * def.range

				local bestIdx: number? = nil
				local bestDist = -1
				for eIdx = 1, enemyCount do
					local enemy = state.enemies[eIdx]
					if enemy.hp > 0 then
						local dx = enemyX[eIdx] - tilePos.x
						local dz = enemyZ[eIdx] - tilePos.z
						if (dx * dx + dz * dz) <= rangeSq then
							if enemy.totalDistanceTraveled > bestDist then
								bestDist = enemy.totalDistanceTraveled
								bestIdx = eIdx
							end
						end
					end
				end

				if bestIdx ~= nil then
					local target = state.enemies[bestIdx]
					local mult = GameConfig.getDamageMultiplierForRarity(
						def.rarity,
						state.upgrades.BaseDamage,
						state.upgrades.HighTierDamage
					)
					local totalDamage = def.damage * tile.count * mult
					target.hp -= totalDamage
					tile.attackCooldown = 1 / def.attackRate

					table.insert(result.shots, {
						tileIndex = tileIdx,
						enemyId = target.id,
						damage = totalDamage,
						unitId = unitId,
					})

					if target.hp <= 0 then
						state.gold += target.killGold
						table.insert(result.kills, {
							enemyId = target.id,
							goldAwarded = target.killGold,
						})
					end
				end
			end
		end

		if #result.kills > 0 then
			compactAliveEnemies(state.enemies)
		end
	end

	return result
end

return CombatLogic
