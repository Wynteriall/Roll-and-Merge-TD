--!strict
-- Pure internal wave pacing, enemy spawning, draft timeout, bounty stepping,
-- Chapter Boss lethal timer, 10s Mob Cap overflow loss, and Wave 50 victory checks.

local BountyMissionLogic = require("../BountyMissionLogic")
local ChapterLogic = require("../ChapterLogic")
local GameConfig = require("../GameConfig")
local EnemyFactory = require("../MatchInternal/EnemyFactory")
local MatchTypes = require("../MatchTypes")

type BossArchetype = MatchTypes.BossArchetype
type CombatStepResult = MatchTypes.CombatStepResult
type EnemyState = MatchTypes.EnemyState
type MatchState = MatchTypes.MatchState

local WaveDirector = {}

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
	local bossArchetype: BossArchetype = "None"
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

	local enemy = EnemyFactory.spawnEnemy(state, {
		hp = maxHp,
		shield = maxShield,
		baseSpeed = baseSpeed,
		killGold = GameConfig.getEnemyKillGold(state.wave),
		isBoss = isBoss,
		isMiniBoss = isMiniBoss,
		isChapterBoss = isChapterBoss,
		bossChapter = bossChapter,
		bossArchetype = bossArchetype,
		disruptorCooldown = disruptorCooldown,
		specialization = if maxShield > 0 then "Shielded" else "Basic",
	})

	if isChapterBoss then
		local stats = ChapterLogic.getArchetypeStats(bossArchetype)
		state.activeBossEnemyId = enemy.id
		state.bossTimerRemaining = stats.timerSeconds
		state.bossTimerMax = stats.timerSeconds

		if bossArchetype == "Swarm" then
			local addHp = math.max(10, math.floor(baseHp * 0.45))
			for a = 1, GameConfig.SWARM_BOSS_ADD_COUNT do
				EnemyFactory.spawnEnemy(state, {
					hp = addHp,
					shield = 0,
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
				})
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

	-- Staggered enemy spawning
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

	-- 10s Mob Cap overflow countdown & Wave-50 Victory check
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
end

return table.freeze(WaveDirector)
