--!strict
-- Pure deterministic Boss Chapters (Waves 1-50), Mid-Chapter Mini-Boss Enhanced Pulls,
-- and Defender-only Post-Boss Draft logic.

local EnemyCatalog = require("./EnemyCatalog")
local EnemyModifiers = require("./EnemyModifiers")
local GameConfig = require("./GameConfig")
local EnemyFactory = require("./MatchInternal/EnemyFactory")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchLogic = require("./MatchLogic")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

type BossArchetype = MatchTypes.BossArchetype
type CoreEnemyId = MatchTypes.CoreEnemyId
type EnemyId = MatchTypes.EnemyId
type MatchState = MatchTypes.MatchState
type UnitId = MatchTypes.UnitId
type ActionResult = MatchTypes.ActionResult
type RngFn = MatchTypes.RngFn

export type ResolvedWaveConfig = {
	chapter: number,
	waveInChapter: number,
	primaryTrait: BossArchetype,
	secondaryTrait: BossArchetype,
	enemiesPerWave: number,
	spawnIntervalSeconds: number,
	bossTimerMultiplier: number,
	injectStaticJammers: number,
	rules: EnemyModifiers.ResolvedWaveRules,
}

local BOSS_ENEMY_ID_BY_ARCHETYPE: { [BossArchetype]: CoreEnemyId } = {
	None = "MOB_Drone",
	Colossus = "MOB_Beetle",
	Blitz = "MOB_Skitter",
	Swarm = "MOB_Pod",
	Disruptor = "MOB_Jammer",
}
table.freeze(BOSS_ENEMY_ID_BY_ARCHETYPE)

local ChapterLogic = {}

function ChapterLogic.getChapterForWave(wave: number): number
	local clamped = math.clamp(math.floor(wave), 1, GameConfig.MAX_WAVES)
	return math.floor((clamped - 1) / GameConfig.CHAPTER_SIZE) + 1
end

function ChapterLogic.getChapterArchetype(chapter: number): BossArchetype
	local maxChapters = #GameConfig.CHAPTER_ARCHETYPES
	local idx = math.clamp(math.floor(chapter), 1, maxChapters)
	local archetype: BossArchetype = GameConfig.CHAPTER_ARCHETYPES[idx]
	return archetype
end

function ChapterLogic.getSecondaryArchetype(primary: BossArchetype): BossArchetype
	return EnemyModifiers.getSecondaryArchetype(primary)
end

function ChapterLogic.getActiveChapterTraits(
	state: MatchState,
	waveOverride: number?
): (BossArchetype, BossArchetype)
	local wave = if waveOverride ~= nil then waveOverride else math.max(1, state.wave)
	local chapter = ChapterLogic.getChapterForWave(wave)
	local primary: BossArchetype = ChapterLogic.getChapterArchetype(chapter)
	local secondary: BossArchetype = if EnemyModifiers.getTier(
			state.activeModifiers,
			"MOD_DualTrait"
		) > 0
		then EnemyModifiers.getSecondaryArchetype(primary)
		else "None"
	return primary, secondary
end

function ChapterLogic.getArchetypeStats(archetype: BossArchetype): {
	title: string,
	hpMult: number,
	speedMult: number,
	shieldRatio: number,
	timerSeconds: number,
	counterHint: string,
}
	if archetype == "Blitz" then
		return GameConfig.BOSS_ARCHETYPE_STATS.Blitz
	elseif archetype == "Swarm" then
		return GameConfig.BOSS_ARCHETYPE_STATS.Swarm
	elseif archetype == "Disruptor" then
		return GameConfig.BOSS_ARCHETYPE_STATS.Disruptor
	end
	return GameConfig.BOSS_ARCHETYPE_STATS.Colossus
end

function ChapterLogic.getCounterHint(archetype: BossArchetype): string
	if archetype == "None" then
		return ""
	end
	return ChapterLogic.getArchetypeStats(archetype).counterHint
end

function ChapterLogic.getBossTitle(archetype: BossArchetype): string
	if archetype == "None" then
		return ""
	end
	return ChapterLogic.getArchetypeStats(archetype).title
end

function ChapterLogic.syncChapterForecast(state: MatchState, waveOverride: number?): ()
	local wave = if waveOverride ~= nil then waveOverride else math.max(1, state.wave)
	local chapter = ChapterLogic.getChapterForWave(wave)
	local primary: BossArchetype, secondary: BossArchetype =
		ChapterLogic.getActiveChapterTraits(state, wave)
	state.chapter = chapter
	state.upcomingBossArchetype = primary
	state.secondaryBossArchetype = secondary
	state.upcomingBossWave = math.min(GameConfig.MAX_WAVES, chapter * GameConfig.CHAPTER_SIZE)
end

function ChapterLogic.resolveWaveConfig(state: MatchState, wave: number): ResolvedWaveConfig
	local clampedWave = math.max(1, math.floor(wave))
	local chapter = ChapterLogic.getChapterForWave(clampedWave)
	local waveInChapter = ((clampedWave - 1) % GameConfig.CHAPTER_SIZE) + 1
	local primaryTrait: BossArchetype, secondaryTrait: BossArchetype =
		ChapterLogic.getActiveChapterTraits(state, clampedWave)
	local rules = EnemyModifiers.resolveWaveRules(state.enemyCurve, state.activeModifiers)

	local baseEnemies = GameConfig.ENEMIES_PER_WAVE
	local intervalMult = rules.spawnIntervalMult
	if waveInChapter >= 6 and waveInChapter <= 9 then
		if primaryTrait == "Colossus" then
			baseEnemies = 8
		elseif primaryTrait == "Swarm" or secondaryTrait == "Swarm" then
			baseEnemies = 12
		end
		if primaryTrait == "Blitz" or secondaryTrait == "Blitz" then
			intervalMult *= 0.85
		end
	end

	local density = math.max(0.25, rules.spawnDensityMultiplier)
	local enemiesPerWave = math.max(1, math.floor(baseEnemies * density + 0.5))
	local spawnIntervalSeconds =
		math.max(0.15, GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS * intervalMult / density)

	return {
		chapter = chapter,
		waveInChapter = waveInChapter,
		primaryTrait = primaryTrait,
		secondaryTrait = secondaryTrait,
		enemiesPerWave = enemiesPerWave,
		spawnIntervalSeconds = spawnIntervalSeconds,
		bossTimerMultiplier = rules.bossTimerMultiplier,
		injectStaticJammers = rules.injectStaticJammers,
		rules = rules,
	}
end

local function appendEligiblePool(
	out: { EnemyId },
	seen: { [EnemyId]: boolean },
	source: { EnemyId },
	wave: number
): ()
	for i = 1, #source do
		local id = source[i]
		if not seen[id] then
			local def = EnemyCatalog.tryGet(id)
			if def ~= nil and def.minWave <= wave then
				seen[id] = true
				table.insert(out, id)
			end
		end
	end
end

function ChapterLogic.planWaveEnemySpawn(
	state: MatchState,
	wave: number,
	spawnIndex: number,
	totalSpawns: number
): EnemyFactory.EnemySpawnParams
	local clampedWave = math.max(1, math.floor(wave))
	local waveCfg = ChapterLogic.resolveWaveConfig(state, clampedWave)
	local baseHp = GameConfig.getWaveEnemyHp(clampedWave)
	local baseKillGold = GameConfig.getEnemyKillGold(clampedWave)

	local isChapterBoss = (clampedWave % GameConfig.CHAPTER_SIZE == 0)
		and (spawnIndex == totalSpawns)
	local isMiniBoss = not isChapterBoss
		and (clampedWave % GameConfig.BOSS_WAVE_INTERVAL == 0)
		and (spawnIndex == totalSpawns)

	if isChapterBoss then
		local primaryTrait: BossArchetype = waveCfg.primaryTrait
		local stats = ChapterLogic.getArchetypeStats(primaryTrait)
		local bossHp = math.floor(baseHp * stats.hpMult)
		local bossShield = math.floor(bossHp * stats.shieldRatio)
		local bossEnemyId: CoreEnemyId = BOSS_ENEMY_ID_BY_ARCHETYPE[primaryTrait]
			or "MOB_Drone" :: CoreEnemyId

		local spawn: EnemyFactory.EnemySpawnParams = {
			enemyId = bossEnemyId,
			hp = bossHp,
			shield = bossShield,
			baseSpeed = GameConfig.ENEMY_BASE_SPEED * stats.speedMult,
			killGold = baseKillGold,
			mobCapWeight = 1,
			isBoss = true,
			isMiniBoss = false,
			isChapterBoss = true,
			isElite = false,
			bossChapter = waveCfg.chapter,
			bossArchetype = primaryTrait,
			secondaryBossArchetype = waveCfg.secondaryTrait,
			disruptorCooldown = if primaryTrait == "Disruptor"
				then GameConfig.DISRUPTOR_SILENCE_INTERVAL
				else 0,
			specialization = if bossShield > 0 then "Shielded" else "Basic",
		}
		EnemyModifiers.applyToEnemySpawn(spawn, state.enemyCurve, state.activeModifiers)
		return spawn
	end

	if isMiniBoss then
		local miniHp = math.floor(baseHp * GameConfig.BOSS_HP_MULT)
		local miniShield = math.floor(miniHp * GameConfig.BOSS_SHIELD_RATIO)
		local spawn: EnemyFactory.EnemySpawnParams = {
			enemyId = "MOB_Aegis",
			hp = miniHp,
			shield = miniShield,
			baseSpeed = GameConfig.ENEMY_BASE_SPEED,
			killGold = baseKillGold,
			mobCapWeight = 1,
			isBoss = true,
			isMiniBoss = true,
			isChapterBoss = false,
			isElite = false,
			bossArchetype = "None",
			secondaryBossArchetype = "None",
			disruptorCooldown = 0,
			specialization = if miniShield > 0 then "Shielded" else "Basic",
		}
		EnemyModifiers.applyToEnemySpawn(spawn, state.enemyCurve, state.activeModifiers)
		return spawn
	end

	local waveInChapter = waveCfg.waveInChapter
	local primaryTrait: BossArchetype = waveCfg.primaryTrait
	local secondaryTrait: BossArchetype = waveCfg.secondaryTrait
	local enemyId: EnemyId = "MOB_Drone"
	local isElite = false

	if clampedWave <= 2 then
		enemyId = "MOB_Drone"
	elseif clampedWave == 3 then
		enemyId = if spawnIndex % 3 == 0 then "MOB_Aegis" else "MOB_Drone"
	elseif clampedWave <= 5 then
		if spawnIndex % 3 == 0 then
			enemyId = "MOB_Aegis"
		elseif spawnIndex % 4 == 0 then
			enemyId = "MOB_Beetle"
		else
			enemyId = "MOB_Drone"
		end
	elseif waveInChapter >= 6 and waveInChapter <= 9 then
		local isEliteSlot = (spawnIndex == totalSpawns)
			or (waveInChapter >= 8 and spawnIndex == math.floor(totalSpawns * 0.5))

		if isEliteSlot then
			isElite = true
			if
				waveCfg.injectStaticJammers > 0
				and (spawnIndex == totalSpawns or waveCfg.injectStaticJammers >= 2)
			then
				enemyId = "MOB_Jammer"
			else
				local eliteCandidates: { EnemyId } = {}
				local seen: { [EnemyId]: boolean } = {}
				appendEligiblePool(
					eliteCandidates,
					seen,
					EnemyCatalog.getChapterPool(primaryTrait).elite,
					clampedWave
				)
				if secondaryTrait ~= "None" then
					appendEligiblePool(
						eliteCandidates,
						seen,
						EnemyCatalog.getChapterPool(secondaryTrait).elite,
						clampedWave
					)
				end
				if #eliteCandidates > 0 then
					local idx = ((spawnIndex + clampedWave) % #eliteCandidates) + 1
					enemyId = eliteCandidates[idx]
				else
					enemyId = "MOB_Aegis"
				end
			end
		else
			local normalCandidates: { EnemyId } = {}
			local seen: { [EnemyId]: boolean } = {}
			appendEligiblePool(
				normalCandidates,
				seen,
				EnemyCatalog.getChapterPool(primaryTrait).normal,
				clampedWave
			)
			if secondaryTrait ~= "None" then
				appendEligiblePool(
					normalCandidates,
					seen,
					EnemyCatalog.getChapterPool(secondaryTrait).normal,
					clampedWave
				)
			end
			if spawnIndex % 3 == 0 and primaryTrait ~= "Swarm" and primaryTrait ~= "Disruptor" then
				enemyId = "MOB_Aegis"
			elseif #normalCandidates > 0 then
				local ord = if primaryTrait ~= "Swarm" and primaryTrait ~= "Disruptor"
					then spawnIndex - math.floor((spawnIndex - 1) / 3)
					else spawnIndex
				enemyId = normalCandidates[((ord - 1) % #normalCandidates) + 1]
			end
		end
	else
		if spawnIndex % 3 == 0 then
			enemyId = "MOB_Aegis"
		else
			local normalCandidates: { EnemyId } = {}
			local seen: { [EnemyId]: boolean } = {}
			appendEligiblePool(
				normalCandidates,
				seen,
				EnemyCatalog.getChapterPool(primaryTrait).normal,
				clampedWave
			)
			if #normalCandidates > 0 then
				local ord = spawnIndex - math.floor((spawnIndex - 1) / 3)
				enemyId = normalCandidates[((ord - 1) % #normalCandidates) + 1]
			end
		end
	end

	local def = EnemyCatalog.get(enemyId)
	local hp = math.max(1, math.floor(baseHp * def.hpFactor))
	if isElite and def.category ~= "Elite" then
		hp = math.floor(hp * GameConfig.ELITE_HP_MULT)
	end

	local speedFactor = def.speedFactor
	local shieldRatio = def.shieldRatio
	if waveInChapter >= 6 and waveInChapter <= 9 then
		if primaryTrait == "Colossus" then
			hp = math.floor(hp * 1.18)
			if enemyId == "MOB_Aegis" then
				shieldRatio *= 1.25
			end
		end
		if primaryTrait == "Blitz" or secondaryTrait == "Blitz" then
			speedFactor *= 1.12
		end
	end

	local shield = if shieldRatio > 0 then math.floor(hp * shieldRatio) else 0
	local killGold = if def.goldFactor > 0
		then math.max(1, math.floor(baseKillGold * def.goldFactor))
		else 0
	local mobCapWeight = if isElite then def.eliteMobCapWeight else def.mobCapWeight
	local splitCount = if isElite and def.eliteSplitCount > 0
		then def.eliteSplitCount
		else def.onDeathSplitCount
	local jammerCooldown = if def.canStaticPulse then GameConfig.JAMMER_INITIAL_COOLDOWN else 0

	local spawn: EnemyFactory.EnemySpawnParams = {
		enemyId = def.id,
		hp = hp,
		shield = shield,
		baseSpeed = GameConfig.ENEMY_BASE_SPEED * speedFactor,
		killGold = killGold,
		mobCapWeight = mobCapWeight,
		isBoss = false,
		isMiniBoss = false,
		isChapterBoss = false,
		isElite = isElite,
		bossArchetype = "None",
		secondaryBossArchetype = "None",
		disruptorCooldown = 0,
		onDeathSplitEnemyId = def.onDeathSplitEnemyId,
		onDeathSplitCount = splitCount,
		jammerCooldown = jammerCooldown,
		specialization = def.specialization,
	}
	EnemyModifiers.applyToEnemySpawn(spawn, state.enemyCurve, state.activeModifiers)
	return spawn
end

local CACHED_DEFENDER_POOL: { UnitId } = {}
do
	local allIds = UnitCatalog.getOrderedIds()
	for i = 1, #allIds do
		local unitId: UnitId = allIds[i] :: any
		local def = UnitCatalog.get(unitId)
		if def.rarity ~= "Champion" then
			table.insert(CACHED_DEFENDER_POOL, unitId)
		end
	end
end
table.freeze(CACHED_DEFENDER_POOL)

local function rollDefender(rng: RngFn?, exclude: { [UnitId]: boolean }?): UnitId
	local pool = CACHED_DEFENDER_POOL
	local candidates: { UnitId } = {}
	for i = 1, #pool do
		local id: UnitId = pool[i] :: any
		if exclude == nil or not exclude[id] then
			table.insert(candidates, id)
		end
	end
	if #candidates == 0 then
		candidates = pool
	end
	local idx =
		math.clamp(math.floor(MatchUtil.sampleRandom01(rng) * #candidates) + 1, 1, #candidates)
	local chosen: UnitId = candidates[idx] :: any
	return chosen
end

function ChapterLogic.grantMiniBossEnhancedPull(state: MatchState, rng: RngFn?): (UnitId?, number)
	local chapter = ChapterLogic.getChapterForWave(math.max(1, state.wave))
	local archetype: BossArchetype = ChapterLogic.getChapterArchetype(chapter) :: any
	local counters = UnitCatalog.getSoftCounters(archetype, "Epic")
	local chosen: UnitId
	if #counters > 0 then
		local idx =
			math.clamp(math.floor(MatchUtil.sampleRandom01(rng) * #counters) + 1, 1, #counters)
		chosen = counters[idx]
	else
		chosen = "C1_Trooper" :: UnitId
	end
	local placedIdx = MatchLogic.placeUnitOrGrantDice(state, chosen, GameConfig.SUMMON_COST)
	if placedIdx ~= nil then
		return chosen, 0
	end
	return nil, GameConfig.SUMMON_COST
end

function ChapterLogic.openPostBossDraft(state: MatchState, defeatedChapter: number, rng: RngFn?): ()
	local nextChapter =
		math.min(math.floor(GameConfig.MAX_WAVES / GameConfig.CHAPTER_SIZE), defeatedChapter + 1)
	local nextArchetype: BossArchetype = ChapterLogic.getChapterArchetype(nextChapter)

	-- Announce upcoming Chapter Boss BEFORE the draft screen opens
	state.chapter = nextChapter
	state.upcomingBossArchetype = nextArchetype
	state.secondaryBossArchetype = if EnemyModifiers.getTier(
			state.activeModifiers,
			"MOD_DualTrait"
		) > 0
		then EnemyModifiers.getSecondaryArchetype(nextArchetype)
		else "None"
	state.upcomingBossWave = math.min(GameConfig.MAX_WAVES, nextChapter * GameConfig.CHAPTER_SIZE)

	local choices: { UnitId } = {}
	local picked: { [UnitId]: boolean } = {}
	for _ = 1, GameConfig.POST_BOSS_DRAFT_CHOICES do
		local unitId: UnitId = rollDefender(rng, picked)
		picked[unitId] = true
		table.insert(choices, unitId)
	end

	state.pendingDraft = {
		chapter = defeatedChapter,
		choices = choices,
		remainingSeconds = GameConfig.POST_BOSS_DRAFT_TIMEOUT_SECONDS,
		upcomingBossArchetype = nextArchetype,
	}
end

function ChapterLogic.selectDraftPick(state: MatchState, choiceIndex: number): ActionResult
	if state.status ~= "Active" then
		return { ok = false, reason = "MatchNotActive" }
	end
	local draft = state.pendingDraft
	if draft == nil then
		return { ok = false, reason = "NoPendingDraft" }
	end
	if
		choiceIndex < 1
		or choiceIndex > #draft.choices
		or math.floor(choiceIndex) ~= choiceIndex
	then
		return { ok = false, reason = "InvalidDraftChoice" }
	end

	local chosenUnit: UnitId = draft.choices[choiceIndex]
	local def = GameConfig.getUnitDef(chosenUnit)
	if def.rarity == "Champion" then
		return { ok = false, reason = "ChampionsNotDraftable" }
	end

	local placedIdx = MatchLogic.placeUnitOrGrantDice(state, chosenUnit, GameConfig.SUMMON_COST)
	state.pendingDraft = nil
	if state.activeBossEnemyId == nil and state.wave > draft.chapter * GameConfig.CHAPTER_SIZE then
		ChapterLogic.syncChapterForecast(state, state.wave)
	end
	return {
		ok = true,
		tileIndex = placedIdx,
		unitId = chosenUnit,
	}
end

return table.freeze(ChapterLogic)
