--!strict

local frktest = require("../vendor/frktest/frktest")
local EnemyCatalog = require("../../src/shared/Modules/EnemyCatalog")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local KeywordRegistry = require("../../src/shared/Modules/KeywordRegistry")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local UnitCatalog = require("../../src/shared/Modules/UnitCatalog")

local test = frktest.test
local check = frktest.assert.check

local function hasValue(list: { string }, target: string): boolean
	for i = 1, #list do
		if list[i] == target then
			return true
		end
	end
	return false
end

local function findManualEntry(
	entries: { KeywordRegistry.ManualEntry },
	id: string
): KeywordRegistry.ManualEntry?
	for i = 1, #entries do
		if entries[i].id == id then
			return entries[i]
		end
	end
	return nil
end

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
		local shield = KeywordRegistry.getKeyword("Shield")
		local wounded = KeywordRegistry.getKeyword("Wounded")
		local acid = KeywordRegistry.getKeyword("Acid")
		local chill = KeywordRegistry.getKeyword("ChillFreeze")
		local boardCap = KeywordRegistry.getKeyword("BoardUnitCap")
		local overflow = KeywordRegistry.getKeyword("OverflowCountdown")
		local chapters = KeywordRegistry.getKeyword("BossChapters")
		local avatar = KeywordRegistry.getKeyword("ActiveAvatar")
		local bounties = KeywordRegistry.getKeyword("Bounties")
		local matchGold = KeywordRegistry.getKeyword("MatchGold")
		local dice = KeywordRegistry.getKeyword("Dice")

		check.not_nil(emp)
		check.not_nil(shield)
		check.not_nil(wounded)
		check.not_nil(acid)
		check.not_nil(chill)
		check.not_nil(boardCap)
		check.not_nil(overflow)
		check.not_nil(chapters)
		check.not_nil(avatar)
		check.not_nil(bounties)
		check.not_nil(matchGold)
		check.not_nil(dice)

		local empMult = string.format("%.1fx", GameConfig.EMP_SHIELD_BONUS_DEFAULT)
		local empBonusPct = math.floor((GameConfig.EMP_SHIELD_BONUS_DEFAULT - 1) * 100 + 0.5)
		if emp ~= nil then
			check.is_true(string.find(emp.formula, empMult, 1, true) ~= nil)
			check.is_true(
				string.find(emp.formula, "+" .. tostring(empBonusPct) .. "%", 1, true) ~= nil
			)
		end
		if shield ~= nil then
			check.is_true(string.find(shield.formula, empMult, 1, true) ~= nil)
			check.is_true(
				string.find(shield.formula, "+" .. tostring(empBonusPct) .. "%", 1, true) ~= nil
			)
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
		if avatar ~= nil then
			check.is_true(
				string.find(avatar.formula, GameConfig.CLASS_DEFS.Tactician.activeName, 1, true)
					~= nil
			)
			check.is_true(
				string.find(avatar.formula, GameConfig.CLASS_DEFS.Breaker.activeName, 1, true)
					~= nil
			)
			check.is_true(
				string.find(avatar.formula, GameConfig.CLASS_DEFS.Broker.activeName, 1, true) ~= nil
			)
		end
		if bounties ~= nil then
			local firstTier = GameConfig.BOUNTY_TIERS[1]
			local lastTier = GameConfig.BOUNTY_TIERS[#GameConfig.BOUNTY_TIERS]
			check.is_true(
				string.find(bounties.formula, tostring(firstTier.goldReward) .. "G", 1, true) ~= nil
			)
			check.is_true(
				string.find(bounties.formula, tostring(firstTier.diceReward) .. "D", 1, true) ~= nil
			)
			check.is_true(
				string.find(bounties.formula, tostring(lastTier.goldReward) .. "G", 1, true) ~= nil
			)
			check.is_true(
				string.find(bounties.formula, tostring(lastTier.diceReward) .. "D", 1, true) ~= nil
			)
		end
		if matchGold ~= nil then
			check.equal(GameConfig.UPGRADE_CURRENCY.SummonOdds, "Gold")
			check.is_true(string.find(matchGold.formula, "Summon Odds", 1, true) ~= nil)
			check.is_true(string.find(matchGold.formula, "High-Tier Damage", 1, true) == nil)
		end
		if dice ~= nil then
			check.equal(GameConfig.UPGRADE_CURRENCY.HighTierDamage, "Dice")
			check.is_true(string.find(dice.formula, "High-Tier Damage", 1, true) ~= nil)
			check.is_true(string.find(dice.formula, "Summon Odds", 1, true) == nil)
		end

		local howToPlay = KeywordRegistry.getSectionEntries("HowToPlay")
		local howEconomies = findManualEntry(howToPlay, "how_economies")
		check.not_nil(howEconomies)
		if howEconomies ~= nil then
			check.is_true(
				string.find(
					howEconomies.formula,
					string.format("%d Gold", GameConfig.UPGRADE_COSTS.BaseDamage[1]),
					1,
					true
				) ~= nil
			)
			check.is_true(
				string.find(
					howEconomies.formula,
					string.format("Summon Odds Lv1 %d Gold", GameConfig.UPGRADE_COSTS.SummonOdds[1]),
					1,
					true
				) ~= nil
			)
			check.is_true(
				string.find(
					howEconomies.formula,
					string.format(
						"High-Tier Lv1 %d Dice",
						GameConfig.UPGRADE_COSTS.HighTierDamage[1]
					),
					1,
					true
				) ~= nil
			)
		end
	end)

	test.case(
		"populates all 4 Field Manual sections, Bestiary/Pity entries, and valid related units",
		function()
			local howToPlay = KeywordRegistry.getSectionEntries("HowToPlay")
			local keywords = KeywordRegistry.getSectionEntries("Keywords")
			local bestiary = KeywordRegistry.getSectionEntries("Bestiary")
			local recipesOdds = KeywordRegistry.getSectionEntries("RecipesOdds")

			check.is_true(#howToPlay >= 4)
			check.equal(#keywords, #KeywordRegistry.getAllKeywords())
			check.equal(#bestiary, #EnemyCatalog.getOrderedIds() + 5)
			check.is_true(#recipesOdds >= 5)

			local oddsEntry = findManualEntry(recipesOdds, "odds_summon")
			check.not_nil(oddsEntry)
			if oddsEntry ~= nil then
				local w1 = GameConfig.getSummonWeights(1)
				check.is_true(
					string.find(oddsEntry.formula, string.format("Lv1 C:%d%%", w1.Common), 1, true)
						~= nil
				)
				check.is_true(
					string.find(oddsEntry.body, GameConfig.UPGRADE_CURRENCY.SummonOdds, 1, true)
						~= nil
				)
				check.is_true(
					string.find(
						oddsEntry.body,
						tostring(GameConfig.UPGRADE_COSTS.SummonOdds[1]) .. " Gold",
						1,
						true
					) ~= nil
				)
			end

			local pityEntry = findManualEntry(recipesOdds, "odds_missions_pity")
			check.not_nil(pityEntry)
			if pityEntry ~= nil then
				local pityCfg: GameConfig.InMatchMissionConfig? = nil
				for _, m in ipairs(GameConfig.IN_MATCH_MISSIONS) do
					if m.id == "bad_luck_pity" then
						pityCfg = m
						break
					end
				end
				check.not_nil(pityCfg)
				if pityCfg ~= nil then
					check.is_true(string.find(pityEntry.title, pityCfg.title, 1, true) ~= nil)
					check.is_true(
						string.find(
							pityEntry.formula,
							string.format("+%d Dice", pityCfg.diceReward),
							1,
							true
						) ~= nil
					)
				end
			end

			local miniBoss = findManualEntry(bestiary, "miniboss_wave5")
			check.not_nil(miniBoss)
			if miniBoss ~= nil then
				check.is_true(
					string.find(miniBoss.title, tostring(GameConfig.BOSS_WAVE_INTERVAL), 1, true)
						~= nil
				)
				check.is_true(
					string.find(
						miniBoss.formula,
						string.format("%.1fx", GameConfig.BOSS_HP_MULT),
						1,
						true
					) ~= nil
				)
			end

			local jammer = findManualEntry(bestiary, "enemy_MOB_Jammer")
			check.not_nil(jammer)
			if jammer ~= nil then
				check.is_true(string.find(jammer.body, "Silence", 1, true) ~= nil)
				check.is_true(hasValue(jammer.keywordIds, "TechSkill"))
				check.is_true(hasValue(jammer.keywordIds, "Energy"))
				check.is_true(hasValue(jammer.keywordIds, "Disruptor"))
			end

			local bounty = findManualEntry(bestiary, "enemy_MOB_Bounty")
			check.not_nil(bounty)
			if bounty ~= nil then
				local tierMin = GameConfig.BOUNTY_TIERS[1]
				local tierMax = GameConfig.BOUNTY_TIERS[#GameConfig.BOUNTY_TIERS]
				check.is_true(string.find(bounty.body, "Mob-cap weight 0", 1, true) ~= nil)
				check.is_true(
					string.find(
						bounty.formula,
						string.format("%d-%d Gold", tierMin.goldReward, tierMax.goldReward),
						1,
						true
					) ~= nil
				)
				check.is_true(
					string.find(
						bounty.formula,
						string.format("%d-%d Dice", tierMin.diceReward, tierMax.diceReward),
						1,
						true
					) ~= nil
				)
			end

			local sections: { { KeywordRegistry.ManualEntry } } = {
				howToPlay,
				keywords,
				bestiary,
				recipesOdds,
			}
			for _, sectionList in ipairs(sections) do
				for _, entry in ipairs(sectionList) do
					for _, kwId in ipairs(entry.keywordIds) do
						check.not_nil(KeywordRegistry.getKeyword(kwId))
					end
				end
			end

			local allUnits = UnitCatalog.getAll()
			for _, kw in ipairs(KeywordRegistry.getAllKeywords()) do
				for _, rawUnitId in ipairs(kw.relatedUnitIds) do
					local unitDef = (allUnits :: { [string]: MatchTypes.UnitDefinition })[rawUnitId]
					check.not_nil(unitDef)
				end
				check.equal(#KeywordRegistry.getRelatedUnitNames(kw), #kw.relatedUnitIds)
			end

			local damageTypeKeywords: { { id: string, dtype: string } } = {
				{ id = "Physical", dtype = "Physical" },
				{ id = "EMP", dtype = "EMP" },
				{ id = "Elemental", dtype = "Elemental" },
			}
			for _, spec in ipairs(damageTypeKeywords) do
				local kw = KeywordRegistry.getKeyword(spec.id)
				check.not_nil(kw)
				if kw ~= nil then
					for _, rawUnitId in ipairs(kw.relatedUnitIds) do
						local unitDef = (allUnits :: { [string]: MatchTypes.UnitDefinition })[rawUnitId]
						check.not_nil(unitDef)
						if unitDef ~= nil then
							check.equal(unitDef.damageType, spec.dtype)
						end
					end
				end
			end

			local shapeKeywords: { { id: string, shape: string } } = {
				{ id = "Single", shape = "Single" },
				{ id = "Chain", shape = "Chain" },
			}
			for _, spec in ipairs(shapeKeywords) do
				local kw = KeywordRegistry.getKeyword(spec.id)
				check.not_nil(kw)
				if kw ~= nil then
					for _, rawUnitId in ipairs(kw.relatedUnitIds) do
						local unitDef = (allUnits :: { [string]: MatchTypes.UnitDefinition })[rawUnitId]
						check.not_nil(unitDef)
						if unitDef ~= nil then
							check.equal(unitDef.shape, spec.shape)
						end
					end
				end
			end
		end
	)

	test.case(
		"supports categories, search with whitespace/misses, and unit/boss keyword derivation",
		function()
			local categories: { KeywordRegistry.KeywordCategory } = {
				"DamageType",
				"CombatCore",
				"AttackShape",
				"Debuff",
				"MatchMechanic",
				"BossArchetype",
			}
			local totalCategorized = 0
			for _, category in ipairs(categories) do
				local list = KeywordRegistry.getKeywordsByCategory(category)
				check.is_true(#list >= 1)
				totalCategorized += #list
			end
			check.equal(totalCategorized, #KeywordRegistry.getAllKeywords())

			local acidMatches = KeywordRegistry.searchKeywords("corrosive")
			check.equal(#acidMatches, 1)
			check.equal(acidMatches[1].id, "Acid")
			check.equal(#KeywordRegistry.searchKeywords("   "), #KeywordRegistry.getAllKeywords())
			check.equal(#KeywordRegistry.searchKeywords("zzznomatch999"), 0)

			local bestiaryAll = KeywordRegistry.searchManual("   ", "Bestiary")
			check.equal(#bestiaryAll, #KeywordRegistry.getSectionEntries("Bestiary"))
			local fullManualCount = #KeywordRegistry.getSectionEntries("HowToPlay")
				+ #KeywordRegistry.getSectionEntries("Keywords")
				+ #KeywordRegistry.getSectionEntries("Bestiary")
				+ #KeywordRegistry.getSectionEntries("RecipesOdds")
			check.equal(#KeywordRegistry.searchManual("   ", nil), fullManualCount)
			check.equal(#KeywordRegistry.searchManual("zzznomatch999", nil), 0)

			local jammerManual = KeywordRegistry.searchManual("jammer", "Bestiary")
			check.is_true(#jammerManual >= 1)

			local allUnitIds = UnitCatalog.getOrderedIds()
			check.equal(#allUnitIds, 24)
			for _, unitId in ipairs(allUnitIds) do
				local kwIds = KeywordRegistry.getUnitKeywordIds(unitId)
				check.is_true(#kwIds >= 2)
				check.equal(KeywordRegistry.getUnitKeywordIds(unitId), kwIds)
				for _, kwId in ipairs(kwIds) do
					check.not_nil(KeywordRegistry.getKeyword(kwId))
				end
			end

			local relayKw = KeywordRegistry.getUnitKeywordIds("C5_Relay")
			check.is_true(hasValue(relayKw, "TechSkill"))
			check.is_true(hasValue(relayKw, "Energy"))
			check.is_true(hasValue(relayKw, "EnergyRecharge"))

			local heliosKw = KeywordRegistry.getUnitKeywordIds("L4_Helios")
			check.is_true(hasValue(heliosKw, "TechSkill"))
			check.is_true(hasValue(heliosKw, "Energy"))
			check.is_true(hasValue(heliosKw, "EnergyRecharge"))

			local impactKw = KeywordRegistry.getUnitKeywordIds("E6_Impact")
			check.is_true(hasValue(impactKw, "Root"))
			check.is_true(hasValue(impactKw, "Stun"))
			check.is_true(hasValue(impactKw, "Splash"))
			check.is_true(hasValue(impactKw, "Physical"))

			local archetypes: { MatchTypes.BossArchetype } = {
				"Colossus",
				"Blitz",
				"Swarm",
				"Disruptor",
			}
			for _, archetype in ipairs(archetypes) do
				local bossKw = KeywordRegistry.getBossKeywordIds(archetype)
				check.is_true(#bossKw >= 3)
				check.equal(bossKw[1], archetype)
				for _, kwId in ipairs(bossKw) do
					check.not_nil(KeywordRegistry.getKeyword(kwId))
				end
			end

			local noneBossKw = KeywordRegistry.getBossKeywordIds("None")
			check.equal(#noneBossKw, 1)
			check.equal(noneBossKw[1], "BossChapters")
		end
	)
end)
