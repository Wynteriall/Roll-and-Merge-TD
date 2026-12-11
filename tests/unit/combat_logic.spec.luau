--!strict

local frktest = require("../vendor/frktest/frktest")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")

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
		debuffs = CombatLogic.createEnemyDebuffs(),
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
	test.case(
		"TrackGeometry wraps oval positions seamlessly and provides deterministic Active and Dormant 6x3 grids",
		function()
			local loopLen = TrackGeometry.getLoopLength()
			check.is_true(loopLen > 50)

			local startSample = TrackGeometry.sampleTrackPosition(0)
			local wrappedSample = TrackGeometry.sampleTrackPosition(loopLen)
			check.is_true(math.abs(startSample.x - wrappedSample.x) < 1e-4)
			check.is_true(math.abs(startSample.z - wrappedSample.z) < 1e-4)

			local active1 = TrackGeometry.getTilePosition("Active", 1)
			local dormant1 = TrackGeometry.getTilePosition("Dormant", 1)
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
			local r0 = CombatLogic.stepCombat(state, 2.0, makeConstRng(0.99))
			check.equal(state.wave, 0)
			check.equal(r0.waveStarted, nil)

			local r1 = CombatLogic.stepCombat(state, 1.0, makeConstRng(0.99))
			check.equal(state.wave, 1)
			check.equal(r1.waveStarted, 1)
			check.equal(r1.waveGoldAwarded, GameConfig.getWaveSpawnGold(1))
			check.equal(#state.enemies, 1)
			check.equal(state.enemies[1].maxShield, 0)

			-- Test Wave 3 shielded enemy cadence (every 3rd spawn)
			local w3 = MatchLogic.createInitialState()
			w3.wave = 2
			w3.nextWaveCountdown = 0.5
			CombatLogic.stepCombat(w3, 0.5, makeConstRng(0.99)) -- spawns #1
			for _ = 1, 9 do
				CombatLogic.stepCombat(w3, 0.5, makeConstRng(0.99))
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
			CombatLogic.stepCombat(w5, 0.5, makeConstRng(0.99))
			for _ = 1, 9 do
				CombatLogic.stepCombat(w5, 0.5, makeConstRng(0.99))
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

			local step = CombatLogic.stepCombat(state, 0.1, makeConstRng(0.99))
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

			state.enemies = {
				makeEnemy(1, 5000, nearDist + 5, { isBoss = false }),
				makeEnemy(2, 3000, nearDist, { isBoss = true }),
			}
			local tile = makeTile("C2_Marksman", 1)
			state.tiles[18] = tile

			-- Shot 1: targets Boss (id=2), deals 28 * 1.35 = 37.8, applies Wounded stack 1 (4s)
			local s1 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.equal(s1.shots[1].enemyId, 2)
			check.is_true(math.abs(s1.shots[1].damage - (28 * 1.35)) < 1e-4)
			check.equal(state.enemies[2].debuffs.woundedStacks, 1)
			check.equal(
				CombatLogic.computeDebuffMask(state.enemies[2].debuffs),
				MatchTypes.DebuffFlags.WOUNDED
			)

			-- Shots 2 & 3 build Wounded to 3 stacks
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.is_true(math.abs(s2.shots[1].damage - (28 * 1.15 * 1.35)) < 1e-4)
			check.equal(state.enemies[2].debuffs.woundedStacks, 2)

			tile.units[1].attackCooldown = 0
			CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.equal(state.enemies[2].debuffs.woundedStacks, 3)

			-- Shot 4: Heavy Burst (1.9x) with 3 Wounded stacks (+45% Phys) and Boss mult (1.35x) + 8s Wounded
			tile.units[1].attackCooldown = 0
			local s4 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			local expectedBurst = 28 * 1.9 * 1.45 * 1.35
			check.is_true(math.abs(s4.shots[1].damage - expectedBurst) < 1e-4)
			check.is_true(
				math.abs(state.enemies[2].debuffs.woundedTimer - GameConfig.WOUNDED_BURST_DURATION)
					< 1e-4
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
		local step = CombatLogic.stepCombat(state, 0.05, makeSeqRng({ 0.99, 0.10 }))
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
			state.enemies = {
				makeEnemy(1, 500, nearDist),
				makeEnemy(2, 500, nearDist + 3),
			}
			local tile = makeTile("C4_Scatter", 1)
			state.tiles[18] = tile

			-- Basic splash hits both enemies for 16 each
			local s1 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.equal(s1.shots[1].shape, "Splash")
			check.is_false(s1.shots[1].isSkill)
			check.is_true(math.abs(state.enemies[1].hp - 484) < 1e-4)
			check.is_true(math.abs(state.enemies[2].hp - 484) < 1e-4)
			check.equal(tile.units[1].energy, 15)

			-- Cast Breach Salvo (2.2x = 35.2 each)
			tile.units[1].energy = 65
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.is_true(s2.shots[1].isSkill)
			check.equal(s2.shots[1].radius, GameConfig.BREACH_SALVO_RADIUS)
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
				math.abs(CombatLogic.getTileAttackSpeedMultiplier(state, 15) - 1.36) < 1e-4
			)
			check.is_true(
				math.abs(CombatLogic.getTileAttackSpeedMultiplier(state, 14) - 1.0) < 1e-4
			)
			check.is_true(math.abs(CombatLogic.getTileAttackSpeedMultiplier(state, 1) - 1.0) < 1e-4)

			-- Test EMP 2x shield damage + leftover spill: 1 Relay unit deals 8 EMP -> 16 shield dmg.
			-- Against 10 shield: breaks 10 shield (using 5 base dmg), spills 3 base dmg to HP (100 -> 97).
			state.tiles[1] = nil
			state.tiles[14] = makeTile("C5_Relay", 1)
			state.tiles[15] = nil
			MatchLogic.markAurasDirty(state)
			state.enemies = { makeEnemy(1, 100, nearDist, { shield = 10 }) }
			CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.equal(state.enemies[1].shield, 0)
			check.is_true(math.abs(state.enemies[1].hp - 97) < 1e-4)

			-- Tempo Overclock applies +35% AS surge for 4s to adjacent tiles (not self) + 1.6x EMP AoE
			local singleRelay = state.tiles[14]
			check.is_true(singleRelay ~= nil)
			if singleRelay ~= nil then
				singleRelay.units[1].energy = 70
				singleRelay.units[1].attackCooldown = 0
			end
			local sSkill = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.is_true(sSkill.shots[1].isSkill)
			check.is_true(state.tileSurges[15] ~= nil)
			check.equal(state.tileSurges[14], nil)
			-- Adjacent tile 15 now has 1 Relay (+12%) + Surge (+35%) = +47%
			check.is_true(
				math.abs(CombatLogic.getTileAttackSpeedMultiplier(state, 15) - 1.47) < 1e-4
			)

			-- Verify MAX_ATTACK_SPEED_BONUS clamp (1.5 -> max 2.5x)
			state.tileSurges[15] = { remaining = 4.0, attackSpeedBonus = 5.0 }
			check.is_true(
				math.abs(CombatLogic.getTileAttackSpeedMultiplier(state, 15) - 2.5) < 1e-4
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

			state.enemies = { makeEnemy(1, 500, nearDist, { baseSpeed = 10 }) }
			local tile = makeTile("C6_Coolant", 1)
			state.tiles[18] = tile

			-- Basic hit with crit (0.01 < 0.08): 9 * 1.5 = 13.5 Elemental damage + 22% Chill
			local s1 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.01))
			check.is_true(s1.shots[1].isCrit)
			check.is_true(math.abs(s1.shots[1].damage - 13.5) < 1e-4)
			check.is_true(
				math.abs(state.enemies[1].debuffs.chillSlow - GameConfig.COOLANT_CHILL_SLOW) < 1e-4
			)

			-- Next tick moves at 78% speed (10 * 0.78 * 0.5 = 3.9)
			local distBefore = state.enemies[1].totalDistanceTraveled
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
			check.is_true(
				math.abs((state.enemies[1].totalDistanceTraveled - distBefore) - 3.9) < 1e-4
			)

			-- Cast Frost Pocket: spawns TrackZoneState and applies 40% Chill
			tile.units[1].energy = 65
			tile.units[1].attackCooldown = 0
			local s2 = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.is_true(s2.shots[1].isSkill)
			check.equal(#state.trackZones, 1)
			check.equal(state.trackZones[1].kind, "FrostPocket")
			check.is_true(
				math.abs(state.enemies[1].debuffs.chillSlow - GameConfig.FROST_POCKET_SLOW) < 1e-4
			)

			-- Moves at 60% speed inside Frost Pocket (10 * 0.60 * 0.5 = 3.0)
			local distFrost = state.enemies[1].totalDistanceTraveled
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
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
			local step1 = CombatLogic.stepCombat(state, 4.0, makeConstRng(0.99))
			check.is_false(step1.lostNow)
			check.equal(state.status, "Active")
			check.is_true(math.abs(state.overflowCountdown - 6.0) < 1e-4)

			-- Drop below MOB_CAP -> resets countdown to 0
			table.remove(state.enemies)
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
			check.equal(state.overflowCountdown, 0)
			check.equal(state.status, "Active")

			-- Push back to MOB_CAP and let full 10s elapse -> Lost
			table.insert(state.enemies, makeEnemy(999, 100, 1, { baseSpeed = 10 }))
			local stepHalf = CombatLogic.stepCombat(state, 5.0, makeConstRng(0.99))
			check.is_false(stepHalf.lostNow)
			check.is_true(math.abs(state.overflowCountdown - 5.0) < 1e-4)

			local stepLose = CombatLogic.stepCombat(state, 5.0, makeConstRng(0.99))
			check.is_true(stepLose.lostNow)
			check.equal(state.status, "Lost")
			check.equal(state.overflowCountdown, 0)

			-- Subsequent ticks are halted
			local distBefore = state.enemies[1].totalDistanceTraveled
			local postLoss = CombatLogic.stepCombat(state, 5.0, makeConstRng(0.99))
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
			local result: MatchTypes.CombatStepResult = {
				shots = {},
				kills = {},
				goldProcs = {},
				waveStarted = nil,
				waveGoldAwarded = 0,
				miniBossBonusDice = 0,
				wonNow = false,
				lostNow = false,
			}

			local enemy = makeEnemy(1, 50, 10, { shield = 40, specialization = "Shielded" })
			state.enemies = { enemy }

			-- Physical hits Shield at 1x (40 -> 30)
			CombatLogic.applyTypedDamage(
				state,
				enemy,
				10,
				"Physical",
				nil,
				result,
				makeConstRng(0.99)
			)
			check.is_true(math.abs(enemy.shield - 30) < 1e-4)
			check.equal(enemy.hp, 50)

			-- Elemental hits Shield at 1x (30 -> 20)
			CombatLogic.applyTypedDamage(
				state,
				enemy,
				10,
				"Elemental",
				nil,
				result,
				makeConstRng(0.99)
			)
			check.is_true(math.abs(enemy.shield - 20) < 1e-4)
			check.equal(enemy.hp, 50)

			-- EMP deals 2x to Shield (10 base -> 20 shield dmg -> breaks Shield cleanly to 0, 0 spill)
			CombatLogic.applyTypedDamage(state, enemy, 10, "EMP", nil, result, makeConstRng(0.99))
			check.equal(enemy.shield, 0)
			check.equal(enemy.hp, 50)

			-- Overkill clamps HP and Shield strictly to >= 0
			CombatLogic.applyTypedDamage(
				state,
				enemy,
				999,
				"Physical",
				nil,
				result,
				makeConstRng(0.99)
			)
			check.equal(enemy.shield, 0)
			check.equal(enemy.hp, 0)
			check.equal(#result.kills, 1)
		end
	)

	test.case(
		"Acid amplifies Physical/EMP/Elemental damage, ticks Elemental DoT, and expires cleanly",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100
			local enemy = makeEnemy(1, 500, 10)
			state.enemies = { enemy }

			CombatLogic.applyAcid(enemy, 2.0, 10, 2)
			check.equal(enemy.debuffs.acidStacks, 2)
			check.equal(CombatLogic.computeDebuffMask(enemy.debuffs), MatchTypes.DebuffFlags.ACID)

			-- 2 Acid stacks = +24% all damage across Physical, EMP, and Elemental
			local result: MatchTypes.CombatStepResult = {
				shots = {},
				kills = {},
				goldProcs = {},
				waveStarted = nil,
				waveGoldAwarded = 0,
				miniBossBonusDice = 0,
				wonNow = false,
				lostNow = false,
			}
			local physDmg = CombatLogic.applyTypedDamage(
				state,
				enemy,
				10,
				"Physical",
				nil,
				result,
				makeConstRng(0.99)
			)
			local empDmg = CombatLogic.applyTypedDamage(
				state,
				enemy,
				10,
				"EMP",
				nil,
				result,
				makeConstRng(0.99)
			)
			local elemDmg = CombatLogic.applyTypedDamage(
				state,
				enemy,
				10,
				"Elemental",
				nil,
				result,
				makeConstRng(0.99)
			)
			check.is_true(math.abs(physDmg - 12.4) < 1e-4)
			check.is_true(math.abs(empDmg - 12.4) < 1e-4)
			check.is_true(math.abs(elemDmg - 12.4) < 1e-4)

			-- Acid DoT ticks in stepCombat (10 dps * 1.0s * 1.24 Acid amp = 12.4)
			local hpBefore = enemy.hp
			CombatLogic.stepCombat(state, 1.0, makeConstRng(0.99))
			check.is_true(math.abs((hpBefore - enemy.hp) - 12.4) < 1e-4)

			-- Expiry clears stacks, dps, and mask
			CombatLogic.stepCombat(state, 1.5, makeConstRng(0.99))
			check.equal(enemy.debuffs.acidStacks, 0)
			check.equal(enemy.debuffs.acidTimer, 0)
			check.equal(CombatLogic.computeDebuffMask(enemy.debuffs), 0)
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
			CombatLogic.applyBurn(dying, 20, 3.0, 0.5, 2.0)
			check.equal(CombatLogic.computeDebuffMask(dying.debuffs), MatchTypes.DebuffFlags.BURN)

			local step = CombatLogic.stepCombat(state, 0.5, makeConstRng(0.1))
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
			local enemy = makeEnemy(1, 300, 10, { baseSpeed = 10 })
			state.enemies = { enemy }

			-- 3 Chill applications trigger Freeze
			check.is_false(CombatLogic.applyChill(enemy, 0.22, 3.0, 1))
			check.is_false(CombatLogic.applyChill(enemy, 0.22, 3.0, 1))
			check.is_true(CombatLogic.applyChill(enemy, 0.22, 3.0, 1))
			check.is_true(enemy.debuffs.freezeTimer > 0)
			check.is_true(
				bit32.band(
					CombatLogic.computeDebuffMask(enemy.debuffs),
					MatchTypes.DebuffFlags.FREEZE
				) ~= 0
			)

			-- Frozen enemy cannot move
			local distFrozen = enemy.totalDistanceTraveled
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
			check.equal(enemy.totalDistanceTraveled, distFrozen)

			-- Natural expiry deals SHATTER_BASE_DAMAGE and drops back to baseline Chill
			local hpBeforeShatter = enemy.hp
			CombatLogic.stepCombat(state, GameConfig.FREEZE_DURATION, makeConstRng(0.99))
			check.equal(enemy.debuffs.freezeTimer, 0)
			check.is_true(
				math.abs((hpBeforeShatter - enemy.hp) - GameConfig.SHATTER_BASE_DAMAGE) < 1e-4
			)
			check.is_true(enemy.debuffs.chillTimer > 0)

			-- Re-freeze and trigger early Shatter with heavy Physical hit (1.5x Shatter + drop to Chill)
			CombatLogic.applyChill(enemy, 0.22, 3.0, GameConfig.CHILL_FREEZE_THRESHOLD)
			check.is_true(enemy.debuffs.freezeTimer > 0)
			local hpBeforeEarly = enemy.hp
			local res: MatchTypes.CombatStepResult = {
				shots = {},
				kills = {},
				goldProcs = {},
				waveStarted = nil,
				waveGoldAwarded = 0,
				miniBossBonusDice = 0,
				wonNow = false,
				lostNow = false,
			}
			CombatLogic.applyTypedDamage(
				state,
				enemy,
				20,
				"Physical",
				{ breaksFreeze = true },
				res,
				makeConstRng(0.99)
			)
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
			CombatLogic.applyChill(
				doomed,
				0.40,
				3.0,
				GameConfig.CHILL_FREEZE_THRESHOLD,
				30,
				1.0,
				2.0
			)
			local killRes: MatchTypes.CombatStepResult = {
				shots = {},
				kills = {},
				goldProcs = {},
				waveStarted = nil,
				waveGoldAwarded = 0,
				miniBossBonusDice = 0,
				wonNow = false,
				lostNow = false,
			}
			CombatLogic.applyTypedDamage(
				state,
				doomed,
				10,
				"Physical",
				{ breaksFreeze = true },
				killRes,
				makeConstRng(0.1)
			)
			check.equal(doomed.hp, 0)
			check.equal(#killRes.kills, 1)
			check.equal(state.gold, 9)
		end
	)

	test.case(
		"Stun and Root immobilize enemies in stepCombat, expire cleanly, and use independent Boss DR buckets",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 2
			state.nextWaveCountdown = 100
			local normal = makeEnemy(1, 500, 10, { baseSpeed = 10, isBoss = false })
			local boss = makeEnemy(2, 2000, 10, { baseSpeed = 10, isBoss = true })
			state.enemies = { normal, boss }

			-- Non-boss always gets full duration
			check.is_true(math.abs(CombatLogic.applyStun(normal, 1.0) - 1.0) < 1e-4)
			check.is_true(math.abs(CombatLogic.applyStun(normal, 1.0) - 1.0) < 1e-4)

			-- Stun immobilizes normal enemy during duration, then expires and movement resumes
			local startDist = normal.totalDistanceTraveled
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
			check.equal(normal.totalDistanceTraveled, startDist)
			CombatLogic.stepCombat(state, 0.6, makeConstRng(0.99))
			check.equal(normal.debuffs.stunTimer, 0)
			CombatLogic.stepCombat(state, 0.5, makeConstRng(0.99))
			check.is_true(normal.totalDistanceTraveled > startDist)

			-- Boss Stun diminishes: 1.0 -> 0.6 -> 0.3 -> 0.15
			check.is_true(math.abs(CombatLogic.applyStun(boss, 2.0) - 2.0) < 1e-4)
			check.is_true(math.abs(CombatLogic.applyStun(boss, 2.0) - 1.2) < 1e-4)
			check.is_true(math.abs(CombatLogic.applyStun(boss, 2.0) - 0.6) < 1e-4)
			check.is_true(math.abs(CombatLogic.applyStun(boss, 2.0) - 0.3) < 1e-4)

			-- Boss Root has its own independent DR bucket (starts at 1.0 despite 4 Stuns!)
			check.is_true(math.abs(CombatLogic.applyRoot(boss, 3.0) - 3.0) < 1e-4)
			check.is_true(math.abs(CombatLogic.applyRoot(boss, 3.0) - 1.8) < 1e-4)

			local mask = CombatLogic.computeDebuffMask(boss.debuffs)
			check.is_true(bit32.band(mask, MatchTypes.DebuffFlags.STUN) ~= 0)
			check.is_true(bit32.band(mask, MatchTypes.DebuffFlags.ROOT) ~= 0)
		end
	)
end)
