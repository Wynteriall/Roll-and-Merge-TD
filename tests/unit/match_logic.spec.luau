--!strict

local frktest = require("../vendor/frktest/frktest")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")

local test = frktest.test
local check = frktest.assert.check

type UnitId = MatchTypes.UnitId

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

local function makeTile(unitId: UnitId, count: number): MatchTypes.TileState
	local units: { MatchTypes.UnitInstanceState } = {}
	for _ = 1, count do
		table.insert(units, MatchLogic.createUnitInstance())
	end
	return {
		unitId = unitId,
		count = count,
		units = units,
	}
end

test.suite("MatchLogic", function()
	test.case(
		"starts with 40 Dice, 0 Gold, Active status, Lv1 upgrades, and 3s wave prep",
		function()
			local state = MatchLogic.createInitialState()
			check.equal(state.status, "Active")
			check.equal(state.dice, 40)
			check.equal(state.gold, 0)
			check.equal(state.wave, 0)
			check.equal(state.nextWaveCountdown, GameConfig.INITIAL_WAVE_PREP_SECONDS)
			check.equal(state.diceGeneratorProgress, 0)
			check.equal(state.overflowCountdown, 0)
			check.equal(state.spawnedInWave, 0)
			check.equal(state.nextZoneId, 1)
			check.equal(state.upgrades.DiceGenerator, 1)
			check.equal(state.upgrades.SummonOdds, 1)
			check.equal(state.upgrades.BaseDamage, 1)
			check.equal(state.upgrades.HighTierDamage, 1)
			check.equal(#state.enemies, 0)
			check.equal(#state.trackZones, 0)
			for i = 1, GameConfig.GRID_SIZE do
				check.equal(state.tiles[i], nil)
			end
		end
	)

	test.case(
		"ticks fractional Dice Generator continuously while Active and pauses when Lost",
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
			local gainedLost = MatchLogic.tickDiceGenerator(state, 10.0)
			check.equal(gainedLost, 0)
			check.equal(state.dice, 41)
			check.is_true(math.abs(state.diceGeneratorProgress - 0.25) < 1e-6)
		end
	)

	test.case(
		"summon rolls across unlocked Common/Rare/Epic/Legendary pools, auto-stacks, and enforces BOARD_UNIT_CAP",
		function()
			local state = MatchLogic.createInitialState()
			state.upgrades.SummonOdds = GameConfig.MAX_UPGRADE_LEVEL
			-- At Lv10 SummonOdds weights are: Common 16, Rare 32, Epic 32, Legendary 20 (sum 100).
			-- Each summon draws 2 RNG values: (rarityRoll, unitRoll).
			-- 0.00 -> Common, 0.00 -> C1_Trooper (tile 1)
			-- 0.00 -> Common, 0.50 -> C4_Scatter (tile 2)
			-- 0.00 -> Common, 0.00 -> C1_Trooper (stacks onto tile 1)
			-- 0.85 -> Legendary, 0.00 -> L1_Goliath (tile 3, maxStack=1)
			-- 0.85 -> Legendary, 0.00 -> L1_Goliath (maxStack=1 -> new tile 4)
			local rng = makeSeqRng({ 0.0, 0.0, 0.0, 0.5, 0.0, 0.0, 0.85, 0.0, 0.85, 0.0 })

			local r1 = MatchLogic.summon(state, rng)
			check.is_true(r1.ok)
			check.equal(r1.tileIndex, 1)
			check.equal(r1.unitId, "C1_Trooper")
			check.equal(state.dice, 30)

			local r2 = MatchLogic.summon(state, rng)
			check.is_true(r2.ok)
			check.equal(r2.tileIndex, 2)
			check.equal(r2.unitId, "C4_Scatter")
			check.equal(state.dice, 20)

			local r3 = MatchLogic.summon(state, rng)
			check.is_true(r3.ok)
			check.equal(r3.tileIndex, 1)
			check.equal(r3.unitId, "C1_Trooper")
			local t1 = state.tiles[1]
			check.is_true(t1 ~= nil and t1.count == 2 and #t1.units == 2)
			check.equal(state.tiles[3], nil)
			check.equal(state.dice, 10)

			state.dice = 20
			local r4 = MatchLogic.summon(state, rng)
			check.is_true(r4.ok)
			check.equal(r4.tileIndex, 3)
			check.equal(r4.unitId, "L1_Goliath")
			local r5 = MatchLogic.summon(state, rng)
			check.is_true(r5.ok)
			check.equal(r5.tileIndex, 4)
			check.equal(r5.unitId, "L1_Goliath")
			check.equal(MatchLogic.getTotalBoardUnits(state), 5)

			-- Enforce BOARD_UNIT_CAP (20) even when empty tiles remain
			state.tiles[3] = makeTile("C2_Marksman", 3)
			state.tiles[4] = makeTile("C2_Marksman", 3)
			state.tiles[5] = makeTile("C3_Collector", 3)
			state.tiles[6] = makeTile("C5_Relay", 3)
			state.tiles[7] = makeTile("C6_Coolant", 3)
			state.tiles[8] = makeTile("C4_Scatter", 2)
			check.equal(MatchLogic.getTotalBoardUnits(state), GameConfig.BOARD_UNIT_CAP)
			check.is_false(MatchLogic.hasAnySummonSlot(state))
			check.is_false(MatchLogic.canSummon(state))
			local rCap = MatchLogic.summon(state, makeSeqRng({ 0.0, 0.0 }))
			check.is_false(rCap.ok)
			check.equal(state.dice, 0)

			-- Insufficient dice fails even on empty board
			local emptyState = MatchLogic.createInitialState()
			emptyState.dice = 9
			check.is_false(MatchLogic.canSummon(emptyState))
			local rPoor = MatchLogic.summon(emptyState, makeSeqRng({ 0.0, 0.0 }))
			check.is_false(rPoor.ok)
			check.equal(emptyState.dice, 9)
		end
	)

	test.case(
		"moveOrSwapTile moves, swaps, and combines stacks while preserving per-unit instance state",
		function()
			local state = MatchLogic.createInitialState()
			local u1 = MatchLogic.createUnitInstance(2)
			u1.energy = 36
			u1.shotCount = 3
			local u2 = MatchLogic.createUnitInstance(1)
			u2.energy = 12
			state.tiles[1] = {
				unitId = "C1_Trooper",
				count = 2,
				units = { u1, u2 },
			}

			-- Move to empty
			local m1 = MatchLogic.moveOrSwapTile(state, 1, 5)
			check.is_true(m1.ok)
			check.equal(state.tiles[1], nil)
			local t5 = state.tiles[5]
			check.is_true(t5 ~= nil and t5.unitId == "C1_Trooper" and t5.count == 2)
			check.equal(t5 ~= nil and t5.units[1].energy or -1, 36)
			check.equal(t5 ~= nil and t5.units[1].shotCount or -1, 3)

			-- Swap different tiles
			state.tiles[6] = makeTile("C5_Relay", 1)
			local m2 = MatchLogic.moveOrSwapTile(state, 5, 6)
			check.is_true(m2.ok)
			local t5After = state.tiles[5]
			local t6After = state.tiles[6]
			check.is_true(t5After ~= nil and t5After.unitId == "C5_Relay" and t5After.count == 1)
			check.is_true(t6After ~= nil and t6After.unitId == "C1_Trooper" and t6After.count == 2)
			check.equal(t6After ~= nil and t6After.units[1].energy or -1, 36)

			-- Combine matching without remainder (1 + 2 -> 3, source cleared)
			local u3 = MatchLogic.createUnitInstance(1)
			u3.energy = 48
			state.tiles[2] = {
				unitId = "C1_Trooper",
				count = 1,
				units = { u3 },
			}
			local m3 = MatchLogic.moveOrSwapTile(state, 2, 6)
			check.is_true(m3.ok)
			check.equal(state.tiles[2], nil)
			local t6Combined = state.tiles[6]
			check.is_true(t6Combined ~= nil and t6Combined.count == 3 and #t6Combined.units == 3)
			check.equal(t6Combined ~= nil and t6Combined.units[3].energy or -1, 48)

			-- Combine matching with remainder (2 + 2 -> target 3, source 1)
			state.tiles[3] = makeTile("C2_Marksman", 2)
			state.tiles[4] = makeTile("C2_Marksman", 2)
			local m4 = MatchLogic.moveOrSwapTile(state, 3, 4)
			check.is_true(m4.ok)
			local t3Rem = state.tiles[3]
			local t4Full = state.tiles[4]
			check.is_true(t3Rem ~= nil and t3Rem.count == 1 and #t3Rem.units == 1)
			check.is_true(t4Full ~= nil and t4Full.count == 3 and #t4Full.units == 3)

			-- Invalid moves fail cleanly
			check.is_false(MatchLogic.moveOrSwapTile(state, 10, 11).ok)
			check.is_false(MatchLogic.moveOrSwapTile(state, 4, 4).ok)
			check.is_false(MatchLogic.moveOrSwapTile(state, 4, 99).ok)
		end
	)

	test.case(
		"mergeTile promotes Common->Rare->Epic->Legendary and blocks Legendary merge",
		function()
			local state = MatchLogic.createInitialState()

			-- Common x3 -> Rare
			state.tiles[1] = makeTile("C1_Trooper", 3)
			check.is_true(MatchLogic.canMergeTile(state, 1))
			local resRare = MatchLogic.mergeTile(state, 1, makeSeqRng({ 0.0 }))
			check.is_true(resRare.ok)
			check.equal(resRare.unitId, "R1_Gunner")
			check.equal(GameConfig.getUnitDef(resRare.unitId :: UnitId).rarity, "Rare")

			-- Rare x3 -> Epic
			state.tiles[2] = makeTile("R1_Gunner", 3)
			check.is_true(MatchLogic.canMergeTile(state, 2))
			local resEpic = MatchLogic.mergeTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_true(resEpic.ok)
			check.equal(resEpic.unitId, "E1_Siege")
			check.equal(GameConfig.getUnitDef(resEpic.unitId :: UnitId).rarity, "Epic")

			-- Epic x3 -> Legendary
			state.tiles[3] = makeTile("E1_Siege", 3)
			check.is_true(MatchLogic.canMergeTile(state, 3))
			local resLeg = MatchLogic.mergeTile(state, 3, makeSeqRng({ 0.0 }))
			check.is_true(resLeg.ok)
			check.equal(resLeg.unitId, "L1_Goliath")
			check.equal(GameConfig.getUnitDef(resLeg.unitId :: UnitId).rarity, "Legendary")

			-- Legendary cannot merge further
			check.is_false(MatchLogic.canMergeTile(state, 3))
			local resBlocked = MatchLogic.mergeTile(state, 3, makeSeqRng({ 0.0 }))
			check.is_false(resBlocked.ok)
		end
	)

	test.case(
		"peelRerollTile guarantees different Common ID, supports x1 on full board, and peels x2/x3",
		function()
			local state = MatchLogic.createInitialState()
			state.dice = 100

			-- x1 in-place on full 18/18 board works and never rolls same unitId
			for i = 1, GameConfig.GRID_SIZE do
				state.tiles[i] = makeTile("C1_Trooper", 1)
			end
			check.is_true(MatchLogic.canPeelRerollTile(state, 1))
			local r1 = MatchLogic.peelRerollTile(state, 1, makeSeqRng({ 0.0 }))
			check.is_true(r1.ok)
			check.equal(r1.tileIndex, 1)
			check.equal(r1.unitId, "C2_Marksman")
			check.equal(state.dice, 97)

			-- x2/x3 on full 18/18 board is blocked without deducting dice
			state.tiles[2] = makeTile("C1_Trooper", 2)
			check.is_false(MatchLogic.canPeelRerollTile(state, 2))
			local rBlocked = MatchLogic.peelRerollTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_false(rBlocked.ok)
			check.equal(state.dice, 97)

			-- Freeing a slot enables x2 peel: peels last unit and auto-stacks onto matching tile
			state.tiles[18] = nil
			state.tiles[3] = makeTile("C2_Marksman", 1)
			check.is_true(MatchLogic.canPeelRerollTile(state, 2))
			-- Alternatives for C1_Trooper start with C2_Marksman -> rng 0.0 picks C2_Marksman -> stacks onto tile 1 (already C2_Marksman x1)
			local rPeelStack = MatchLogic.peelRerollTile(state, 2, makeSeqRng({ 0.0 }))
			check.is_true(rPeelStack.ok)
			check.equal(rPeelStack.tileIndex, 1)
			check.equal(rPeelStack.unitId, "C2_Marksman")
			local t2After = state.tiles[2]
			local t1After = state.tiles[1]
			check.is_true(t2After ~= nil and t2After.count == 1 and #t2After.units == 1)
			check.is_true(t1After ~= nil and t1After.count == 2 and #t1After.units == 2)
			check.equal(state.dice, 94)
		end
	)

	test.case(
		"sellTileUnit pops 1 unit at a time and grants exploit-safe rarity-scaled Dice",
		function()
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Common < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Rare < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Epic < GameConfig.SUMMON_COST)
			check.is_true(GameConfig.SELL_REFUND_BY_RARITY.Legendary < GameConfig.SUMMON_COST)
			check.equal(GameConfig.SELL_REFUND_BY_RARITY.Champion, 10)

			local state = MatchLogic.createInitialState()
			state.dice = 0
			state.tiles[1] = makeTile("C4_Scatter", 3)

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 2)
			local t1a = state.tiles[1]
			check.is_true(t1a ~= nil and t1a.count == 2 and #t1a.units == 2)

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 4)

			check.is_true(MatchLogic.sellTileUnit(state, 1).ok)
			check.equal(state.dice, 6)
			check.equal(state.tiles[1], nil)

			check.is_false(MatchLogic.sellTileUnit(state, 1).ok)
		end
	)

	test.case(
		"purchaseUpgrade validates Gold/Dice currencies, unlocked tracks for 24-Defender roster, and level caps",
		function()
			local state = MatchLogic.createInitialState()

			-- Gold tracks fail at 0 Gold
			check.is_false(MatchLogic.canPurchaseUpgrade(state, "DiceGenerator"))
			check.is_false(MatchLogic.purchaseUpgrade(state, "DiceGenerator").ok)
			check.is_false(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)

			-- SummonOdds & HighTierDamage are unlocked now that Rare/Epic/Legendary pools exist
			state.gold = 10000
			check.is_true(MatchLogic.isUpgradeTrackUnlocked("SummonOdds"))
			check.is_true(MatchLogic.isUpgradeTrackUnlocked("HighTierDamage"))
			check.is_true(MatchLogic.canPurchaseUpgrade(state, "SummonOdds"))
			check.is_true(MatchLogic.canPurchaseUpgrade(state, "HighTierDamage"))

			local oddsRes = MatchLogic.purchaseUpgrade(state, "SummonOdds")
			check.is_true(oddsRes.ok)
			check.equal(state.upgrades.SummonOdds, 2)

			local htRes = MatchLogic.purchaseUpgrade(state, "HighTierDamage")
			check.is_true(htRes.ok)
			check.equal(state.upgrades.HighTierDamage, 2)
			check.equal(
				state.dice,
				GameConfig.STARTING_DICE - GameConfig.UPGRADE_COSTS.HighTierDamage[1]
			)
			check.is_true(
				GameConfig.getDamageMultiplierForRarity("Legendary", state.upgrades)
					> GameConfig.getHighTierDamageMultiplier(1)
			)

			-- Upgrade Gold tracks (DiceGenerator, BaseDamage)
			check.is_true(MatchLogic.purchaseUpgrade(state, "DiceGenerator").ok)
			check.equal(state.upgrades.DiceGenerator, 2)
			check.is_true(GameConfig.getDiceGeneratorRate(2) > GameConfig.getDiceGeneratorRate(1))

			check.is_true(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)
			check.equal(state.upgrades.BaseDamage, 2)
			check.is_true(
				GameConfig.getDamageMultiplierForRarity("Common", state.upgrades)
					> GameConfig.getBaseDamageMultiplier(1)
			)

			-- Push BaseDamage to cap (Lv10) and verify Lv11 fails
			for _ = 1, 8 do
				check.is_true(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)
			end
			check.equal(state.upgrades.BaseDamage, GameConfig.MAX_UPGRADE_LEVEL)
			check.is_false(MatchLogic.canPurchaseUpgrade(state, "BaseDamage"))
			check.is_false(MatchLogic.purchaseUpgrade(state, "BaseDamage").ok)
		end
	)
end)
