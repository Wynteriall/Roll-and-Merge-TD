--!strict
-- Pure internal wave pacing, enemy spawning, draft timeout, bounty stepping,
-- Chapter Boss lethal timer, 10s Mob Cap overflow loss, and Wave 50 victory checks.

local BountyMissionLogic = require("../BountyMissionLogic")
local ChapterLogic = require("../ChapterLogic")
local CombatTelemetry = require("../CombatTelemetry")
local EnemyCatalog = require("../EnemyCatalog")
local EnemyModifiers = require("../EnemyModifiers")
local GameConfig = require("../GameConfig")
local EnemyFactory = require("../MatchInternal/EnemyFactory")
local MatchTypes = require("../MatchTypes")

type CombatStepResult = MatchTypes.CombatStepResult
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState

local WaveDirector = {}

local function spawnOneEnemy(state: MatchState, waveCfg: ChapterLogic.ResolvedWaveConfig): ()
	local totalSpawns =
		math.max(waveCfg.enemiesPerWave, state.spawnedInWave + state.pendingWaveSpawns)
	local params =
		ChapterLogic.planWaveEnemySpawn(state, state.wave, state.spawnedInWave, totalSpawns)
	local enemy = EnemyFactory.spawnEnemy(state, params)

	if enemy.isMiniBoss or enemy.isChapterBoss then
		CombatTelemetry.beginBossEncounter(state.telemetry)
	end

	if enemy.isChapterBoss then
		local primaryTrait: MatchTypes.BossArchetype = enemy.bossArchetype
			or "Colossus" :: MatchTypes.BossArchetype
		local stats = ChapterLogic.getArchetypeStats(primaryTrait)
		local timerSeconds =
			math.max(10, math.floor(stats.timerSeconds * waveCfg.bossTimerMultiplier))
		state.activeBossEnemyId = enemy.id
		state.bossTimerRemaining = timerSeconds
		state.bossTimerMax = timerSeconds

		if primaryTrait == "Swarm" or enemy.secondaryBossArchetype == "Swarm" then
			local broodDef = EnemyCatalog.get("MOB_Broodling")
			local addHp = math.max(
				10,
				math.floor(GameConfig.getWaveEnemyHp(math.max(1, state.wave)) * broodDef.hpFactor)
			)
			for a = 1, GameConfig.SWARM_BOSS_ADD_COUNT do
				local addParams: EnemyFactory.EnemySpawnParams = {
					enemyId = broodDef.id,
					hp = addHp,
					shield = 0,
					baseSpeed = GameConfig.ENEMY_BASE_SPEED * broodDef.speedFactor,
					totalDistanceTraveled = a * 1.5,
					killGold = 0,
					mobCapWeight = broodDef.mobCapWeight,
					isBoss = false,
					isMiniBoss = false,
					isChapterBoss = false,
					isElite = false,
					isBossSummoned = true,
					bossArchetype = "None",
					secondaryBossArchetype = "None",
					disruptorCooldown = 0,
					specialization = broodDef.specialization,
				}
				EnemyModifiers.applyToEnemySpawn(addParams, state.enemyCurve, state.activeModifiers)
				EnemyFactory.spawnEnemy(state, addParams)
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

function WaveDirector.stepDraftTimeout(state: MatchState, dt: number): ()
	if state.pendingDraft == nil then
		return
	end
	state.pendingDraft.remainingSeconds -= dt
	if state.pendingDraft.remainingSeconds <= 0 then
		local draftRes = ChapterLogic.selectDraftPick(state, 1)
		if draftRes.ok and draftRes.tileIndex ~= nil then
			state.aurasDirty = true
		end
	end
end

function WaveDirector.stepWavesAndSpawns(
	state: MatchState,
	dt: number,
	result: CombatStepResult
): ()
	-- Wave cadence timer (capped at MAX_WAVES)
	if state.wave < GameConfig.MAX_WAVES then
		state.nextWaveCountdown -= dt
		if state.nextWaveCountdown <= 0 then
			state.wave += 1
			CombatTelemetry.beginWave(state.telemetry, state.wave)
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

			local waveCfg = ChapterLogic.resolveWaveConfig(state, state.wave)
			local wasIdle = state.pendingWaveSpawns <= 0
			state.pendingWaveSpawns += waveCfg.enemiesPerWave
			state.spawnedInWave = 0
			if wasIdle then
				state.spawnCooldown = 0
			end
		end
	else
		state.nextWaveCountdown = 0
	end

	-- Staggered enemy spawning
	if state.pendingWaveSpawns > 0 then
		if result.waveStarted == nil then
			state.spawnCooldown -= dt
		end
		local waveCfg = ChapterLogic.resolveWaveConfig(state, math.max(1, state.wave))
		while state.pendingWaveSpawns > 0 and state.spawnCooldown <= 1e-6 do
			state.spawnedInWave += 1
			state.pendingWaveSpawns -= 1
			spawnOneEnemy(state, waveCfg)
			state.spawnCooldown += waveCfg.spawnIntervalSeconds
		end
	end
end

function WaveDirector.stepPostCombat(state: MatchState, dt: number, result: CombatStepResult): ()
	-- Compact dead enemies & step active Bounty
	if #result.kills > 0 then
		compactAliveEnemies(state.enemies)
	end
	BountyMissionLogic.stepBounty(state, dt, result.kills)

	-- Chapter Boss lethal timer
	if state.activeBossEnemyId ~= nil then
		state.bossTimerRemaining = math.max(0, state.bossTimerRemaining - dt)
		if state.bossTimerRemaining <= 0 then
			state.status = "Lost"
			state.endReason = "BossTimer"
			result.lostNow = true
			return
		end
	end

	-- 10s Mob Cap overflow countdown (weighted by EnemyCatalog.getMobCapWeight) & Wave-50 Victory check
	local mobCapLoad = EnemyCatalog.computeMobCapLoad(state.enemies)
	if mobCapLoad >= GameConfig.MOB_CAP then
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
end

return table.freeze(WaveDirector)
