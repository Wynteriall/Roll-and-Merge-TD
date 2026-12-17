--!strict

local frktest = require("../vendor/frktest/frktest")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local UnitBehaviorRegistry = require("../../src/shared/Modules/UnitBehaviorRegistry")
local UnitCatalog = require("../../src/shared/Modules/UnitCatalog")

local test = frktest.test
local check = frktest.assert.check

test.suite("UnitCatalog", function()
	test.case("exposes all 24 Launch Defenders in deterministic order", function()
		local ordered = UnitCatalog.getOrderedIds()
		check.equal(#ordered, 24)
		check.equal(ordered[1], "C1_Trooper")
		check.equal(ordered[6], "C6_Coolant")
		check.equal(ordered[7], "R1_Gunner")
		check.equal(ordered[12], "R6_Arc")
		check.equal(ordered[13], "E1_Siege")
		check.equal(ordered[18], "E6_Impact")
		check.equal(ordered[19], "L1_Goliath")
		check.equal(ordered[24], "L6_Zero")

		local all = UnitCatalog.getAll()
		for _, id in ipairs(ordered) do
			local def = UnitCatalog.get(id)
			check.is_true(def ~= nil)
			check.equal(def, all[id])
			check.equal(def, GameConfig.getUnitDef(id))
			check.equal(def.id, id)
			check.is_true(#def.lv1Hook > 0)
			check.is_true(#def.lv6Hook > 0)
			check.is_true(#def.lv12Hook > 0)
			check.equal(def.bossPriority, def.targeting == "BossPriority")
			if def.rarity == "Legendary" then
				check.equal(def.maxStack, 1)
			else
				check.equal(def.maxStack, 3)
			end
		end
	end)

	test.case(
		"populates Common, Rare, Epic, and Legendary pools (6 each) while Champion stays empty",
		function()
			check.is_true(UnitCatalog.hasRarityPool("Common"))
			check.equal(#UnitCatalog.getIdsByRarity("Common"), 6)

			check.is_true(UnitCatalog.hasRarityPool("Rare"))
			check.equal(#UnitCatalog.getIdsByRarity("Rare"), 6)

			check.is_true(UnitCatalog.hasRarityPool("Epic"))
			check.equal(#UnitCatalog.getIdsByRarity("Epic"), 6)

			check.is_true(UnitCatalog.hasRarityPool("Legendary"))
			check.equal(#UnitCatalog.getIdsByRarity("Legendary"), 6)

			check.is_false(UnitCatalog.hasRarityPool("Champion"))
			check.equal(#UnitCatalog.getIdsByRarity("Champion"), 0)
		end
	)

	test.case(
		"matches locked faction, damage-type, tech-skill, targeting, and boss-counter distribution",
		function()
			local factionCounts: { [string]: number } = {}
			local factionRarities: { [string]: { [string]: number } } = {}
			local dmgCounts: { [string]: number } = {}
			local skillCount = 0
			local zeroEnergyCount = 0
			local bossPriorityCount = 0

			for _, id in ipairs(UnitCatalog.getOrderedIds()) do
				local def = UnitCatalog.get(id)
				factionCounts[def.faction] = (factionCounts[def.faction] or 0) + 1
				if factionRarities[def.faction] == nil then
					factionRarities[def.faction] = {}
				end
				factionRarities[def.faction][def.rarity] = (
					factionRarities[def.faction][def.rarity] or 0
				) + 1
				dmgCounts[def.damageType] = (dmgCounts[def.damageType] or 0) + 1
				if def.energyCost > 0 then
					skillCount += 1
					check.is_true(def.skillName ~= nil)
				else
					zeroEnergyCount += 1
					check.equal(def.skillName, nil)
				end
				if def.bossPriority then
					bossPriorityCount += 1
				end
				if def.rarity == "Common" or def.rarity == "Rare" then
					check.equal(#def.bossSoftCounters, 0)
				end
			end

			for _, faction in ipairs({ "Vanguard", "Syndicate", "FieldOps", "Catalyst" }) do
				check.equal(factionCounts[faction], 6)
				for _, rarity in ipairs({ "Common", "Rare", "Epic", "Legendary" }) do
					check.is_true((factionRarities[faction][rarity] or 0) >= 1)
				end
			end

			check.equal(dmgCounts["Physical"], 10)
			check.equal(dmgCounts["EMP"], 8)
			check.equal(dmgCounts["Elemental"], 6)
			check.equal(skillCount, 18)
			check.equal(zeroEnergyCount, 6)
			check.equal(bossPriorityCount, 7)

			local archetypes: { MatchTypes.BossArchetype } =
				{ "Colossus", "Blitz", "Swarm", "Disruptor" }
			for _, arch in ipairs(archetypes) do
				check.is_true(#UnitCatalog.getSoftCounters(arch, "Epic") >= 1)
				check.is_true(#UnitCatalog.getSoftCounters(arch, "Legendary") >= 1)
				check.equal(#UnitCatalog.getSoftCounters(arch, "Common"), 0)
				check.equal(#UnitCatalog.getSoftCounters(arch, "Rare"), 0)
			end
		end
	)

	test.case(
		"matches production design stats and specs for C1..C6 and signature R/E/L units",
		function()
			local c1 = UnitCatalog.get("C1_Trooper")
			check.equal(c1.displayName, "Trooper")
			check.equal(c1.faction, "Vanguard")
			check.equal(c1.primarySpec, "SingleDPS")
			check.equal(c1.damageType, "Physical")
			check.equal(c1.damage, 14)
			check.equal(c1.attackRate, 1.25)
			check.equal(c1.range, 21)
			check.equal(c1.energyCost, 60)
			check.equal(c1.energyOnHit, 12)
			check.equal(c1.skillName, "Overdrive Burst")

			local c2 = UnitCatalog.get("C2_Marksman")
			check.equal(c2.displayName, "Marksman")
			check.equal(c2.faction, "Vanguard")
			check.equal(c2.primarySpec, "Shred")
			check.equal(c2.secondarySpec, "BossKiller")
			check.equal(c2.targeting, "BossPriority")
			check.equal(c2.damage, 28)
			check.equal(c2.attackRate, 0.65)
			check.equal(c2.range, 28)
			check.equal(c2.bossDamageMult, 1.35)
			check.equal(c2.energyCost, 0)
			check.equal(c2.passiveName, "Piercing Cadence")

			local c3 = UnitCatalog.get("C3_Collector")
			check.equal(c3.displayName, "Collector")
			check.equal(c3.faction, "Syndicate")
			check.equal(c3.primarySpec, "Economy")
			check.equal(c3.damage, 7)
			check.equal(c3.attackRate, 2.0)
			check.equal(c3.range, 15.5)
			check.equal(c3.passiveName, "Bounty Harvest")

			local c4 = UnitCatalog.get("C4_Scatter")
			check.equal(c4.displayName, "Scatter")
			check.equal(c4.faction, "Syndicate")
			check.equal(c4.primarySpec, "SplashDPS")
			check.equal(c4.shape, "Splash")
			check.equal(c4.splashRadius, 5.5)
			check.equal(c4.damage, 16)
			check.equal(c4.energyCost, 65)
			check.equal(c4.energyOnHit, 15)
			check.equal(c4.skillName, "Breach Salvo")

			local c5 = UnitCatalog.get("C5_Relay")
			check.equal(c5.displayName, "Relay")
			check.equal(c5.faction, "FieldOps")
			check.equal(c5.primarySpec, "Support")
			check.equal(c5.damageType, "EMP")
			check.equal(c5.shape, "Splash")
			check.equal(c5.splashRadius, 4.2)
			check.equal(c5.empShieldMult, 2.0)
			check.equal(c5.energyCost, 70)
			check.equal(c5.energyPerSec, 4)
			check.equal(c5.skillName, "Tempo Overclock")

			local c6 = UnitCatalog.get("C6_Coolant")
			check.equal(c6.displayName, "Coolant")
			check.equal(c6.faction, "Catalyst")
			check.equal(c6.primarySpec, "Control")
			check.equal(c6.damageType, "Elemental")
			check.equal(c6.damage, 9)
			check.equal(c6.attackRate, 1.1)
			check.equal(c6.critChance, 0.08)
			check.equal(c6.energyCost, 65)
			check.equal(c6.energyPerSec, 3)
			check.equal(c6.skillName, "Frost Pocket")
			check.equal(c6.skillZoneDuration, 3.5)

			local e4 = UnitCatalog.get("E4_Orbital")
			check.equal(e4.rangeBand, "Global")
			check.is_true(e4.bossPriority)

			local l1 = UnitCatalog.get("L1_Goliath")
			check.equal(l1.rarity, "Legendary")
			check.equal(l1.energyCost, 0)
			check.equal(l1.maxStack, 1)

			local l4 = UnitCatalog.get("L4_Helios")
			check.equal(l4.shape, "Chain")
			check.is_true(l4.auraConfig ~= nil)
			if l4.auraConfig ~= nil then
				check.equal(l4.auraConfig.scope, "InRange")
				check.equal(l4.auraConfig.lv12Scope, "OwnBoard")
			end
		end
	)

	test.case(
		"registers a UnitBehaviorRegistry kit for every UnitCatalog unit aligned with energyCost",
		function()
			for _, id in ipairs(UnitCatalog.getOrderedIds()) do
				local def = UnitCatalog.get(id)
				local kit = UnitBehaviorRegistry.getKit(id)
				check.is_true(kit ~= nil)
				check.is_true(kit.tuning ~= nil)
				if def.energyCost > 0 then
					check.is_true(UnitBehaviorRegistry.hasTechSkill(id))
				else
					check.is_false(UnitBehaviorRegistry.hasTechSkill(id))
				end
			end
		end
	)
end)
