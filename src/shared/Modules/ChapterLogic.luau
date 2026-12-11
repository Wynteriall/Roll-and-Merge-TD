--!strict
-- Pure deterministic Boss Chapters (Waves 1-50), Mid-Chapter Mini-Boss Enhanced Pulls,
-- and Defender-only Post-Boss Draft logic.

local GameConfig = require("./GameConfig")
local MatchLogic = require("./MatchLogic")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

type BossArchetype = MatchTypes.BossArchetype
type MatchState = MatchTypes.MatchState
type UnitId = MatchTypes.UnitId
type ActionResult = MatchTypes.ActionResult
type RngFn = MatchTypes.RngFn

local ChapterLogic = {}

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
	state.chapter = chapter
	state.upcomingBossArchetype = ChapterLogic.getChapterArchetype(chapter)
	state.upcomingBossWave = math.min(GameConfig.MAX_WAVES, chapter * GameConfig.CHAPTER_SIZE)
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

local CHAPTER_COUNTER_UNIT: { [BossArchetype]: UnitId } = table.freeze({
	None = "C1_Trooper" :: UnitId,
	Colossus = "C2_Marksman" :: UnitId,
	Blitz = "C6_Coolant" :: UnitId,
	Swarm = "C4_Scatter" :: UnitId,
	Disruptor = "C2_Marksman" :: UnitId,
})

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
	local idx = math.clamp(math.floor(sampleRandom01(rng) * #candidates) + 1, 1, #candidates)
	local chosen: UnitId = candidates[idx] :: any
	return chosen
end

function ChapterLogic.grantMiniBossEnhancedPull(state: MatchState, _rng: RngFn?): (UnitId?, number)
	local chapter = ChapterLogic.getChapterForWave(math.max(1, state.wave))
	local archetype: BossArchetype = ChapterLogic.getChapterArchetype(chapter) :: any
	local chosen: UnitId = CHAPTER_COUNTER_UNIT[archetype] or ("C1_Trooper" :: UnitId)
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
