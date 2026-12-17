--!strict

local frktest = require("../vendor/frktest/frktest")
local DamageResolver = require("../../src/shared/Modules/CombatInternal/DamageResolver")
local DebuffEngine = require("../../src/shared/Modules/CombatInternal/DebuffEngine")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local DebuffRules = require("../../src/shared/Modules/MatchInternal/DebuffRules")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")
local UnitBehaviorRegistry = require("../../src/shared/Modules/UnitBehaviorRegistry")

local test = frktest.test
local check = frktest.assert.check

type UnitId = MatchTypes.UnitId
type EnemyState = MatchTypes.EnemyState

local function makeConstRng(value: number): () -> number
	return function(): number
		return value
	end
end

local function makeSeqRng(values: { number }): () -> number
	local idx = 0
	return function(): number
		idx += 1
		local v = values[idx]
		if v == nil then
			return 0.99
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

local function makeEnemy(
	id: number,
	hp: number,
	dist: number,
	opts: {
		shield: number?,
		baseSpeed: number?,
		killGold: number?,
		isBoss: boolean?,
		specialization: MatchTypes.EnemySpecialization?,
	}?
): EnemyState
	local shield = if opts ~= nil and opts.shield ~= nil then opts.shield else 0
	local baseSpeed = if opts ~= nil and opts.baseSpeed ~= nil then opts.baseSpeed else 0
	local killGold = if opts ~= nil and opts.killGold ~= nil then opts.killGold else 5
	local isBoss = if opts ~= nil and opts.isBoss ~= nil then opts.isBoss else false
	local specialization: MatchTypes.EnemySpecialization = if opts ~= nil
			and opts.specialization ~= nil
		then opts.specialization
		elseif shield > 0 then "Shielded"
		else "Basic"
	return {
		id = id,
		hp = hp,
		maxHp = hp,
		shield = shield,
		maxShield = shield,
		baseSpeed = baseSpeed,
		totalDistanceTraveled = dist,
		killGold = killGold,
		isBoss = isBoss,
		specialization = specialization,
		debuffs = DebuffRules.createEnemyDebuffs(),
	}
end

local function makeEmptyStepResult(): MatchTypes.CombatStepResult
	return {
		shots = {},
		kills = {},
		goldProcs = {},
		waveStarted = nil,
		waveGoldAwarded = 0,
		miniBossBonusDice = 0,
		wonNow = false,
		lostNow = false,
	}
end

local function findNearestTrackDistance(tileIdx: number): number
	local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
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
	return nearDist
end

test.suite("CombatLogic", function()
	test.case("exposes only the slim 3-function combat seam", function()
		local exportCount = 0
		for key in pairs(CombatLogic :: { [string]: unknown }) do
			exportCount += 1
			check.is_true(key == "step" or key == "computeDebuffMask" or key == "getTileStats")
		end
		check.equal(exportCount, 3)
		check.is_true(type(CombatLogic.step) == "function")
		check.is_true(type(CombatLogic.computeDebuffMask) == "function")
		check.is_true(type(CombatLogic.getTileStats) == "function")
	end)

	test.case(
		"TrackGeometry wraps oval positions seamlessly and provides deterministic Active and Dormant 6x3 grids",
		function()
			local loopLen = TrackGeometry.getLoopLength()
			check.is_true(loopLen > 50)

			local startSample = TrackGeometry.sampleTrackPosition(0)
			local wrappedSample = TrackGeometry.sampleTrackPosition(loopLen)
			check.is_true(math.abs(startSample.x - wrappedSample.x) < 1e-4)
			check.is_true(math.abs(startSample.z - wrappedSample.z) < 1e-4)

			local sx, sz = TrackGeometry.sampleTrackXZ(0)
			check.is_true(math.abs(sx - startSample.x) < 1e-4)
			check.is_true(math.abs(sz - startSample.z) < 1e-4)

			local active1 = TrackGeometry.getTilePosition("Active", 1)
			local dormant1 = TrackGeometry.getTilePosition("Dormant", 1)
			local ax, az = TrackGeometry.getTileXZ("Active", 1)
			check.is_true(math.abs(ax - active1.x) < 1e-4)
			check.is_true(math.abs(az - active1.z) < 1e-4)
			check.equal(active1.col, 1)
			check.equal(active1.row, 1)
			check.is_true(math.abs(active1.x - dormant1.x) < 1e-4)
			check.is_true(active1.z > 0)
			check.is_true(dormant1.z < 0)
			check.is_true(math.abs(active1.z + dormant1.z) < 1e-4)
		end
	)

	test.case(
		"spawns waves on cadence, adds shields on Wave 3+ (every 3rd enemy), and spawns Mini-Boss on Wave 5 final spawn",
		function()
			local state = MatchLogic.createInitialState()

			-- Wave 1 starts at 3.0s
			local r0 = CombatLogic.step(state, 2.0, makeConstRng(0.99))
			check.equal(state.wave, 0)
			check.equal(r0.waveStarted, nil)

			local r1 = CombatLogic.step(state, 1.0, makeConstRng(0.99))
			check.equal(state.wave, 1)
			check.equal(r1.waveStarted, 1)
			check.equal(r1.waveGoldAwarded, GameConfig.getWaveSpawnGold(1))
			check.equal(#state.enemies, 1)
			check.equal(state.enemies[1].maxShield, 0)

			-- Test Wave 3 shielded enemy cadence (every 3rd spawn)
			local w3 = MatchLogic.createInitialState()
			w3.wave = 2
			w3.nextWaveCountdown = 0.5
			CombatLogic.step(w3, 0.5, makeConstRng(0.99)) -- spawns #1
			for _ = 1, 9 do
				CombatLogic.step(w3, 0.5, makeConstRng(0.99))
			end
			check.equal(w3.wave, 3)
			check.equal(#w3.enemies, 10)
			check.equal(w3.enemies[1].maxShield, 0)
			check.equal(w3.enemies[2].maxShield, 0)
			check.is_true(w3.enemies[3].maxShield > 0)
			check.is_true(w3.enemies[6].maxShield > 0)
			check.is_true(w3.enemies[9].maxShield > 0)
			check.is_false(w3.enemies[10].isBoss)

			-- Test Wave 5 Mini-Boss on 10th spawn (3.2x HP, 60% shield)
			local w5 = MatchLogic.createInitialState()
			w5.wave = 4
			w5.nextWaveCountdown = 0.5
			CombatLogic.step(w5, 0.5, makeConstRng(0.99))
			for _ = 1, 9 do
				CombatLogic.step(w5, 0.5, makeConstRng(0.99))
			end
			check.equal(w5.wave, 5)
			local boss = w5.enemies[10]
			local baseHp = GameConfig.getWaveEnemyHp(5)
			check.is_true(boss.isBoss)
			check.equal(boss.maxHp, math.floor(baseHp * GameConfig.BOSS_HP_MULT))
			check.equal(boss.maxShield, math.floor(boss.maxHp * GameConfig.BOSS_SHIELD_RATIO))
		end
	)

	test.case(
		"C1_Trooper builds energyOnHit and casts Overdrive Burst (5x 1.15x Physical, retargeting on kill)",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)

			-- Enemy 1 dies after 2 Overdrive rounds (14 * 1.15 = 16.1 each -> 32.2 > 30)
			state.enemies = {
				makeEnemy(1, 30, nearDist + 2, { killGold = 4 }),
				makeEnemy(2, 200, nearDist, { killGold = 4 }),
			}
			local tile = makeTile("C1_Trooper", 1)
			tile.units[1].energy = 60
			state.tiles[18] = tile

			local step = CombatLogic.step(state, 0.1, makeConstRng(0.99))
			check.equal(#step.shots, 5)
			check.is_true(step.shots[1].isSkill)
			check.equal(step.shots[1].enemyId, 1)
			check.equal(step.shots[2].enemyId, 1)
			-- Retargets to enemy 2 for rounds 3, 4, 5
			check.equal(step.shots[3].enemyId, 2)
			check.equal(step.shots[4].enemyId, 2)
			check.equal(step.shots[5].enemyId, 2)
			check.equal(#step.kills, 1)
			check.equal(step.kills[1].enemyId, 1)
			check.equal(tile.units[1].energy, 0)
			check.is_true(math.abs(state.enemies[1].hp - (200 - 3 * 14 * 1.15)) < 1e-4)
		end
	)

	test.case(
		"C2_Marksman prioritizes Boss, applies Wounded stacks (+15% Phys max 3), and triggers 4th-shot 1.9x Heavy Burst + 8s Wounded",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			local marksmanTuning = UnitBehaviorRegistry.getKit("C2_Marksman").tuning

			state.enemies = {
				makeEnemy(1, 5000, nearDist + 5, { isBoss = false }),
				makeEnemy(2, 3000, nearDist, { isBoss = true }),
			}
			local tile = makeTile("C2_Marksman", 1)
			state.tiles[18] = tile

			-- Shot 1: targets Boss (id=2), deals 28 * 1.35 = 37.8, applies Wounded stack 1 (4s)
			local s1 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(s1.shots[1].enemyId, 2)
			check.is_true(math.abs(s1.shots[1].damage - (28 * 1.35)) < 1e-4)
			check.equal(state.enemies[2].debuffs.woundedStacks, 1)
			check.equal(
				CombatLogic.computeDebuffMask(state.enemies[2].debuffs),
				MatchTypes.DebuffFlags.WOUNDED
			)

			-- Shots 2 & 3 build Wounded to 3 stacks
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(math.abs(s2.shots[1].damage - (28 * 1.15 * 1.35)) < 1e-4)
			check.equal(state.enemies[2].debuffs.woundedStacks, 2)

			tile.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(state.enemies[2].debuffs.woundedStacks, 3)

			-- Shot 4: Heavy Burst (1.9x) with 3 Wounded stacks (+45% Phys) and Boss mult (1.35x) + 8s Wounded
			tile.units[1].attackCooldown = 0
			local s4 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local expectedBurst = 28 * 1.9 * 1.45 * 1.35
			check.is_true(math.abs(s4.shots[1].damage - expectedBurst) < 1e-4)
			check.is_true(
				math.abs(
					state.enemies[2].debuffs.woundedTimer - marksmanTuning.woundedBurstDuration
				) < 1e-4
			)
		end
	)

	test.case("C3_Collector procs Bounty Harvest (+3 Gold) on hit when roll < 0.28", function()
		local state = MatchLogic.createInitialState()
		state.wave = 1
		state.nextWaveCountdown = 100
		local nearDist = findNearestTrackDistance(18)
		state.enemies = { makeEnemy(1, 500, nearDist) }
		state.tiles[18] = makeTile("C3_Collector", 1)

		-- rng[1] = 0.99 (no crit), rng[2] = 0.10 (< 0.28 -> Bounty Harvest proc!)
		local step = CombatLogic.step(state, 0.05, makeSeqRng({ 0.99, 0.10 }))
		check.equal(state.gold, 3)
		check.equal(#step.goldProcs, 1)
		check.equal(step.goldProcs[1].amount, 3)
		check.equal(step.shots[1].goldProc, 3)
	end)

	test.case(
		"C4_Scatter splashes nearby enemies on basic attack and casts Breach Salvo (2.2x, 8.5r)",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			local scatterTuning = UnitBehaviorRegistry.getKit("C4_Scatter").tuning
			state.enemies = {
				makeEnemy(1, 500, nearDist),
				makeEnemy(2, 500, nearDist + 3),
			}
			local tile = makeTile("C4_Scatter", 1)
			state.tiles[18] = tile

			-- Basic splash hits both enemies for 16 each
			local s1 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(s1.shots[1].shape, "Splash")
			check.is_false(s1.shots[1].isSkill)
			check.is_true(math.abs(state.enemies[1].hp - 484) < 1e-4)
			check.is_true(math.abs(state.enemies[2].hp - 484) < 1e-4)
			check.equal(tile.units[1].energy, 15)

			-- Cast Breach Salvo (2.2x = 35.2 each)
			tile.units[1].energy = 65
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(s2.shots[1].isSkill)
			check.equal(s2.shots[1].radius, scatterTuning.skillRadius)
			check.is_true(math.abs(state.enemies[1].hp - (484 - 16 * 2.2)) < 1e-4)
			check.is_true(math.abs(state.enemies[2].hp - (484 - 16 * 2.2)) < 1e-4)
		end
	)

	test.case(
		"C5_Relay EMP deals 2x to shields with leftover HP spill, buffs adjacent AS (clamped at 1.5), and casts Tempo Overclock",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 3
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(14)

			-- Tile 14 is col 2, row 3. Adjacent tiles include 8 (col 2, row 2) and 15 (col 3, row 3). Non-adjacent: tile 1 (col 1, row 1).
			local relayTile = makeTile("C5_Relay", 3)
			state.tiles[14] = relayTile
			state.tiles[15] = makeTile("C1_Trooper", 1)
			state.tiles[1] = makeTile("C1_Trooper", 1)

			-- Adjacent tile 15 gets 3 * 0.12 = +36% AS; self (14) and distant (1) get 0%
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 15).attackSpeedMultiplier - 1.36) < 1e-4
			)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 14).attackSpeedMultiplier - 1.0) < 1e-4
			)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 1).attackSpeedMultiplier - 1.0) < 1e-4
			)

			-- Test EMP 2x shield damage + leftover spill: 1 Relay unit deals 8 EMP -> 16 shield dmg.
			-- Against 10 shield: breaks 10 shield (using 5 base dmg), spills 3 base dmg to HP (100 -> 97).
			state.tiles[1] = nil
			state.tiles[14] = makeTile("C5_Relay", 1)
			state.tiles[15] = nil
			MatchLogic.markAurasDirty(state)
			state.enemies = { makeEnemy(1, 100, nearDist, { shield = 10 }) }
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(state.enemies[1].shield, 0)
			check.is_true(math.abs(state.enemies[1].hp - 97) < 1e-4)

			-- Tempo Overclock applies +35% AS surge for 4s to adjacent tiles (not self) + 1.6x EMP AoE
			local singleRelay = state.tiles[14]
			check.is_true(singleRelay ~= nil)
			if singleRelay ~= nil then
				singleRelay.units[1].energy = 70
				singleRelay.units[1].attackCooldown = 0
			end
			local sSkill = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(sSkill.shots[1].isSkill)
			check.is_true(state.tileSurges[15] ~= nil)
			check.equal(state.tileSurges[14], nil)
			-- Adjacent tile 15 now has 1 Relay (+12%) + Surge (+35%) = +47%
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 15).attackSpeedMultiplier - 1.47) < 1e-4
			)

			-- Verify MAX_ATTACK_SPEED_BONUS clamp (1.5 -> max 2.5x)
			state.tileSurges[15] = { remaining = 4.0, attackSpeedBonus = 5.0 }
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 15).attackSpeedMultiplier - 2.5) < 1e-4
			)
		end
	)

	test.case(
		"C6_Coolant supports Elemental crits, applies Cryo Chill (22%), and spawns Frost Pocket zone (40% slow)",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			local coolantTuning = UnitBehaviorRegistry.getKit("C6_Coolant").tuning

			state.enemies = { makeEnemy(1, 500, nearDist, { baseSpeed = 10 }) }
			local tile = makeTile("C6_Coolant", 1)
			state.tiles[18] = tile

			-- Basic hit with crit (0.01 < 0.08): 9 * 1.5 = 13.5 Elemental damage + 22% Chill
			local s1 = CombatLogic.step(state, 0.05, makeConstRng(0.01))
			check.is_true(s1.shots[1].isCrit)
			check.is_true(math.abs(s1.shots[1].damage - 13.5) < 1e-4)
			check.is_true(
				math.abs(state.enemies[1].debuffs.chillSlow - coolantTuning.chillSlow) < 1e-4
			)

			-- Next tick moves at 78% speed (10 * 0.78 * 0.5 = 3.9)
			local distBefore = state.enemies[1].totalDistanceTraveled
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.is_true(
				math.abs((state.enemies[1].totalDistanceTraveled - distBefore) - 3.9) < 1e-4
			)

			-- Cast Frost Pocket: spawns TrackZoneState and applies 40% Chill
			tile.units[1].energy = 65
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(s2.shots[1].isSkill)
			check.equal(#state.trackZones, 1)
			check.equal(state.trackZones[1].kind, "FrostPocket")
			check.is_true(
				math.abs(state.enemies[1].debuffs.chillSlow - coolantTuning.frostSlow) < 1e-4
			)

			-- Moves at 60% speed inside Frost Pocket (10 * 0.60 * 0.5 = 3.0)
			local distFrost = state.enemies[1].totalDistanceTraveled
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.is_true(
				math.abs((state.enemies[1].totalDistanceTraveled - distFrost) - 3.0) < 1e-4
			)
		end
	)

	test.case(
		"10s Mob Cap overflow countdown ticks at >=60 enemies, resets below 60, and triggers Lost at 0",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 6
			state.nextWaveCountdown = 100
			for i = 1, GameConfig.MOB_CAP do
				table.insert(state.enemies, makeEnemy(i, 100, i, { baseSpeed = 10 }))
			end

			-- 4.0s at 60 enemies -> overflowCountdown = 6.0, still Active
			local step1 = CombatLogic.step(state, 4.0, makeConstRng(0.99))
			check.is_false(step1.lostNow)
			check.equal(state.status, "Active")
			check.is_true(math.abs(state.overflowCountdown - 6.0) < 1e-4)

			-- Drop below MOB_CAP -> resets countdown to 0
			table.remove(state.enemies)
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.equal(state.overflowCountdown, 0)
			check.equal(state.status, "Active")

			-- Push back to MOB_CAP and let full 10s elapse -> Lost
			table.insert(state.enemies, makeEnemy(999, 100, 1, { baseSpeed = 10 }))
			local stepHalf = CombatLogic.step(state, 5.0, makeConstRng(0.99))
			check.is_false(stepHalf.lostNow)
			check.is_true(math.abs(state.overflowCountdown - 5.0) < 1e-4)

			local stepLose = CombatLogic.step(state, 5.0, makeConstRng(0.99))
			check.is_true(stepLose.lostNow)
			check.equal(state.status, "Lost")
			check.equal(state.overflowCountdown, 0)

			-- Subsequent ticks are halted
			local distBefore = state.enemies[1].totalDistanceTraveled
			local postLoss = CombatLogic.step(state, 5.0, makeConstRng(0.99))
			check.is_false(postLoss.lostNow)
			check.equal(state.enemies[1].totalDistanceTraveled, distBefore)
			check.equal(MatchLogic.tickDiceGenerator(state, 5.0), 0)
		end
	)

	test.case(
		"enforces zero hard damage-type immunities on Shielded enemies and clamps HP and Shield non-negative",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 3
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)

			local enemy = makeEnemy(1, 50, nearDist, { shield = 40, specialization = "Shielded" })
			state.enemies = { enemy }

			-- Physical hits Shield at 1x (C1_Trooper: 14 dmg -> 40 -> 26)
			state.tiles[18] = makeTile("C1_Trooper", 1)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(math.abs(enemy.shield - 26) < 1e-4)
			check.equal(enemy.hp, 50)

			-- Elemental hits Shield at 1x (C6_Coolant: 9 dmg -> 26 -> 17)
			state.tiles[18] = makeTile("C6_Coolant", 1)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(math.abs(enemy.shield - 17) < 1e-4)
			check.equal(enemy.hp, 50)

			-- EMP deals 2x to Shield (C5_Relay: 8 base -> 16 shield dmg -> 17 -> 1)
			state.tiles[18] = makeTile("C5_Relay", 1)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(math.abs(enemy.shield - 1) < 1e-4)
			check.equal(enemy.hp, 50)

			-- Second EMP hit breaks remaining 1 shield (0.5 base) and spills 7.5 base to HP (50 -> 42.5)
			local relayTile = state.tiles[18]
			if relayTile ~= nil then
				relayTile.units[1].attackCooldown = 0
			end
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(enemy.shield, 0)
			check.is_true(math.abs(enemy.hp - 42.5) < 1e-4)

			-- Overkill clamps HP and Shield strictly >= 0 and records kill cleanly
			enemy.hp = 5
			state.tiles[18] = makeTile("C2_Marksman", 1)
			local killStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(enemy.shield, 0)
			check.equal(enemy.hp, 0)
			check.equal(#killStep.kills, 1)
		end
	)

	test.case(
		"Acid amplifies Physical/EMP/Elemental damage, ticks Elemental DoT, and expires cleanly",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)

			-- 2 Acid stacks = +24% all damage across Physical (Trooper), EMP (Relay), and Elemental (Coolant)
			local target = makeEnemy(1, 500, nearDist)
			target.debuffs.acidStacks = 2
			target.debuffs.acidDps = 10
			target.debuffs.acidTimer = 5.0
			check.equal(target.debuffs.acidStacks, 2)
			check.equal(CombatLogic.computeDebuffMask(target.debuffs), MatchTypes.DebuffFlags.ACID)

			state.enemies = { target }
			state.tiles[16] = makeTile("C1_Trooper", 1)
			state.tiles[17] = makeTile("C5_Relay", 1)
			state.tiles[18] = makeTile("C6_Coolant", 1)
			local ampStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#ampStep.shots, 3)
			check.is_true(math.abs(ampStep.shots[1].damage - (14 * 1.24)) < 1e-4)
			check.is_true(math.abs(ampStep.shots[2].damage - (8 * 1.24)) < 1e-4)
			check.is_true(math.abs(ampStep.shots[3].damage - (9 * 1.24)) < 1e-4)

			-- Acid DoT ticks in step (10 dps * 1.0s * 1.24 Acid amp = 12.4) and expires cleanly
			state.tiles[16] = nil
			state.tiles[17] = nil
			state.tiles[18] = nil
			local dotEnemy = makeEnemy(2, 500, nearDist)
			dotEnemy.debuffs.acidStacks = 2
			dotEnemy.debuffs.acidDps = 10
			dotEnemy.debuffs.acidTimer = 2.0
			state.enemies = { dotEnemy }
			local hpBefore = dotEnemy.hp
			CombatLogic.step(state, 1.0, makeConstRng(0.99))
			check.is_true(math.abs((hpBefore - dotEnemy.hp) - 12.4) < 1e-4)

			-- Expiry clears stacks, dps, and mask
			CombatLogic.step(state, 1.5, makeConstRng(0.99))
			check.equal(dotEnemy.debuffs.acidStacks, 0)
			check.equal(dotEnemy.debuffs.acidTimer, 0)
			check.equal(CombatLogic.computeDebuffMask(dotEnemy.debuffs), 0)
		end
	)

	test.case(
		"Burn ticks Elemental DoT with Crit support, spreads to nearby enemies on death, and wipes dead debuffs",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100

			local dying = makeEnemy(1, 20, 10, { killGold = 6 })
			local nearby = makeEnemy(2, 200, 12, { killGold = 6 })
			local farAway = makeEnemy(3, 200, 50, { killGold = 6 })
			state.enemies = { dying, nearby, farAway }

			-- 20 dps Burn with 50% crit chance (2.0x crit) -> 0.5s tick with crit = 20 dmg -> kills enemy 1!
			dying.debuffs.burnDps = 20
			dying.debuffs.burnTimer = 3.0
			dying.debuffs.burnCritChance = 0.5
			dying.debuffs.burnCritMult = 2.0
			check.equal(CombatLogic.computeDebuffMask(dying.debuffs), MatchTypes.DebuffFlags.BURN)

			local step = CombatLogic.step(state, 0.5, makeConstRng(0.1))
			check.equal(#step.kills, 1)
			check.equal(step.kills[1].enemyId, 1)
			check.equal(dying.hp, 0)
			check.equal(CombatLogic.computeDebuffMask(dying.debuffs), 0)

			-- Nearby enemy caught the Burn spread; far enemy did not
			check.is_true(nearby.debuffs.burnTimer > 0)
			check.is_true(nearby.debuffs.burnDps > 0)
			check.equal(CombatLogic.computeDebuffMask(nearby.debuffs), MatchTypes.DebuffFlags.BURN)
			check.equal(farAway.debuffs.burnTimer, 0)
		end
	)

	test.case(
		"Chill stacks into Freeze, deals Shatter on natural expiry, and amplifies Shatter on heavy Physical early break",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			local enemy = makeEnemy(1, 300, nearDist, { baseSpeed = 10 })
			state.enemies = { enemy }

			-- 3 C6_Coolant Frost Pocket casts apply 3 Chill stacks -> triggers Freeze!
			local coolantStack = makeTile("C6_Coolant", 3)
			for i = 1, 3 do
				coolantStack.units[i].energy = 65
			end
			state.tiles[18] = coolantStack
			local freezeStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#freezeStep.shots, 3)
			check.is_true(enemy.debuffs.freezeTimer > 0)
			check.is_true(
				bit32.band(
					CombatLogic.computeDebuffMask(enemy.debuffs),
					MatchTypes.DebuffFlags.FREEZE
				) ~= 0
			)

			-- Remove units/zones so only Freeze + Shatter behavior is isolated during expiry
			state.tiles[18] = nil
			table.clear(state.trackZones)

			-- Frozen enemy cannot move
			local distFrozen = enemy.totalDistanceTraveled
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.equal(enemy.totalDistanceTraveled, distFrozen)

			-- Natural expiry deals SHATTER_BASE_DAMAGE and drops back to baseline Chill
			local hpBeforeShatter = enemy.hp
			CombatLogic.step(state, GameConfig.FREEZE_DURATION, makeConstRng(0.99))
			check.equal(enemy.debuffs.freezeTimer, 0)
			check.is_true(
				math.abs((hpBeforeShatter - enemy.hp) - GameConfig.SHATTER_BASE_DAMAGE) < 1e-4
			)
			check.is_true(enemy.debuffs.chillTimer > 0)

			-- Re-freeze and trigger early Shatter with heavy Physical hit via structured DamageContext
			DebuffEngine.applyChill(enemy, 0.22, 3.0, GameConfig.CHILL_FREEZE_THRESHOLD)
			check.is_true(enemy.debuffs.freezeTimer > 0)
			local hpBeforeEarly = enemy.hp
			local res = makeEmptyStepResult()
			DamageResolver.applyDamage({
				state = state,
				enemy = enemy,
				rawDamage = 20,
				damageType = "Physical",
				breaksFreeze = true,
				result = res,
				rng = makeConstRng(0.99),
			})
			local expectedDrop = 20 + GameConfig.SHATTER_BASE_DAMAGE * GameConfig.EARLY_SHATTER_MULT
			check.equal(enemy.debuffs.freezeTimer, 0)
			check.is_true(math.abs((hpBeforeEarly - enemy.hp) - expectedDrop) < 1e-4)
			check.is_true(enemy.debuffs.chillTimer > 0)
			check.is_true(
				math.abs(enemy.debuffs.chillSlow - GameConfig.POST_SHATTER_CHILL_SLOW) < 1e-4
			)

			-- Early Shatter kill awards killGold exactly once (no double kill) and supports Shatter crit
			local doomed = makeEnemy(2, 50, 10, { killGold = 9 })
			state.enemies = { doomed }
			state.gold = 0
			DebuffEngine.applyChill(
				doomed,
				0.40,
				3.0,
				GameConfig.CHILL_FREEZE_THRESHOLD,
				30,
				1.0,
				2.0
			)
			local killRes = makeEmptyStepResult()
			DamageResolver.applyDamage({
				state = state,
				enemy = doomed,
				rawDamage = 10,
				damageType = "Physical",
				breaksFreeze = true,
				result = killRes,
				rng = makeConstRng(0.1),
			})
			check.equal(doomed.hp, 0)
			check.equal(#killRes.kills, 1)
			check.equal(state.gold, 9)
		end
	)

	test.case(
		"Stun and Root immobilize enemies in step, expire cleanly, and use independent Boss DR buckets",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100
			local normal = makeEnemy(1, 500, 10, { baseSpeed = 10, isBoss = false })
			local boss = makeEnemy(2, 2000, 10, { baseSpeed = 10, isBoss = true })
			state.enemies = { normal, boss }

			-- Non-boss always gets full duration
			check.is_true(math.abs(DebuffEngine.applyStun(normal, 1.0) - 1.0) < 1e-4)
			check.is_true(math.abs(DebuffEngine.applyStun(normal, 1.0) - 1.0) < 1e-4)

			-- Stun immobilizes normal enemy during duration, then expires and movement resumes
			local startDist = normal.totalDistanceTraveled
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.equal(normal.totalDistanceTraveled, startDist)
			CombatLogic.step(state, 0.6, makeConstRng(0.99))
			check.equal(normal.debuffs.stunTimer, 0)
			CombatLogic.step(state, 0.5, makeConstRng(0.99))
			check.is_true(normal.totalDistanceTraveled > startDist)

			-- Boss Stun diminishes: 1.0 -> 0.6 -> 0.3 -> 0.15
			check.is_true(math.abs(DebuffEngine.applyStun(boss, 2.0) - 2.0) < 1e-4)
			check.is_true(math.abs(DebuffEngine.applyStun(boss, 2.0) - 1.2) < 1e-4)
			check.is_true(math.abs(DebuffEngine.applyStun(boss, 2.0) - 0.6) < 1e-4)
			check.is_true(math.abs(DebuffEngine.applyStun(boss, 2.0) - 0.3) < 1e-4)

			-- Boss Root has its own independent DR bucket (starts at 1.0 despite 4 Stuns!)
			check.is_true(math.abs(DebuffEngine.applyRoot(boss, 3.0) - 3.0) < 1e-4)
			check.is_true(math.abs(DebuffEngine.applyRoot(boss, 3.0) - 1.8) < 1e-4)

			local mask = CombatLogic.computeDebuffMask(boss.debuffs)
			check.is_true(bit32.band(mask, MatchTypes.DebuffFlags.STUN) ~= 0)
			check.is_true(bit32.band(mask, MatchTypes.DebuffFlags.ROOT) ~= 0)
		end
	)
end)
