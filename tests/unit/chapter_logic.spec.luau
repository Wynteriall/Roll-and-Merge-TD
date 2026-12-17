--!strict

local frktest = require("../vendor/frktest/frktest")
local ChapterLogic = require("../../src/shared/Modules/ChapterLogic")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")

local test = frktest.test
local check = frktest.assert.check

local function makeConstRng(value: number): () -> number
	return function(): number
		return value
	end
end

test.suite("ChapterLogic", function()
	test.case(
		"organizes Waves 1-50 into 5 Chapters of 10 waves with early Boss archetype announcements",
		function()
			check.equal(ChapterLogic.getChapterForWave(1), 1)
			check.equal(ChapterLogic.getChapterForWave(10), 1)
			check.equal(ChapterLogic.getChapterForWave(11), 2)
			check.equal(ChapterLogic.getChapterForWave(25), 3)
			check.equal(ChapterLogic.getChapterForWave(40), 4)
			check.equal(ChapterLogic.getChapterForWave(50), 5)

			check.equal(ChapterLogic.getChapterArchetype(1), "Colossus")
			check.equal(ChapterLogic.getChapterArchetype(2), "Blitz")
			check.equal(ChapterLogic.getChapterArchetype(3), "Swarm")
			check.equal(ChapterLogic.getChapterArchetype(4), "Disruptor")
			check.equal(ChapterLogic.getChapterArchetype(5), "Colossus")

			local state = MatchLogic.createInitialState()
			check.equal(state.chapter, 1)
			check.equal(state.upcomingBossArchetype, "Colossus")
			check.equal(state.upcomingBossWave, 10)
			check.is_true(#ChapterLogic.getCounterHint("Blitz") > 0)
		end
	)

	test.case(
		"Wave 5 Mini-Boss grants immediate Enhanced Pull Defender without starting lethal BossTimer",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 4
			state.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				CombatLogic.step(state, 0.5, makeConstRng(0.25))
			end
			check.equal(state.wave, 5)
			local miniBoss = state.enemies[10]
			check.is_true(miniBoss ~= nil)
			check.is_true(miniBoss.isMiniBoss)
			check.is_false(miniBoss.isChapterBoss)
			check.equal(state.bossTimerRemaining, 0)

			-- Kill the Mini-Boss cleanly -> grants Enhanced Pull onto the board
			local unitsBefore = MatchLogic.getTotalBoardUnits(state)
			miniBoss.hp = 1
			miniBoss.shield = 0
			miniBoss.debuffs.burnDps = 50
			miniBoss.debuffs.burnTimer = 1.0
			local step = CombatLogic.step(state, 0.1, makeConstRng(0.25))
			check.is_true(step.miniBossRewardUnitId ~= nil)
			check.equal(MatchLogic.getTotalBoardUnits(state), unitsBefore + 1)
		end
	)

	test.case(
		"Chapter Boss starts lethal BossTimer and triggers Lost with BossTimer endReason on expiry",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 9
			state.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				CombatLogic.step(state, 0.5, makeConstRng(0.5))
			end
			check.equal(state.wave, 10)
			check.is_true(state.activeBossEnemyId ~= nil)
			check.is_true(state.bossTimerRemaining > 0)

			-- Let timer expire completely -> Lost with BossTimer
			local stepLose = CombatLogic.step(
				state,
				GameConfig.CHAPTER_BOSS_TIMER_SECONDS + 1,
				makeConstRng(0.5)
			)
			check.is_true(stepLose.lostNow)
			check.equal(state.status, "Lost")
			check.equal(state.endReason, "BossTimer")
			check.equal(state.bossTimerRemaining, 0)
		end
	)

	test.case(
		"defeating Wave 10 Chapter Boss opens Defender-only Post-Boss Draft with validation and timeout auto-pick",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 9
			state.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				CombatLogic.step(state, 0.5, makeConstRng(0.2))
			end
			local bossId = state.activeBossEnemyId
			check.is_true(bossId ~= nil)

			-- Find and defeat Chapter 1 Boss
			for _, enemy in ipairs(state.enemies) do
				if enemy.id == bossId then
					enemy.hp = 1
					enemy.shield = 0
					enemy.debuffs.burnDps = 100
					enemy.debuffs.burnTimer = 1.0
					break
				end
			end
			local step = CombatLogic.step(state, 0.1, makeConstRng(0.2))
			check.equal(step.chapterBossDefeated, 1)
			check.equal(state.activeBossEnemyId, nil)
			check.equal(state.bossTimerRemaining, 0)

			-- Draft opened with 3 Defender-only choices and announces Chapter 2 (Blitz) early!
			local draft = state.pendingDraft
			check.is_true(draft ~= nil)
			if draft ~= nil then
				check.equal(#draft.choices, GameConfig.POST_BOSS_DRAFT_CHOICES)
				check.equal(draft.upcomingBossArchetype, "Blitz")
				for _, unitId in ipairs(draft.choices) do
					local def = GameConfig.getUnitDef(unitId)
					check.is_true(def.rarity ~= "Champion")
				end
			end

			-- Invalid choice index rejected
			local badRes = ChapterLogic.selectDraftPick(state, 99)
			check.is_false(badRes.ok)
			check.is_true(state.pendingDraft ~= nil)

			-- Valid pick places unit and clears draft
			local unitsBefore = MatchLogic.getTotalBoardUnits(state)
			local pickRes = ChapterLogic.selectDraftPick(state, 2)
			check.is_true(pickRes.ok)
			check.equal(state.pendingDraft, nil)
			check.equal(MatchLogic.getTotalBoardUnits(state), unitsBefore + 1)

			-- Verify timeout auto-pick safety
			ChapterLogic.openPostBossDraft(state, 2, makeConstRng(0.5))
			check.is_true(state.pendingDraft ~= nil)
			local unitsBeforeTimeout = MatchLogic.getTotalBoardUnits(state)
			CombatLogic.step(
				state,
				GameConfig.POST_BOSS_DRAFT_TIMEOUT_SECONDS + 0.5,
				makeConstRng(0.5)
			)
			check.equal(state.pendingDraft, nil)
			check.equal(MatchLogic.getTotalBoardUnits(state), unitsBeforeTimeout + 1)
		end
	)

	test.case(
		"Wave 50 Victory triggers only after Wave 50 Chapter Boss and all Wave 50 enemies are defeated",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 49
			state.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				CombatLogic.step(state, 0.5, makeConstRng(0.5))
			end
			check.equal(state.wave, 50)
			check.is_true(state.activeBossEnemyId ~= nil)
			check.equal(state.status, "Active")

			-- Kill all non-boss enemies first: must NOT win while Wave 50 Boss lives
			for _, enemy in ipairs(state.enemies) do
				if not enemy.isChapterBoss then
					enemy.hp = 1
					enemy.shield = 0
					enemy.debuffs.burnDps = 100
					enemy.debuffs.burnTimer = 1.0
				end
			end
			local stepMid = CombatLogic.step(state, 0.1, makeConstRng(0.5))
			check.is_false(stepMid.wonNow)
			check.equal(state.status, "Active")

			-- Now defeat Wave 50 Chapter Boss -> VictoryWave50!
			for _, enemy in ipairs(state.enemies) do
				enemy.hp = 1
				enemy.shield = 0
				enemy.debuffs.burnDps = 100
				enemy.debuffs.burnTimer = 1.0
			end
			local stepWin = CombatLogic.step(state, 0.1, makeConstRng(0.5))
			check.is_true(stepWin.wonNow)
			check.equal(state.status, "Won")
			check.equal(state.endReason, "VictoryWave50")
			check.equal(state.pendingDraft, nil)
		end
	)

	test.case(
		"Chapter Boss surviving past Wave 11 rollover keeps Chapter 1 forecast, payout, and Draft",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 9
			state.nextWaveCountdown = 0.5
			-- Step into Wave 10 and spawn Ch 1 Colossus Boss
			for _ = 1, 12 do
				CombatLogic.step(state, 0.5, makeConstRng(0.5))
			end
			check.equal(state.wave, 10)
			check.equal(state.chapter, 1)
			check.equal(state.upcomingBossArchetype, "Colossus")
			check.is_true(state.activeBossEnemyId ~= nil)

			-- Advance past Wave 10 -> 11 rollover while Ch 1 Boss is still alive
			for _ = 1, 20 do
				CombatLogic.step(state, 0.5, makeConstRng(0.5))
			end
			check.is_true(state.wave >= 11)
			check.equal(state.chapter, 1)
			check.equal(state.upcomingBossArchetype, "Colossus")
			check.is_true(state.activeBossEnemyId ~= nil)

			-- Defeat Ch 1 Boss on Wave 11+ -> pays Ch 1 gold and opens Ch 1 -> Ch 2 Draft
			state.gold = 0
			local bossKillGold = 0
			for _, enemy in ipairs(state.enemies) do
				if enemy.isChapterBoss then
					bossKillGold = enemy.killGold
					enemy.hp = 1
					enemy.shield = 0
					enemy.debuffs.burnDps = 100
					enemy.debuffs.burnTimer = 1.0
				end
			end
			local stepKill = CombatLogic.step(state, 0.1, makeConstRng(0.5))
			check.equal(stepKill.chapterBossDefeated, 1)
			check.equal(state.gold, bossKillGold + GameConfig.CHAPTER_BOSS_KILL_GOLD_BASE * 1)
			check.is_true(state.pendingDraft ~= nil)
			if state.pendingDraft ~= nil then
				check.equal(state.pendingDraft.chapter, 1)
				check.equal(state.pendingDraft.upcomingBossArchetype, "Blitz")
			end
			check.equal(state.upcomingBossArchetype, "Blitz")
		end
	)

	test.case(
		"grantMiniBossEnhancedPull selects active-Chapter Epic soft counters across all 4 chapters",
		function()
			local UnitCatalog = require("../../src/shared/Modules/UnitCatalog")
			local chapterWaves = {
				{ wave = 5, archetype = "Colossus" :: MatchTypes.BossArchetype },
				{ wave = 15, archetype = "Blitz" :: MatchTypes.BossArchetype },
				{ wave = 25, archetype = "Swarm" :: MatchTypes.BossArchetype },
				{ wave = 35, archetype = "Disruptor" :: MatchTypes.BossArchetype },
			}
			for _, entry in ipairs(chapterWaves) do
				local state = MatchLogic.createInitialState()
				state.wave = entry.wave
				local uid = ChapterLogic.grantMiniBossEnhancedPull(state, makeConstRng(0.25))
				check.is_true(uid ~= nil)
				if uid ~= nil then
					local def = UnitCatalog.get(uid)
					check.equal(def.rarity, "Epic")
					local hasCounter = false
					for _, c in ipairs(def.bossSoftCounters) do
						if c == entry.archetype then
							hasCounter = true
							break
						end
					end
					check.is_true(hasCounter)
				end
			end

			-- Post-Boss Draft reaches Rare/Epic/Legendary Defenders across RNG range and never Champions
			local seenHigherRarity = false
			local draftState = MatchLogic.createInitialState()
			for i = 0, 15 do
				ChapterLogic.openPostBossDraft(draftState, 1, makeConstRng(i / 16))
				local draft = draftState.pendingDraft
				check.is_true(draft ~= nil)
				if draft ~= nil then
					for _, uid in ipairs(draft.choices) do
						local def = UnitCatalog.get(uid)
						check.is_true(def.rarity ~= "Champion")
						if def.rarity ~= "Common" then
							seenHigherRarity = true
						end
					end
				end
			end
			check.is_true(seenHigherRarity)
		end
	)
end)
