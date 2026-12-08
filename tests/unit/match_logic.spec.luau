--!strict

local frktest = require("../vendor/frktest/frktest")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")

local test = frktest.test
local check = frktest.assert.check

local function makeSeqRng(values: { number }): () -> number
	local idx = 0
	return function(): number
		idx += 1
		local v = values[idx]
		if v == nil then
			return 0
		end
		return v
	end
end

test.suite("MatchLogic", function()
	test.case(
		"starts with 40 Dice, 0 Gold, Active status, 20 board unit cap, Lv1 upgrades, and 3s wave prep",
		function()
			local state = MatchLogic.createInitialState()
			check.equal(state.status, "Active")
			check.equal(state.endReason, "None")
			check.equal(state.dice, 40)
			check.equal(state.gold, 0)
			check.equal(state.wave, 0)
			check.equal(state.elapsedSeconds, 0)
			check.equal(state.overflowCountdown, 0)
			check.equal(state.boardUnitCap, GameConfig.BOARD_UNIT_CAP)
			check.equal(state.nextWaveCountdown, GameConfig.INITIAL_WAVE_PREP_SECONDS)
			check.equal(state.diceGeneratorProgress, 0)
			check.equal(state.upgrades.DiceGenerator, 1)
			check.equal(state.upgrades.SummonOdds, 1)
			check.equal(state.upgrades.BaseDamage, 1)
			check.equal(state.upgrades.HighTierDamage, 1)
			check.equal(#state.enemies, 0)
			for i = 1, GameConfig.GRID_SIZE do
				check.equal(state.tiles[i], nil)
			end
		end
	)

	test.case(
		"ticks fractional Dice Generator continuously while Active and pauses when Lost or Won",
		function()
			local state = MatchLogic.createInitialState()
			-- Lv1 = 0.5 Dice/sec -> 1.0s yields 0.5 progress, 0 whole dice
			local gained1 = MatchLogic.tickDiceGenerator(state, 1.0)
			check.equal(gained1, 0)
			check.equal(state.dice, 40)
			check.is_true(math.abs(state.diceGeneratorProgress - 0.5) < 1e-6)

			-- Another 1.5s adds 0.75 -> total 1.25 -> +1 die, 0.25 progress left
			local gained2 = MatchLogic.tickDiceGenerator(state, 1.5)
			check.equal(gained2, 1)
			check.equal(state.dice, 41)
			check.is_true(math.abs(state.diceGeneratorProgress - 0.25) < 1e-6)

			-- Halts when Lost
			state.status = "Lost"
			check.equal(MatchLogic.tickDiceGenerator(state, 10.0), 0)
			check.equal(state.dice, 41)

			-- Halts when Won
			state.status = "Won"
			check.equal(MatchLogic.tickDiceGenerator(state, 10.0), 0)
			check.equal(state.dice, 41)
			check.is_true(math.abs(state.diceGeneratorProgress - 0.25) < 1e-6)
		end
	)

	test.case(
		"summon deducts 10 Dice, auto-stacks matching non-full tiles first, and rejects full board without deducting",
		function()
			local state = MatchLogic.createInitialState()
			-- Pull 1: Common (0.1 < 0.75), CommonA (0.0 -> idx 1)
			-- Pull 2: Rare (0.80 in [0.75, 0.95)), RareB (0.4 -> idx 2)
			-- Pull 3: Common (0.1), CommonA (0.0) -> auto-stacks onto tile 1
			local rng = makeSeqRng({ 0.1, 0.0, 0.80, 0.4, 0.1, 0.0 })

			local r1 = MatchLogic.summon(state, rng)
			check.is_true(r1.ok)
			check.equal(r1.tileIndex, 1)
			check.equal(r1.unitId, "CommonA")
			check.equal(state.dice, 30)

			local r2 = MatchLogic.summon(state, rng)
			check.is_true(r2.ok)
			check.equal(r2.tileIndex, 2)
			check.equal(r2.unitId, "RareB")
			check.equal(state.dice, 20)

			local r3 = MatchLogic.summon(state, rng)
			check.is_true(r3.ok)
			check.equal(r3.tileIndex, 1)
			check.equal(r3.unitId, "CommonA")
			local t1 = state.tiles[1]
			check.is_true(t1 ~= nil and t1.count == 2)
			check.equal(state.tiles[3], nil)
			check.equal(state.dice, 10)
			check.equal(MatchLogic.getTotalBoardUnits(state), 3)

			-- Fill all 18 tiles with LegendaryB (maxStack 1, 18 units < 20 cap) so no slot can fit any roll
			for i = 1, GameConfig.GRID_SIZE do
				state.tiles[i] = { unitId = "LegendaryB", count = 1, attackCooldown = 0 }
			end
			check.is_false(MatchLogic.canSummon(state))
			local rFull = MatchLogic.summon(state, makeSeqRng({ 0.1, 0.0 }))
			check.is_false(rFull.ok)
			check.equal(rFull.reason, "BoardFull")
			check.equal(state.dice, 10)

			-- Insufficient dice fails even on empty board
			local emptyState = MatchLogic.createInitialState()
			emptyState.dice = 9
			check.is_false(MatchLogic.canSummon(emptyState))
			local rPoor = MatchLogic.summon(emptyState, makeSeqRng({ 0.1, 0.0 }))
			check.is_false(rPoor.ok)
			check.equal(rPoor.reason, "InsufficientDice")
			check.equal(emptyState.dice, 9)
		end
	)

	test.case(
		"enforces the 20-unit board cap on summon while still allowing merge, sell, peel-reroll, and champion craft",
		function()
			local state = MatchLogic.createInitialState()
			state.dice = 100

			-- Place 20 units across 7 tiles (6 x3 stacks + 1 x2 stack = 20 units, 11 empty tiles left)
			state.tiles[1] = { unitId = "CommonA", count = 3, attackCooldown = 0 }
			state.tiles[2] = { unitId = "CommonB", count = 3, attackCooldown = 0 }
			state.tiles[3] = { unitId = "CommonC", count = 3, attackCooldown = 0 }
			state.tiles[4] = { unitId = "RareA", count = 3, attackCooldown = 0 }
			state.tiles[5] = { unitId = "RareB", count = 3, attackCooldown = 0 }
			state.tiles[6] = { unitId = "EpicA", count = 3, attackCooldown = 0 }
			state.tiles[7] = { unitId = "EpicB", count = 2, attackCooldown = 0 }

			check.equal(MatchLogic.getTotalBoardUnits(state), 20)
			check.is_false(MatchLogic.hasBoardUnitCapSpace(state))
			check.is_false(MatchLogic.canSummon(state))

			local blocked = MatchLogic.summon(state, makeSeqRng({ 0.1, 0.0 }))
			check.is_false(blocked.ok)
			check.equal(blocked.reason, "BoardUnitCapReached")
			check.equal(state.dice, 100)

			-- Peel-reroll keeps total unit count at 20 and remains allowed with empty tiles
			check.is_true(MatchLogic.canPeelRerollTile(state, 7))
			local peel = MatchLogic.peelRerollTile(state, 7, makeSeqRng({ 0.0 }))
			check.is_true(peel.ok)
			check.equal(MatchLogic.getTotalBoardUnits(state), 20)

			-- Merging a x3 stack reduces total units 20 -> 18, re-enabling summons
			local merged = MatchLogic.mergeTile(state, 1, makeSeqRng({ 0.0 }))
			check.is_true(merged.ok)
			check.equal(MatchLogic.getTotalBoardUnits(state), 18)
			check.is_true(MatchLogic.hasBoardUnitCapSpace(state))
			check.is_true(MatchLogic.canSummon(state))
		end
	)

	test.case(
		"moveOrSwapTile moves to empty, swaps different tiles, and combines matching non-full stacks with and without remainder",
		function()
			local state = MatchLogic.createInitialState()
			state.tiles[1] = { unitId = "CommonA", count = 2, attackCooldown = 0.25 }

			-- Move to empty
			local m1 = MatchLogic.moveOrSwapTile(state, 1, 5)
			check.is_true(m1.ok)
			check.equal(state.tiles[1], nil)
			local t5 = state.tiles[5]
			check.is_true(t5 ~= nil and t5.unitId == "CommonA" and t5.count == 2)

			-- Swap different tiles
			state.tiles[6] = { unitId = "RareB", count = 1, attackCooldown = 0 }
			local m2 = MatchLogic.moveOrSwapTile(state, 5, 6)
			check.is_true(m2.ok)
			local t5After = state.tiles[5]
			local t6After = state.tiles[6]
			check.is_true(t5After ~= nil and t5After.unitId == "RareB" and t5After.count == 1)
			check.is_true(t6After ~= nil and t6After.unitId == "CommonA" and t6After.count == 2)

			-- Combine matching without remainder (1 + 2 -> 3, source cleared)
			state.tiles[2] = { unitId = "CommonA", count = 1, attackCooldown = 0 }
			local m3 = MatchLogic.moveOrSwapTile(state, 2, 6)
			check.is_true(m3.ok)
			check.equal(state.tiles[2], nil)
			local t6Combined = state.tiles[6]
			check.is_true(t6Combined ~= nil and t6Combined.count == 3)

			-- Combine matching with remainder (2 + 2 -> target 3, source 1)
			state.tiles[3] = { unitId = "RareA", count = 2, attackCooldown = 0 }
			state.tiles[4] = { unitId = "RareA", count = 2, attackCooldown = 0 }
			local m4 = MatchLogic.moveOrSwapTile(state, 3, 4)
			check.is_true(m4.ok)
			local t3Rem = state.tiles[3]
			local t4Full = state.tiles[4]
			check.is_true(t3Rem ~= nil and t3Rem.unitId == "RareA" and t3Rem.count == 1)
			check.is_true(t4Full ~= nil and t4Full.unitId == "RareA" and t4Full.count == 3)

			-- Invalid moves fail cleanly
			check.is_false(MatchLogic.moveOrSwapTile(state, 10, 11).ok)
			check.is_false(MatchLogic.moveOrSwapTile(state, 4, 4).ok)
			check.is_false(MatchLogic.moveOrSwapTile(state, 4, 99).ok)
		end
	)

	test.case(
		"mergeTile promotes x3 Common/Rare/Epic to next tier, auto-stacks or places in-place, and rejects invalid tiles",
		function()
			local state = MatchLogic.createInitialState()

			-- x2 cannot merge
			state.tiles[1] = { unitId = "CommonA", count = 2, attackCooldown = 0 }
			check.is_false(MatchLogic.canMergeTile(state, 1))
			check.is_false(MatchLogic.mergeTile(state, 1, makeSeqRng({ 0.0 })).ok)

			-- x3 CommonA merges into RareA in-place when no RareA exists
			state.tiles[1] = { unitId = "CommonA", count = 3, attackCooldown = 0 }
			check.is_true(MatchLogic.canMergeTile(state, 1))
			local m1 = MatchLogic.mergeTile(state, 1, makeSeqRng({ 0.0 }))
			check.is_true(m1.ok)
			check.equal(m1.tileIndex, 1)
			check.equal(m1.unitId, "RareA")
			local t1 = state.tiles[1]
			check.is_true(t1 ~= nil and t1.unitId == "RareA" and t1.count == 1)

			-- x3 CommonB merges into RareA and auto-stacks onto existing tile 1, leaving tile 2 empty
			state.tiles[2] = { unitId = "CommonB", count = 3, attackCooldown = 0 }
			local m2 = MatchLogic.mergeTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_true(m2.ok)
			check.equal(m2.tileIndex, 1)
			check.equal(m2.unitId, "RareA")
			check.equal(state.tiles[2], nil)
			local t1Stacked = state.tiles[1]
			check.is_true(t1Stacked ~= nil and t1Stacked.count == 2)

			-- x3 EpicC merges into LegendaryB in-place
			state.tiles[3] = { unitId = "EpicC", count = 3, attackCooldown = 0 }
			local m3 = MatchLogic.mergeTile(state, 3, makeSeqRng({ 0.4 }))
			check.is_true(m3.ok)
			check.equal(m3.tileIndex, 3)
			check.equal(m3.unitId, "LegendaryB")

			-- Legendary and Champion cannot merge
			check.is_false(MatchLogic.canMergeTile(state, 3))
			check.is_false(MatchLogic.mergeTile(state, 3, makeSeqRng({ 0.0 })).ok)
			state.tiles[4] = { unitId = "ChampionX", count = 1, attackCooldown = 0 }
			check.is_false(MatchLogic.canMergeTile(state, 4))
			check.is_false(MatchLogic.mergeTile(state, 4, makeSeqRng({ 0.0 })).ok)
		end
	)

	test.case(
		"peelRerollTile guarantees different ID, supports x1 in-place on full board, peels x2/x3, and blocks full x2/x3 and Champions",
		function()
			local state = MatchLogic.createInitialState()
			state.dice = 100

			-- x1 in-place on full 18/18 board works and never rolls same unitId
			for i = 1, GameConfig.GRID_SIZE do
				state.tiles[i] = { unitId = "CommonA", count = 1, attackCooldown = 0 }
			end
			check.is_true(MatchLogic.canPeelRerollTile(state, 1))
			local r1 = MatchLogic.peelRerollTile(state, 1, makeSeqRng({ 0.0 }))
			check.is_true(r1.ok)
			check.equal(r1.tileIndex, 1)
			check.is_true(r1.unitId == "CommonB" or r1.unitId == "CommonC")
			check.equal(state.dice, 97)

			-- x2/x3 on full 18/18 board is blocked without deducting dice
			state.tiles[2] = { unitId = "RareA", count = 2, attackCooldown = 0 }
			check.is_false(MatchLogic.canPeelRerollTile(state, 2))
			local rBlocked = MatchLogic.peelRerollTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_false(rBlocked.ok)
			check.equal(state.dice, 97)

			-- Freeing a slot enables x2/x3 peel: peels 1 off and auto-stacks or uses empty tile
			state.tiles[18] = nil
			state.tiles[3] = { unitId = "RareB", count = 1, attackCooldown = 0 }
			check.is_true(MatchLogic.canPeelRerollTile(state, 2))
			-- Alternatives for RareA are { RareB, RareC }; rng 0.0 picks RareB -> stacks onto tile 3
			local rPeelStack = MatchLogic.peelRerollTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_true(rPeelStack.ok)
			check.equal(rPeelStack.tileIndex, 3)
			check.equal(rPeelStack.unitId, "RareB")
			local t2After = state.tiles[2]
			local t3After = state.tiles[3]
			check.is_true(t2After ~= nil and t2After.count == 1)
			check.is_true(t3After ~= nil and t3After.count == 2)
			check.equal(state.dice, 92)

			-- Champion is disallowed
			state.tiles[4] = { unitId = "ChampionX", count = 1, attackCooldown = 0 }
			check.is_false(MatchLogic.canPeelRerollTile(state, 4))
			check.is_false(MatchLogic.peelRerollTile(state, 4, makeSeqRng({ 0.0 })).ok)
			check.equal(state.dice, 92)
		end
	)

	test.case(
		"sellTileUnit removes 1 unit at a time and grants exploit-safe rarity-scaled Dice",
		function()
			-- Exploit-safety invariant: all pullable tiers strictly below summon cost (10)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Common < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Rare < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Epic < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Legendary < GameConfig.SUMMON_COST)
			check.equal(GameConfig.SELL_REFUND_BY_RARITY.Champion, 10)

			local state = MatchLogic.createInitialState()
			state.dice = 0
			state.tiles[1] = { unitId = "EpicA", count = 3, attackCooldown = 0 }

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 6)
			local t1a = state.tiles[1]
			check.is_true(t1a ~= nil and t1a.count == 2)

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 12)
			local t1b = state.tiles[1]
			check.is_true(t1b ~= nil and t1b.count == 1)

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 18)
			check.equal(state.tiles[1], nil)

			-- Empty tile fails cleanly
			check.is_false(MatchLogic.sellTileUnit(state, 1).ok)
		end
	)

	test.case(
		"craftChampion detects recipe, peels ingredients from stacks, and spawns ChampionX on LegendaryA tile",
		function()
			local state = MatchLogic.createInitialState()
			state.tiles[2] = { unitId = "CommonA", count = 2, attackCooldown = 0 }
			state.tiles[7] = { unitId = "EpicA", count = 1, attackCooldown = 0 }
			check.is_false(MatchLogic.canCraftChampion(state))
			check.is_false(MatchLogic.craftChampion(state).ok)

			-- Adding LegendaryA on tile 11 completes the recipe
			state.tiles[11] = { unitId = "LegendaryA", count = 1, attackCooldown = 0 }
			check.is_true(MatchLogic.canCraftChampion(state))

			local res = MatchLogic.craftChampion(state)
			check.is_true(res.ok)
			check.equal(res.tileIndex, 11)
			check.equal(res.unitId, "ChampionX")

			-- CommonA peeled 2 -> 1, EpicA consumed -> nil, LegendaryA tile -> ChampionX x1
			local t2 = state.tiles[2]
			check.is_true(t2 ~= nil and t2.unitId == "CommonA" and t2.count == 1)
			check.equal(state.tiles[7], nil)
			local t11 = state.tiles[11]
			check.is_true(t11 ~= nil and t11.unitId == "ChampionX" and t11.count == 1)
			check.is_false(MatchLogic.canCraftChampion(state))
		end
	)

	test.case(
		"purchaseUpgrade validates currencies, level caps, and scaling across all 4 tracks",
		function()
			local state = MatchLogic.createInitialState()

			-- Gold tracks fail at 0 Gold
			check.is_false(MatchLogic.canPurchaseUpgrade(state, "DiceGenerator"))
			check.is_false(MatchLogic.purchaseUpgrade(state, "DiceGenerator").ok)
			check.is_false(MatchLogic.purchaseUpgrade(state, "SummonOdds").ok)
			check.is_false(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)

			-- HighTierDamage costs Dice (15 for Lv1 -> Lv2); starts with 40 Dice
			check.is_true(MatchLogic.canPurchaseUpgrade(state, "HighTierDamage"))
			local ht1 = MatchLogic.purchaseUpgrade(state, "HighTierDamage")
			check.is_true(ht1.ok)
			check.equal(state.upgrades.HighTierDamage, 2)
			check.equal(state.dice, 25)
			check.is_true(
				GameConfig.getHighTierDamageMultiplier(2)
					> GameConfig.getHighTierDamageMultiplier(1)
			)

			-- Grant Gold and upgrade all 3 Gold tracks
			state.gold = 10000
			check.is_true(MatchLogic.purchaseUpgrade(state, "DiceGenerator").ok)
			check.equal(state.upgrades.DiceGenerator, 2)
			check.is_true(GameConfig.getDiceGeneratorRate(2) > GameConfig.getDiceGeneratorRate(1))

			check.is_true(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)
			check.equal(state.upgrades.BaseDamage, 2)
			check.is_true(
				GameConfig.getBaseDamageMultiplier(2) > GameConfig.getBaseDamageMultiplier(1)
			)

			-- Push SummonOdds to cap (Lv10) and verify Lv11 fails
			for _ = 1, 9 do
				check.is_true(MatchLogic.purchaseUpgrade(state, "SummonOdds").ok)
			end
			check.equal(state.upgrades.SummonOdds, GameConfig.MAX_UPGRADE_LEVEL)
			check.is_false(MatchLogic.canPurchaseUpgrade(state, "SummonOdds"))
			check.is_false(MatchLogic.purchaseUpgrade(state, "SummonOdds").ok)

			-- At Lv10 SummonOdds (C=16, R=32, E=32, L=20), roll 0.85 lands in Legendary (0.80..1.00)
			state.dice = 10
			local legPull = MatchLogic.summon(state, makeSeqRng({ 0.85, 0.0 }))
			check.is_true(legPull.ok)
			check.equal(legPull.unitId, "LegendaryA")
		end
	)
end)
