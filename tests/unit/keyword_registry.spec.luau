--!strict

local frktest = require("../vendor/frktest/frktest")
local EnemyCatalog = require("../../src/shared/Modules/EnemyCatalog")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local KeywordRegistry = require("../../src/shared/Modules/KeywordRegistry")
local UnitCatalog = require("../../src/shared/Modules/UnitCatalog")

local test = frktest.test
local check = frktest.assert.check

test.suite("KeywordRegistry", function()
	test.case("defines all locked canonical keywords with non-empty copy and formulas", function()
		for _, keywordId in ipairs(KeywordRegistry.REQUIRED_KEYWORD_IDS) do
			local entry = KeywordRegistry.getKeyword(keywordId)
			check.not_nil(entry)
			if entry ~= nil then
				check.is_true(#entry.title > 0)
				check.is_true(#entry.shortLabel > 0)
				check.is_true(#entry.summary > 0)
				check.is_true(#entry.formula > 0)
			end
		end

		local all = KeywordRegistry.getAllKeywords()
		check.is_true(#all >= #KeywordRegistry.REQUIRED_KEYWORD_IDS + 4)
	end)

	test.case("binds live numeric values directly from GameConfig without drift", function()
		local emp = KeywordRegistry.getKeyword("EMP")
		local wounded = KeywordRegistry.getKeyword("Wounded")
		local acid = KeywordRegistry.getKeyword("Acid")
		local chill = KeywordRegistry.getKeyword("ChillFreeze")
		local boardCap = KeywordRegistry.getKeyword("BoardUnitCap")
		local overflow = KeywordRegistry.getKeyword("OverflowCountdown")
		local chapters = KeywordRegistry.getKeyword("BossChapters")

		check.not_nil(emp)
		check.not_nil(wounded)
		check.not_nil(acid)
		check.not_nil(chill)
		check.not_nil(boardCap)
		check.not_nil(overflow)
		check.not_nil(chapters)

		if emp ~= nil then
			local pct = math.floor(GameConfig.EMP_SHIELD_BONUS_DEFAULT * 100 + 0.5)
			check.is_true(string.find(emp.formula, tostring(pct) .. "%", 1, true) ~= nil)
		end
		if wounded ~= nil then
			local pct = math.floor(GameConfig.WOUNDED_PHYSICAL_AMP_PER_STACK * 100 + 0.5)
			local maxPct = pct * GameConfig.WOUNDED_MAX_STACKS
			check.is_true(string.find(wounded.formula, "+" .. tostring(pct) .. "%", 1, true) ~= nil)
			check.is_true(
				string.find(wounded.formula, "+" .. tostring(maxPct) .. "%", 1, true) ~= nil
			)
		end
		if acid ~= nil then
			local pct = math.floor(GameConfig.ACID_ALL_AMP_PER_STACK * 100 + 0.5)
			check.is_true(string.find(acid.formula, "+" .. tostring(pct) .. "%", 1, true) ~= nil)
		end
		if chill ~= nil then
			check.is_true(
				string.find(
					chill.formula,
					tostring(GameConfig.CHILL_FREEZE_THRESHOLD) .. " Chill",
					1,
					true
				) ~= nil
			)
		end
		if boardCap ~= nil then
			check.is_true(
				string.find(
					boardCap.formula,
					tostring(GameConfig.BOARD_UNIT_CAP) .. " total",
					1,
					true
				) ~= nil
			)
		end
		if overflow ~= nil then
			check.is_true(
				string.find(overflow.formula, tostring(GameConfig.MOB_CAP) .. " weighted", 1, true)
					~= nil
			)
		end
		if chapters ~= nil then
			check.is_true(
				string.find(
					chapters.formula,
					tostring(GameConfig.CHAPTER_BOSS_TIMER_SECONDS),
					1,
					true
				) ~= nil
			)
		end
	end)

	test.case(
		"populates all 4 Field Manual sections including 8 enemies and 4 Boss archetypes",
		function()
			local howToPlay = KeywordRegistry.getSectionEntries("HowToPlay")
			local keywords = KeywordRegistry.getSectionEntries("Keywords")
			local bestiary = KeywordRegistry.getSectionEntries("Bestiary")
			local recipesOdds = KeywordRegistry.getSectionEntries("RecipesOdds")

			check.is_true(#howToPlay >= 4)
			check.equal(#keywords, #KeywordRegistry.getAllKeywords())
			check.equal(#bestiary, #EnemyCatalog.getOrderedIds() + 4)
			check.is_true(#recipesOdds >= 4)

			local oddsEntry = recipesOdds[1]
			local w1 = GameConfig.getSummonWeights(1)
			check.is_true(
				string.find(oddsEntry.formula, string.format("Lv1 C:%d%%", w1.Common), 1, true)
					~= nil
			)
		end
	)

	test.case("supports case-insensitive search and unit/boss keyword derivation", function()
		local acidMatches = KeywordRegistry.searchKeywords("corrosive")
		check.equal(#acidMatches, 1)
		check.equal(acidMatches[1].id, "Acid")

		local jammerManual = KeywordRegistry.searchManual("jammer", "Bestiary")
		check.is_true(#jammerManual >= 1)

		local allUnitIds = UnitCatalog.getOrderedIds()
		check.equal(#allUnitIds, 24)
		for _, unitId in ipairs(allUnitIds) do
			local kwIds = KeywordRegistry.getUnitKeywordIds(unitId)
			check.is_true(#kwIds >= 2)
			for _, kwId in ipairs(kwIds) do
				check.not_nil(KeywordRegistry.getKeyword(kwId))
			end
		end

		local bossKw = KeywordRegistry.getBossKeywordIds("Disruptor")
		check.is_true(#bossKw >= 3)
	end)
end)
