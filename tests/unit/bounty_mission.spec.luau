--!strict

local frktest = require("../vendor/frktest/frktest")
local BountyMissionLogic = require("../../src/shared/Modules/BountyMissionLogic")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchSession = require("../../src/shared/Modules/MatchSession")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")

local test = frktest.test
local check = frktest.assert.check

local function makeConstRng(value: number): () -> number
	return function(): number
		return value
	end
end

local function makeTile(unitId: MatchTypes.UnitId, count: number): MatchTypes.TileState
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

test.suite("BountyMissionLogic", function()
	test.case(
		"triggers escalating Bounty off cooldown, pays Gold/Dice on clear, and advances tier",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 3
			state.nextWaveCountdown = 100
			check.is_true(BountyMissionLogic.canTriggerBounty(state))
			check.equal(state.bountyTier, 1)

			local res = BountyMissionLogic.triggerBounty(state)
			check.is_true(res.ok)
			check.is_true(state.activeBountyEnemyId ~= nil)
			check.is_false(BountyMissionLogic.canTriggerBounty(state))
			check.equal(#state.enemies, 1)
			check.is_true(state.enemies[1].isBounty == true)

			-- Second trigger while active is rejected
			local dup = BountyMissionLogic.triggerBounty(state)
			check.is_false(dup.ok)

			-- Defeat Bounty before timer expires -> pays Tier 1 Gold & Dice and unlocks Tier 2
			local tier1 = GameConfig.BOUNTY_TIERS[1]
			local goldBefore = state.gold
			local diceBefore = state.dice
			local killGold = state.enemies[1].killGold
			state.enemies[1].hp = 1
			state.enemies[1].shield = 0
			state.enemies[1].debuffs.burnDps = 100
			state.enemies[1].debuffs.burnTimer = 1.0
			CombatLogic.step(state, 0.1, makeConstRng(0.99))

			check.equal(state.activeBountyEnemyId, nil)
			check.equal(state.bountyTier, 2)
			check.equal(state.gold, goldBefore + killGold + tier1.goldReward)
			check.equal(state.dice, diceBefore + tier1.diceReward)
			check.is_true(state.bountyCooldownRemaining > 0)
			check.is_false(BountyMissionLogic.canTriggerBounty(state))

			-- After cooldown ticks down, Tier 2 is ready
			CombatLogic.step(state, tier1.cooldownSeconds + 1, makeConstRng(0.99))
			check.is_true(BountyMissionLogic.canTriggerBounty(state))
		end
	)

	test.case(
		"Bounty timer expiry is strictly non-lethal, removes target cleanly, grants no payout, and keeps tier",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 3
			state.nextWaveCountdown = 100
			local res = BountyMissionLogic.triggerBounty(state)
			check.is_true(res.ok)
			local goldBefore = state.gold
			local diceBefore = state.dice

			local tier1 = GameConfig.BOUNTY_TIERS[1]
			local step = CombatLogic.step(state, tier1.timerSeconds + 0.5, makeConstRng(0.99))
			check.is_false(step.lostNow)
			check.equal(state.status, "Active")
			check.equal(state.activeBountyEnemyId, nil)
			check.equal(#state.enemies, 0)
			check.equal(state.bountyTier, 1)
			check.equal(state.gold, goldBefore)
			check.equal(state.dice, diceBefore)
		end
	)

	test.case(
		"Static In-Match Missions award one-time Gold/Dice payouts deterministically without duplicates",
		function()
			local state = MatchLogic.createInitialState()
			state.gold = 0
			state.dice = 0

			-- 1. Triple stack mission ("triple_stack")
			state.tiles[1] = makeTile("C1_Trooper", 3)
			local awarded1 = BountyMissionLogic.evaluateMissions(state)
			check.equal(#awarded1, 1)
			check.equal(awarded1[1], "triple_stack")
			local goldAfter1 = state.gold
			local diceAfter1 = state.dice
			check.is_true(goldAfter1 > 0 and diceAfter1 > 0)

			-- Re-evaluating does NOT double pay
			local repeatAward = BountyMissionLogic.evaluateMissions(state)
			check.equal(#repeatAward, 0)
			check.equal(state.gold, goldAfter1)
			check.equal(state.dice, diceAfter1)

			-- 2. Double triple + Full Squad (all 6 Commons)
			state.tiles[2] = makeTile("C2_Marksman", 3)
			state.tiles[3] = makeTile("C3_Collector", 1)
			state.tiles[4] = makeTile("C4_Scatter", 1)
			state.tiles[5] = makeTile("C5_Relay", 1)
			state.tiles[6] = makeTile("C6_Coolant", 1)
			local awarded2 = BountyMissionLogic.evaluateMissions(state)
			check.equal(#awarded2, 2)
			check.is_true(state.completedMissions["two_triples"] == true)
			check.is_true(state.completedMissions["collect_all_commons"] == true)

			-- 3. Bad-luck pity mission via centralized MatchSession.dispatch Summon calls (6 consecutive Commons)
			local pitySession = MatchSession.create({ rng = makeConstRng(0.05) })
			local pityState = MatchSession.getState(pitySession)
			pityState.dice = 100
			for _ = 1, 6 do
				local dOut = MatchSession.dispatch(pitySession, { kind = "Summon" })
				check.is_true(dOut.result.ok)
			end
			check.is_true(pityState.completedMissions["bad_luck_pity"] == true)
			check.equal(bit32.band(BountyMissionLogic.computeCompletedMissionMask(pityState), 8), 8)

			-- Verify full mask on primary test state too
			state.consecutiveCommonSummons = 6
			local awarded3 = BountyMissionLogic.evaluateMissions(state)
			check.equal(#awarded3, 1)
			check.equal(awarded3[1], "bad_luck_pity")
			check.equal(BountyMissionLogic.computeCompletedMissionMask(state), 1 + 2 + 4 + 8)
		end
	)
end)
