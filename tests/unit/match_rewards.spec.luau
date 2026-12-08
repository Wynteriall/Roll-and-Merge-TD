--!strict

local frktest = require("../vendor/frktest/frktest")
local MatchRewards = require("../../src/shared/Modules/MatchRewards")

local test = frktest.test
local check = frktest.assert.check

test.suite("MatchRewards", function()
	test.case("grants zero rewards when defeated before Wave 5 (anti-suicide threshold)", function()
		for wave = 0, 4 do
			local r = MatchRewards.calculateRewards("Lost", wave, false)
			check.is_false(r.eligible)
			check.equal(r.lobbyGold, 0)
			check.equal(r.scrolls, 0)
			check.equal(r.charmDust, 0)
			check.equal(r.profileXp, 0)
			check.equal(r.milestonesHit, 0)
		end
	end)

	test.case(
		"scales rewards by wave, adds milestone bumps at 10/20/30/40, and adds full Wave-50 Victory bonus",
		function()
			local w5 = MatchRewards.calculateRewards("Lost", 5, false)
			check.is_true(w5.eligible)
			check.equal(w5.milestonesHit, 0)
			check.is_true(w5.lobbyGold > 0)
			check.is_true(w5.scrolls > 0)
			check.is_true(w5.charmDust > 0)
			check.is_true(w5.profileXp > 0)

			local w9 = MatchRewards.calculateRewards("Lost", 9, false)
			local w10 = MatchRewards.calculateRewards("Lost", 10, false)
			check.equal(w9.milestonesHit, 0)
			check.equal(w10.milestonesHit, 1)
			check.is_true(w10.lobbyGold - w9.lobbyGold > MatchRewards.LOBBY_GOLD_PER_WAVE)

			local w40 = MatchRewards.calculateRewards("Lost", 40, false)
			check.equal(w40.milestonesHit, 4)

			local loss50 = MatchRewards.calculateRewards("Lost", 50, false)
			local win50 = MatchRewards.calculateRewards("Won", 50, false)
			check.is_true(win50.isVictory)
			check.equal(win50.milestonesHit, 4)
			check.equal(win50.lobbyGold - loss50.lobbyGold, MatchRewards.LOBBY_GOLD_VICTORY_BONUS)
			check.equal(win50.scrolls - loss50.scrolls, MatchRewards.SCROLLS_VICTORY_BONUS)
			check.equal(win50.charmDust - loss50.charmDust, MatchRewards.CHARM_DUST_VICTORY_BONUS)
			check.equal(win50.profileXp - loss50.profileXp, MatchRewards.PROFILE_XP_VICTORY_BONUS)
		end
	)

	test.case(
		"applies 2x Rewards multiplier cleanly and formats MM:SS duration & end reasons",
		function()
			local base = MatchRewards.calculateRewards("Won", 50, false)
			local doubled = MatchRewards.calculateRewards("Won", 50, true)
			check.equal(doubled.multiplier, 2)
			check.equal(doubled.lobbyGold, base.lobbyGold * 2)
			check.equal(doubled.scrolls, base.scrolls * 2)
			check.equal(doubled.charmDust, base.charmDust * 2)
			check.equal(doubled.profileXp, base.profileXp * 2)

			check.equal(MatchRewards.formatDuration(-5), "00:00")
			check.equal(MatchRewards.formatDuration(0), "00:00")
			check.equal(MatchRewards.formatDuration(65.9), "01:05")
			check.equal(MatchRewards.formatDuration(612), "10:12")

			check.equal(MatchRewards.getEndReasonHeadline("Won", "VictoryWave50"), "VICTORY!")
			check.equal(MatchRewards.getEndReasonHeadline("Lost", "OverflowCountdown"), "DEFEAT")
			check.is_true(
				string.find(
					MatchRewards.getEndReasonSubtitle("Lost", "OverflowCountdown"),
					"Overflow"
				) ~= nil
			)
			check.is_true(
				string.find(MatchRewards.getEndReasonSubtitle("Lost", "BossTimer"), "Boss") ~= nil
			)
		end
	)
end)
