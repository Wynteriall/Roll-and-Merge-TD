--!strict

local frktest = require("../vendor/frktest/frktest")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")

local test = frktest.test
local check = frktest.assert.check

test.suite("CombatLogic", function()
	test.case(
		"TrackGeometry wraps oval positions seamlessly and provides deterministic Active and Dormant 6x3 grids",
		function()
			local loopLen = TrackGeometry.getLoopLength()
			check.is_true(loopLen > 50)

			local startSample = TrackGeometry.sampleTrackPosition(0)
			local wrappedSample = TrackGeometry.sampleTrackPosition(loopLen)
			check.is_true(math.abs(startSample.x - wrappedSample.x) < 1e-4)
			check.is_true(math.abs(startSample.z - wrappedSample.z) < 1e-4)

			-- Active and Dormant grids mirror across Z = 0
			local active1 = TrackGeometry.getTilePosition("Active", 1)
			local dormant1 = TrackGeometry.getTilePosition("Dormant", 1)
			check.equal(active1.col, 1)
			check.equal(active1.row, 1)
			check.is_true(math.abs(active1.x - dormant1.x) < 1e-4)
			check.is_true(active1.z > 0)
			check.is_true(dormant1.z < 0)
			check.is_true(math.abs(active1.z + dormant1.z) < 1e-4)

			-- Tile 18 is col 6, row 3
			local active18 = TrackGeometry.getTilePosition("Active", 18)
			check.equal(active18.col, 6)
			check.equal(active18.row, 3)
			check.is_true(active18.x > active1.x)
			check.is_true(active18.z > active1.z)
		end
	)

	test.case(
		"spawns Wave 1 after 3s prep, awards Wave Spawn Gold, staggers 10 enemies, starts Wave 2 after 10s, and tracks monotonic distance past loop wrap",
		function()
			local state = MatchLogic.createInitialState()

			-- 2.0s elapsed: still in prep, no wave started
			local r0 = CombatLogic.stepCombat(state, 2.0)
			check.equal(state.wave, 0)
			check.equal(r0.waveStarted, nil)
			check.equal(#state.enemies, 0)
			check.equal(state.gold, 0)
			check.is_true(math.abs(state.elapsedSeconds - 2.0) < 1e-6)

			-- +1.0s (total 3.0s): Wave 1 starts immediately with Gold payout and first staggered spawn
			local r1 = CombatLogic.stepCombat(state, 1.0)
			check.equal(state.wave, 1)
			check.equal(r1.waveStarted, 1)
			check.equal(r1.waveGoldAwarded, GameConfig.getWaveSpawnGold(1))
			check.equal(state.gold, GameConfig.getWaveSpawnGold(1))
			check.equal(#state.enemies, 1)
			check.equal(state.pendingWaveSpawns, GameConfig.ENEMIES_PER_WAVE - 1)
			check.is_true(
				math.abs(state.nextWaveCountdown - GameConfig.WAVE_INTERVAL_SECONDS) < 1e-6
			)

			-- Step 9 more times at 0.5s intervals (4.5s) -> all 10 Wave 1 enemies spawned
			for _ = 1, 9 do
				CombatLogic.stepCombat(state, 0.5)
			end
			check.equal(#state.enemies, GameConfig.ENEMIES_PER_WAVE)
			check.equal(state.pendingWaveSpawns, 0)

			-- Advance remaining 5.5s -> Wave 2 triggers at 10s cadence
			local wave2Triggered = false
			for _ = 1, 11 do
				local step = CombatLogic.stepCombat(state, 0.5)
				if step.waveStarted == 2 then
					wave2Triggered = true
				end
			end
			check.is_true(wave2Triggered)
			check.equal(state.wave, 2)

			-- Advance far enough that enemy #1 exceeds full loop length and verify monotonic distance
			local loopLen = TrackGeometry.getLoopLength()
			local prevDist = state.enemies[1].totalDistanceTraveled
			for _ = 1, 40 do
				CombatLogic.stepCombat(state, 0.25)
				local curDist = state.enemies[1].totalDistanceTraveled
				check.is_true(curDist > prevDist)
				prevDist = curDist
			end
			check.is_true(state.enemies[1].totalDistanceTraveled > loopLen)
		end
	)

	test.case(
		"unified stack targeting selects furthest-traveled enemy in range, scales linearly by stackCount, applies upgrade multipliers, and awards Kill Gold",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100

			-- Find a track distance right in front of Active tile 18 (col 6, row 3: bottom-right near bottom track)
			local tilePos = TrackGeometry.getTilePosition("Active", 18)
			local loopLen = TrackGeometry.getLoopLength()
			local nearDist = 0
			local bestDistSq = math.huge
			for d = 0, math.floor(loopLen), 1 do
				local p = TrackGeometry.sampleTrackPosition(d)
				local dx = p.x - tilePos.x
				local dz = p.z - tilePos.z
				local dSq = dx * dx + dz * dz
				if dSq < bestDistSq then
					bestDistSq = dSq
					nearDist = d
				end
			end

			-- Place two enemies in range: Enemy 1 has lower totalDistanceTraveled, Enemy 2 has wrapped +1 loop (higher totalDistanceTraveled)
			state.enemies = {
				{
					id = 1,
					hp = 1000,
					maxHp = 1000,
					speed = 0,
					totalDistanceTraveled = nearDist,
					killGold = 5,
				},
				{
					id = 2,
					hp = 1000,
					maxHp = 1000,
					speed = 0,
					totalDistanceTraveled = nearDist + loopLen,
					killGold = 7,
				},
			}

			-- Place CommonA x3 on tile 18 (base damage 10 * 3 = 30), upgrade BaseDamage to Lv3 (1.5x -> 45)
			state.upgrades.BaseDamage = 3
			state.upgrades.HighTierDamage = 5 -- must NOT affect CommonA
			state.tiles[18] = { unitId = "CommonA", count = 3, attackCooldown = 0 }

			local step1 = CombatLogic.stepCombat(state, 0.1)
			check.equal(#step1.shots, 1)
			check.equal(step1.shots[1].tileIndex, 18)
			check.equal(step1.shots[1].enemyId, 2) -- furthest traveled selected
			check.is_true(math.abs(step1.shots[1].damage - 45) < 1e-4)
			check.is_true(math.abs(state.enemies[2].hp - 955) < 1e-4)
			check.equal(state.enemies[1].hp, 1000)

			-- Replace with ChampionX x1 (base 420) with HighTierDamage Lv5 (2.2x -> 924)
			state.tiles[18] = { unitId = "ChampionX", count = 1, attackCooldown = 0 }
			state.enemies[2].hp = 300 -- will die in 1 shot
			local step2 = CombatLogic.stepCombat(state, 0.1)
			check.equal(#step2.shots, 1)
			check.is_true(math.abs(step2.shots[1].damage - 924) < 1e-4)
			check.equal(#step2.kills, 1)
			check.equal(step2.kills[1].enemyId, 2)
			check.equal(step2.kills[1].goldAwarded, 7)
			check.equal(state.gold, 7)
			-- Dead enemy removed, only enemy 1 remains
			check.equal(#state.enemies, 1)
			check.equal(state.enemies[1].id, 1)
		end
	)

	test.case(
		"reaching MOB_CAP starts 10s Overflow Countdown, cancels if mobs drop below cap, keeps spawning, and transitions to Lost at 0s",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 6
			state.nextWaveCountdown = 100
			for i = 1, GameConfig.MOB_CAP - 1 do
				table.insert(state.enemies, {
					id = i,
					hp = 100,
					maxHp = 100,
					speed = 10,
					totalDistanceTraveled = i,
					killGold = 3,
				})
			end
			state.nextEnemyId = GameConfig.MOB_CAP
			state.pendingWaveSpawns = 2
			state.spawnCooldown = 0

			-- Crossing MOB_CAP starts the 10s Overflow Countdown instead of instant defeat
			local enterStep = CombatLogic.stepCombat(state, 0.1)
			check.is_false(enterStep.lostNow)
			check.equal(state.status, "Active")
			check.equal(#state.enemies, GameConfig.MOB_CAP)
			check.is_true(
				math.abs(state.overflowCountdown - GameConfig.OVERFLOW_COUNTDOWN_SECONDS) < 1e-5
			)

			-- Stepping 1.0s ticks countdown to 9.0s AND continues spawning remaining wave enemies
			local tickStep = CombatLogic.stepCombat(state, 1.0)
			check.is_false(tickStep.lostNow)
			check.equal(state.status, "Active")
			check.is_true(#state.enemies > GameConfig.MOB_CAP)
			check.is_true(math.abs(state.overflowCountdown - 9.0) < 1e-5)

			-- Dropping below MOB_CAP cancels the Overflow Countdown immediately
			while #state.enemies >= GameConfig.MOB_CAP do
				table.remove(state.enemies)
			end
			CombatLogic.stepCombat(state, 0.25)
			check.equal(state.overflowCountdown, 0)
			check.equal(state.status, "Active")

			-- Re-entering MOB_CAP restarts a fresh 10s countdown and loses once it expires
			table.insert(state.enemies, {
				id = 999,
				hp = 100,
				maxHp = 100,
				speed = 10,
				totalDistanceTraveled = 0,
				killGold = 3,
			})
			CombatLogic.stepCombat(state, 0.1)
			check.is_true(
				math.abs(state.overflowCountdown - GameConfig.OVERFLOW_COUNTDOWN_SECONDS) < 1e-5
			)

			local lostAtStep = false
			for _ = 1, 20 do
				local s = CombatLogic.stepCombat(state, 0.5)
				if s.lostNow then
					lostAtStep = true
					break
				end
			end
			check.is_true(lostAtStep)
			check.equal(state.status, "Lost")
			check.equal(state.endReason, "OverflowCountdown")
			check.equal(state.overflowCountdown, 0)

			-- Subsequent combat and dice generator ticks are halted
			local distBefore = state.enemies[1].totalDistanceTraveled
			local diceBefore = state.dice
			local postLoss = CombatLogic.stepCombat(state, 5.0)
			check.is_false(postLoss.lostNow)
			check.equal(state.enemies[1].totalDistanceTraveled, distBefore)
			check.equal(MatchLogic.tickDiceGenerator(state, 5.0), 0)
			check.equal(state.dice, diceBefore)

			-- Reset restores active empty state
			local fresh = MatchLogic.resetMatchState()
			check.equal(fresh.status, "Active")
			check.equal(fresh.endReason, "None")
			check.equal(fresh.overflowCountdown, 0)
			check.equal(#fresh.enemies, 0)
			check.equal(fresh.wave, 0)
			check.equal(fresh.dice, GameConfig.STARTING_DICE)
		end
	)

	test.case(
		"caps wave progression at Wave 50 and transitions to Won once all Wave 50 enemies are cleared",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = GameConfig.MAX_WAVES - 1
			state.nextWaveCountdown = 0.5

			-- Step 0.5s -> Wave 50 starts and never advances to Wave 51
			local w50 = CombatLogic.stepCombat(state, 0.5)
			check.equal(state.wave, GameConfig.MAX_WAVES)
			check.equal(w50.waveStarted, GameConfig.MAX_WAVES)
			check.equal(state.nextWaveCountdown, 0)
			check.equal(state.status, "Active")

			-- Drain remaining Wave 50 spawns without winning while enemies are alive
			for _ = 1, 20 do
				CombatLogic.stepCombat(state, 0.5)
			end
			check.equal(state.wave, GameConfig.MAX_WAVES)
			check.equal(state.pendingWaveSpawns, 0)
			check.equal(state.status, "Active")

			-- Clearing the last enemy triggers VictoryWave50 immediately
			table.clear(state.enemies)
			local winStep = CombatLogic.stepCombat(state, 0.1)
			check.is_true(winStep.wonNow)
			check.is_false(winStep.lostNow)
			check.equal(state.status, "Won")
			check.equal(state.endReason, "VictoryWave50")

			-- Post-victory ticks remain halted
			local afterWin = CombatLogic.stepCombat(state, 5.0)
			check.is_false(afterWin.wonNow)
			check.equal(state.wave, GameConfig.MAX_WAVES)
		end
	)

	test.case("unit attack cooldowns recover even when no enemies are alive", function()
		local state = MatchLogic.createInitialState()
		state.nextWaveCountdown = 100
		state.tiles[1] = { unitId = "CommonA", count = 1, attackCooldown = 0.8 }
		CombatLogic.stepCombat(state, 0.5)
		local t1 = state.tiles[1]
		check.is_true(t1 ~= nil and math.abs(t1.attackCooldown - 0.3) < 1e-6)
		CombatLogic.stepCombat(state, 0.5)
		check.is_true(t1 ~= nil and t1.attackCooldown == 0)
	end)
end)
