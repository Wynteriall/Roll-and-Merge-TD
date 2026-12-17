--!strict

local frktest = require("../vendor/frktest/frktest")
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

local function makeTile(unitId: UnitId, count: number, level: number?): MatchTypes.TileState
	local units: { MatchTypes.UnitInstanceState } = {}
	for _ = 1, count do
		table.insert(units, MatchLogic.createUnitInstance(level))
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
		isElite: boolean?,
	}?
): EnemyState
	local shield = if opts ~= nil and opts.shield ~= nil then opts.shield else 0
	local baseSpeed = if opts ~= nil and opts.baseSpeed ~= nil then opts.baseSpeed else 0
	local killGold = if opts ~= nil and opts.killGold ~= nil then opts.killGold else 5
	local isBoss = if opts ~= nil and opts.isBoss ~= nil then opts.isBoss else false
	local isElite = if opts ~= nil and opts.isElite ~= nil then opts.isElite else false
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
		isElite = isElite,
		specialization = if shield > 0 then "Shielded" else "Basic",
		debuffs = DebuffRules.createEnemyDebuffs(),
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

test.suite("LaunchDefenders", function()
	test.case(
		"R1_Gunner ramps Spool-Up Attack Speed, decays after idle grace, ignites Lv6 Hot Barrels, and pierces Line at Lv12",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)
			state.enemies = {
				makeEnemy(1, 5000, nearDist + 0.5),
				makeEnemy(2, 5000, nearDist),
			}

			local gunnerTile = makeTile("R1_Gunner", 1, 12)
			state.tiles[15] = gunnerTile

			-- Lv1..5 spool ramp up to max 5 stacks (+50% AS) and Silence immunity
			check.is_false(DebuffEngine.applyTileSilence(state, 15, 5.0))
			for _ = 1, 5 do
				gunnerTile.units[1].attackCooldown = 0
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
			end
			check.equal(gunnerTile.units[1].spoolStacks, 5)
			local _, erBonus =
				UnitBehaviorRegistry.getInstanceModifiers("R1_Gunner", gunnerTile.units[1])
			check.equal(erBonus, 0)
			local asBonus =
				UnitBehaviorRegistry.getInstanceModifiers("R1_Gunner", gunnerTile.units[1])
			check.is_true(math.abs(asBonus - 0.50) < 1e-4)

			-- At max spool Lv12: Line shape pierces enemy 1 + enemy 2 behind it and adds +12 Hot Barrels
			gunnerTile.units[1].attackCooldown = 0
			local maxStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#maxStep.shots, 2)
			check.equal(maxStep.shots[1].shape, "Line")
			check.equal(maxStep.shots[1].damage, GameConfig.getUnitDef("R1_Gunner").damage + 12)

			-- Remove enemies so Gunner idles: holds stacks during 2.5s grace window, then decays
			state.enemies = {}
			CombatLogic.step(state, 2.0, makeConstRng(0.99))
			check.equal(gunnerTile.units[1].spoolStacks, 5)
			CombatLogic.step(state, 2.0, makeConstRng(0.99))
			check.is_true((gunnerTile.units[1].spoolStacks or 0) < 5)
		end
	)

	test.case(
		"R2_Viper applies Acid (+overall damage & Crit-able DoT), Lv6 Caustic Burst splash, and Lv12 debuff-scaled Venom Spike",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			-- Boss + nearby add within 5 studs
			local boss = makeEnemy(1, 5000, nearDist, { isBoss = true })
			local add = makeEnemy(2, 1000, nearDist + 2.0)
			state.enemies = { boss, add }

			local viper = makeTile("R2_Viper", 1, 12)
			state.tiles[15] = viper

			-- Fire 3 shots to reach 3 Acid stacks -> triggers Lv6 Caustic Burst Acid splash onto add
			for _ = 1, 3 do
				viper.units[1].attackCooldown = 0
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
			end
			check.equal(boss.debuffs.acidStacks, GameConfig.ACID_MAX_STACKS)
			check.is_true(add.debuffs.acidStacks >= 1)
			check.equal(add.hp, 1000)

			-- Apply 2 extra debuffs (Wounded + Burn) before 4th shot -> Lv12 Venom Spike scales with 3 distinct debuffs!
			DebuffEngine.applyWounded(boss, 5.0, 1)
			DebuffEngine.applyBurn(boss, 5.0, 5.0)
			viper.units[1].attackCooldown = 0
			local fourthStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local spikeShot = fourthStep.shots[1]
			check.equal(spikeShot.enemyId, boss.id)
			-- Base 18 * (1 + 3*0.25 VenomSpike) * (1 + 3*0.12 Acid) = 18 * 1.75 * 1.36 = 42.84
			check.is_true(spikeShot.damage > 42)
		end
	)

	test.case(
		"R3_Fixer Contract Payout pays Dice on kill and per 25% Boss HP lost without retroactive payouts, with Lv6 amp and Lv12 double Dice + Energy",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			state.dice = 0
			local nearDist = findNearestTrackDistance(15)

			-- Boss already damaged to 70% HP (only 0.50 and 0.25 thresholds remain)
			local boss = makeEnemy(1, 1000, nearDist, { isBoss = true })
			boss.hp = 700
			state.enemies = { boss }

			local fixer = makeTile("R3_Fixer", 1, 12)
			fixer.units[1].energy = 75
			state.tiles[15] = fixer

			local castStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(castStep.shots[1].isSkill)
			check.is_true(boss.debuffs.contractTimer > 0)
			-- Marking at 70% must NOT retroactively pay the passed 75% threshold
			check.equal(state.dice, 0)
			check.is_true(math.abs(boss.debuffs.contractNextHpThreshold - 0.50) < 1e-4)

			-- Drop Boss to 45% HP (crosses 50% threshold -> Lv12 pays 6 Dice + refunds 20 Energy)
			fixer.units[1].attackCooldown = 99
			boss.hp = 460
			-- Direct hit via Trooper on tile 14 also benefits from Lv6 +15% Contract Mark damage amp
			local trooper = makeTile("C1_Trooper", 1, 1)
			state.tiles[14] = trooper
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			-- Base Trooper 14 * 1.15 (Contract Lv6 amp) = 16.1 -> boss.hp drops from 460 to 443.9 (<= 500!)
			check.is_true(math.abs(boss.hp - 443.9) < 1e-3)
			check.equal(state.dice, 6)
			check.is_true(fixer.units[1].energy >= 20 and fixer.units[1].energy < 21)

			-- Normal enemy killed while marked at Lv1 pays base 3 Dice; Lv12 excludes plain Shielded mobs but doubles Elites
			local function measureMarkedKillDice(
				level: number,
				shield: number,
				isElite: boolean
			): number
				local s = MatchLogic.createInitialState()
				s.wave = 5
				s.nextWaveCountdown = 100
				s.dice = 0
				s.enemies = { makeEnemy(1, 10, nearDist, { shield = shield, isElite = isElite }) }
				local f = makeTile("R3_Fixer", 1, level)
				f.units[1].energy = 75
				s.tiles[15] = f
				CombatLogic.step(s, 0.05, makeConstRng(0.99))
				return s.dice
			end
			check.equal(measureMarkedKillDice(1, 0, false), 3)
			check.equal(measureMarkedKillDice(12, 5, false), 3)
			check.equal(measureMarkedKillDice(12, 0, true), 6)
		end
	)

	test.case(
		"R4_Capacitor radiates ER aura (Adjacent->InRange), casts Surge Transfer skipping batteries, and buffs Lv12 next Tech Skill",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(1)
			state.enemies = { makeEnemy(1, 5000, nearDist) }

			-- Tile 1 (col 1, row 1): Lv12 Capacitor
			-- Tile 2 (col 2, row 1): another R4_Capacitor (MUST be skipped by Surge Transfer)
			-- Tile 4 (col 4, row 1, dist 13.5 <= 21 InRange): C1_Trooper (receives ER + Energy + nextSkillDamageBonus)
			-- Tile 17 (col 5, row 3, dist 20.12 <= 21 InRange): C1_Trooper (edge of 21-stud InRange)
			-- Tile 18 (col 6, row 3, dist 24.23 > 21): C4_Scatter (outside InRange)
			local cap1 = makeTile("R4_Capacitor", 1, 12)
			cap1.units[1].energy = 75
			state.tiles[1] = cap1
			local cap2 = makeTile("R4_Capacitor", 1, 1)
			cap2.units[1].attackCooldown = 999
			state.tiles[2] = cap2
			local trooper = makeTile("C1_Trooper", 1, 1)
			trooper.units[1].energy = 40
			trooper.units[1].attackCooldown = 999
			state.tiles[4] = trooper
			local edgeTrooper = makeTile("C1_Trooper", 1, 1)
			edgeTrooper.units[1].attackCooldown = 999
			state.tiles[17] = edgeTrooper
			local scatter = makeTile("C4_Scatter", 1, 1)
			scatter.units[1].attackCooldown = 999
			state.tiles[18] = scatter
			MatchLogic.markAurasDirty(state)

			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 4).energyRechargeMultiplier - 1.18) < 1e-4
			)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 17).energyRechargeMultiplier - 1.18) < 1e-4
			)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 18).energyRechargeMultiplier - 1.0) < 1e-4
			)

			-- Pre-existing 2.0s AS surge on tile 4 must NOT be extended to 6.0s by Lv12 Surge Transfer
			state.tileSurges[4] = {
				remaining = 2.0,
				attackSpeedBonus = 0.25,
			}

			local capStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(capStep.shots[1].isSkill)
			check.equal(capStep.shots[1].damage, 0)
			check.equal(state.enemies[1].hp, 5000)

			-- Trooper + edgeTrooper received +22 Energy (capped at 60) while sibling Capacitor stayed below 1
			check.equal(trooper.units[1].energy, 60)
			check.equal(edgeTrooper.units[1].energy, 22)
			check.is_true(cap2.units[1].energy < 1)
			check.equal(scatter.units[1].energy, 0)
			check.is_true(state.tileSurges[4].remaining <= 2.0)
			check.is_true((state.tileSurges[4].nextSkillDamageRemaining or 0) >= 5.9)

			-- Trooper's next Overdrive Burst consumes +25% Tech Skill Damage bonus
			cap1.units[1].attackCooldown = 999
			trooper.units[1].attackCooldown = 0
			local skillStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(skillStep.shots[1].isSkill)
			-- 14 * 1.15 (Overdrive) * 1.25 (Lv12 Surge Transfer) = 20.125 per round
			check.is_true(math.abs(skillStep.shots[1].damage - 20.125) < 1e-3)
			check.equal(state.tileSurges[4].nextSkillDamageBonus, nil)
			check.equal(state.tileSurges[4].nextSkillDamageRemaining, nil)
		end
	)

	test.case(
		"R5_DroneOp scales MultiTarget (2->3) and Crit Chance aura (Adjacent->Radius2) and Overdrive Volley",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)
			state.enemies = {
				makeEnemy(1, 1000, nearDist + 3),
				makeEnemy(2, 1000, nearDist + 2),
				makeEnemy(3, 1000, nearDist + 1),
				makeEnemy(4, 1000, nearDist),
			}

			-- Lv1 DroneOp hits 2 targets; Lv6 hits 3 targets & buffs tile 13 (2 cols away) with +10% Crit Chance
			local drone1 = makeTile("R5_DroneOp", 1, 1)
			state.tiles[15] = drone1
			state.tiles[13] = makeTile("C1_Trooper", 1, 1)
			MatchLogic.markAurasDirty(state)
			check.equal(CombatLogic.getTileStats(state, 13).critChanceBonus, 0)

			local stepLv1 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local droneHitsLv1 = 0
			for _, s in ipairs(stepLv1.shots) do
				if s.tileIndex == 15 then
					droneHitsLv1 += 1
				end
			end
			check.equal(droneHitsLv1, 2)

			-- Upgrade to Lv6 -> Radius2 aura reaches tile 13, and basic hits 3 targets
			drone1.units[1].level = 6
			drone1.units[1].attackCooldown = 0
			MatchLogic.markAurasDirty(state)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 13).critChanceBonus - 0.10) < 1e-4
			)
			local stepLv6 = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local droneHitsLv6 = 0
			for _, s in ipairs(stepLv6.shots) do
				if s.tileIndex == 15 then
					droneHitsLv6 += 1
				end
			end
			check.equal(droneHitsLv6, 3)

			-- Overdrive Volley fires 4 beams across 4 targets; on lone Boss repeats scale down
			drone1.units[1].energy = 70
			drone1.units[1].attackCooldown = 0
			local volleyStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local skillShots = 0
			for _, s in ipairs(volleyStep.shots) do
				if s.tileIndex == 15 and s.isSkill then
					skillShots += 1
				end
			end
			check.equal(skillShots, 4)

			state.enemies = { makeEnemy(10, 5000, nearDist, { isBoss = true }) }
			drone1.units[1].energy = 70
			drone1.units[1].attackCooldown = 0
			local soloStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			-- 1 full beam (19*1.45=27.55) + 3 repeat beams (19*1.45*0.45=12.3975) = 64.74 total
			local soloTotal = 0
			for _, s in ipairs(soloStep.shots) do
				if s.tileIndex == 15 and s.isSkill then
					soloTotal += s.damage
				end
			end
			check.is_true(soloTotal < 19 * 1.45 * 4)
		end
	)

	test.case(
		"R6_Arc chains Shock Stuns (4->6 targets at Lv6) and Lv12 arcs passive Stun to 2nd enemy",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)
			state.enemies = {}
			for i = 1, 6 do
				table.insert(state.enemies, makeEnemy(i, 1000, nearDist + (6 - i) * 1.5))
			end

			local arc = makeTile("R6_Arc", 1, 12)
			state.tiles[15] = arc

			-- RNG: 3 crit misses (0.99), then 0.10 triggers Static Jolt -> stuns target 1 & Lv12 target 2
			CombatLogic.step(state, 0.05, makeSeqRng({ 0.99, 0.99, 0.99, 0.10 }))
			check.is_true(state.enemies[1].debuffs.stunTimer > 0)
			check.is_true(state.enemies[2].debuffs.stunTimer > 0)
			check.equal(state.enemies[3].debuffs.stunTimer, 0)

			-- Lv6 Arc Surge chains Stun across all 6 enemies
			arc.units[1].energy = 70
			arc.units[1].attackCooldown = 0
			local surgeStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#surgeStep.shots, 6)
			for i = 1, 6 do
				check.is_true(state.enemies[i].debuffs.stunTimer > 0)
			end
		end
	)

	test.case(
		"E1_Siege pierces Line Wounded, breaks Freeze early on Shatter Salvo, and lifts Lv12 Wounded cap to 5",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			-- Tile 6 (11.25, 6.5): CoopSplitLane outer straight boss at d=78.208 (dist 27.53 <= 28) and farEnemy at d=79.708 (proj 28.77 > 28, perp 0.84)
			local boss = makeEnemy(1, 5000, 78.208, { isBoss = true })
			local farEnemy = makeEnemy(2, 5000, 79.708)
			state.enemies = { boss, farEnemy }

			-- Lv1 Siege hits boss (proj 27.92) and stops before farEnemy (proj 29.52 > 28)
			local siege = makeTile("E1_Siege", 1, 1)
			state.tiles[6] = siege
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.debuffs.woundedStacks, 2)
			check.equal(farEnemy.debuffs.woundedStacks, 0)

			-- Lv12 Siege pierces through farEnemy and stacks Wounded up to 5
			siege.units[1].level = 12
			siege.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.debuffs.woundedStacks, 4)
			check.equal(farEnemy.debuffs.woundedStacks, 2)

			-- Shatter Salvo breaks Freeze early (-> drops back to baseline Chill) and hits 5 Wounded stacks
			DebuffEngine.applyFreeze(boss, 1.6, 50)
			siege.units[1].energy = 70
			siege.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.debuffs.freezeTimer, 0)
			check.is_true(boss.debuffs.chillTimer > 0)
			check.equal(boss.debuffs.woundedStacks, 5)

			-- Lv12 E1_Siege lifts target Wounded cap to 5 for teammates like C2_Marksman
			local nearDist = findNearestTrackDistance(15)
			local sharedBoss = makeEnemy(1, 5000, nearDist, { isBoss = true })
			local soloBoss = makeEnemy(2, 5000, nearDist, { isBoss = true })

			local capState = MatchLogic.createInitialState()
			capState.wave = 5
			capState.nextWaveCountdown = 100
			capState.enemies = { sharedBoss }
			local siege12 = makeTile("E1_Siege", 1, 12)
			capState.tiles[14] = siege12
			CombatLogic.step(capState, 0.05, makeConstRng(0.99))
			check.equal(sharedBoss.debuffs.woundedStacks, 2)

			siege12.units[1].attackCooldown = 999
			local marksman = makeTile("C2_Marksman", 1, 1)
			capState.tiles[15] = marksman
			for _ = 1, 3 do
				marksman.units[1].attackCooldown = 0
				CombatLogic.step(capState, 0.05, makeConstRng(0.99))
			end
			check.equal(sharedBoss.debuffs.woundedStacks, 5)

			local soloState = MatchLogic.createInitialState()
			soloState.wave = 5
			soloState.nextWaveCountdown = 100
			soloState.enemies = { soloBoss }
			local soloMarksman = makeTile("C2_Marksman", 1, 1)
			soloState.tiles[15] = soloMarksman
			for _ = 1, 5 do
				soloMarksman.units[1].attackCooldown = 0
				CombatLogic.step(soloState, 0.05, makeConstRng(0.99))
			end
			check.equal(soloBoss.debuffs.woundedStacks, 3)
		end
	)

	test.case(
		"E2_Deadeye provides +CritDmg aura, executes <40% HP, guarantees Lv6 3rd-shot Crit (early Shatter), and resets cooldown on Lv12 Boss kill",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local deadeye = makeTile("E2_Deadeye", 1, 6)
			state.tiles[15] = deadeye
			state.tiles[13] = makeTile("C1_Trooper", 1, 1)
			MatchLogic.markAurasDirty(state)
			check.is_true(
				math.abs(CombatLogic.getTileStats(state, 13).critDamageBonus - 0.25) < 1e-4
			)

			local boss = makeEnemy(1, 5000, nearDist, { isBoss = true })
			DebuffEngine.applyWounded(boss, 10.0, 1)
			state.enemies = { boss }

			-- Shots 1 & 2 (no RNG crit because rng=0.99), then Shot 3 guarantees Crit & breaks Freeze early
			deadeye.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			deadeye.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))

			DebuffEngine.applyFreeze(boss, 1.6, 40)
			deadeye.units[1].attackCooldown = 0
			local thirdStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(thirdStep.shots[1].isCrit)
			check.equal(boss.debuffs.freezeTimer, 0)
			check.is_true(boss.debuffs.chillTimer > 0)

			-- Lv12 Boss kill resets attackCooldown to 0 and grants +40% AS surge
			deadeye.units[1].level = 12
			boss.hp = 50
			deadeye.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(deadeye.units[1].attackCooldown, 0)
			check.is_true((deadeye.units[1].selfAsBoost or 0) > 0)
		end
	)

	test.case(
		"E3_StimTech radiates Attack/Lv6 Range aura, purges active Disruptor Silence on Combat Stim, and grants Lv12 Silence shield",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)
			state.enemies = { makeEnemy(1, 5000, nearDist) }

			local stim = makeTile("E3_StimTech", 1, 12)
			stim.units[1].energy = 75
			state.tiles[15] = stim
			local trooper = makeTile("C1_Trooper", 1, 1)
			trooper.units[1].attackCooldown = 999
			state.tiles[13] = trooper -- 2 cols away -> covered by InRange at Lv6+
			MatchLogic.markAurasDirty(state)

			local stats13 = CombatLogic.getTileStats(state, 13)
			check.is_true(math.abs(stats13.attackBonus - 0.16) < 1e-4)
			check.is_true(math.abs(stats13.rangeBonus - 3.5) < 1e-4)

			-- Silence tile 13, then let E3_StimTech cast Combat Stim -> purges silence & shields tile 13
			check.is_true(DebuffEngine.applyTileSilence(state, 13, 5.0))
			check.is_true(CombatLogic.getTileStats(state, 13).isSilenced)

			local stimStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(stimStep.shots[1].isSkill)
			check.equal(stimStep.shots[1].damage, 0)
			check.equal(state.enemies[1].hp, 5000)
			check.is_false(CombatLogic.getTileStats(state, 13).isSilenced)
			check.is_true(CombatLogic.getTileStats(state, 13).attackBonus > 0.35)
			check.is_false(DebuffEngine.applyTileSilence(state, 13, 3.0))
		end
	)

	test.case(
		"E4_Orbital snipes globally, refunds Energy on Shield break, leaves Lv6 EmpFallout zone, and fires Lv12 Aftershock",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			-- Tile 1 to far track point (> 40 studs away -> Global reach!)
			local boss = makeEnemy(1, 2000, 45, { shield = 100, isBoss = true })
			state.enemies = { boss }

			local orbital = makeTile("E4_Orbital", 1, 12)
			state.tiles[1] = orbital

			-- Basic shot: 52 * 1.50 (Boss) = 78 raw * 2.5 (Shield) = 195 > 100 Shield -> breaks Shield & refunds +18 Energy + 12 onHit (+ 0.2 passive)!
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.shield, 0)
			check.is_true(orbital.units[1].energy >= 30 and orbital.units[1].energy < 31)

			-- Orbital Lance at Lv12 spawns EmpFallout zone + 1.0s Satellite Aftershock
			orbital.units[1].energy = 80
			orbital.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#state.trackZones, 1)
			check.equal(state.trackZones[1].kind, "EmpFallout")
			check.is_true(boss.debuffs.shieldRegenBlockTimer > 0)

			-- Step 1.05s to fire Satellite Aftershock
			orbital.units[1].attackCooldown = 999
			local hpBeforeAftershock = boss.hp
			CombatLogic.step(state, 1.05, makeConstRng(0.99))
			check.is_true(boss.hp < hpBeforeAftershock)
		end
	)

	test.case(
		"E5_Thermite spreads Burn pops on death (capped at recursion depth) and escalates Lv12 Thermal Blanket Burn",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local frail = makeEnemy(1, 10, nearDist + 0.5)
			local survivor = makeEnemy(2, 2000, nearDist)
			state.enemies = { frail, survivor }

			local thermite = makeTile("E5_Thermite", 1, 12)
			thermite.units[1].energy = 75
			state.tiles[15] = thermite

			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#state.enemies, 1) -- frail died and popped Burn onto survivor
			check.equal(#state.trackZones, 1)
			check.equal(state.trackZones[1].kind, "ThermalBlanket")
			local burnBefore = survivor.debuffs.burnDps
			check.is_true(burnBefore > 0)

			-- Escalating Burn inside Lv12 ThermalBlanket increases burnDps over time
			thermite.units[1].attackCooldown = 999
			CombatLogic.step(state, 1.0, makeConstRng(0.99))
			check.is_true(survivor.debuffs.burnDps > burnBefore)

			-- Burn death-pop timer refresh: Lv1 preserves remaining burnTimer; Lv6 refreshes to GameConfig.BURN_BASE_DURATION (3.0s)
			local function measureSurvivingBurnTimerAfterPop(level: number): number
				local s = MatchLogic.createInitialState()
				s.wave = 1
				s.nextWaveCountdown = 100
				local f = makeEnemy(1, 500, nearDist + 1.0)
				local surv = makeEnemy(2, 5000, nearDist)
				s.enemies = { f, surv }

				local th = makeTile("E5_Thermite", 1, level)
				s.tiles[15] = th
				CombatLogic.step(s, 0.05, makeConstRng(0.99))

				-- Let Burn tick down for 2.0s without further Thermite shots
				th.units[1].attackCooldown = 999
				CombatLogic.step(s, 1.0, makeConstRng(0.99))
				CombatLogic.step(s, 1.0, makeConstRng(0.99))

				-- Finish frail via C1_Trooper and observe survivor burnTimer
				f.hp = 1
				s.tiles[14] = makeTile("C1_Trooper", 1, 1)
				CombatLogic.step(s, 0.05, makeConstRng(0.99))
				return surv.debuffs.burnTimer
			end
			check.is_true(measureSurvivingBurnTimerAfterPop(1) < 1.2)
			check.is_true(
				measureSurvivingBurnTimerAfterPop(6) >= GameConfig.BURN_BASE_DURATION - 0.1
			)
		end
	)

	test.case(
		"E6_Impact applies passive Root independent of Stun DR and triggers Breach Shockwave (early Shatter, Knockback, Stun, Root)",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local boss = makeEnemy(1, 5000, nearDist + 20, { isBoss = true })
			DebuffEngine.applyStun(boss, 0.5) -- hardCcDrCount = 1, rootDrCount still 0
			state.enemies = { boss }

			local impact = makeTile("E6_Impact", 1, 12)
			state.tiles[15] = impact
			-- rng = 0.99 (miss crit), 0.10 (triggers 30% passive Root)
			CombatLogic.step(state, 0.05, makeSeqRng({ 0.99, 0.10 }))
			check.is_true(boss.debuffs.rootTimer > 0)
			check.equal(boss.debuffs.hardCcDrCount, 1)
			check.equal(boss.debuffs.rootDrCount, 1)

			-- Breach Shockwave breaks Freeze early (-> Chill), knocks back, stuns, and roots
			DebuffEngine.applyFreeze(boss, 1.6, 50)
			local distBefore = boss.totalDistanceTraveled
			impact.units[1].energy = 75
			impact.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.debuffs.freezeTimer, 0)
			check.is_true(boss.debuffs.chillTimer > 0)
			check.is_true(boss.totalDistanceTraveled < distBefore)
			check.is_true(boss.debuffs.stunTimer > 0)
			check.is_true(boss.debuffs.rootTimer > 0)
		end
	)

	test.case(
		"L1_Goliath is Silence-immune, crits harder vs Wounded, early-Shatters on Heavy Cleave (4th at Lv6), and stacks Lv12 Overdrive Tempo",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local boss = makeEnemy(1, 10000, nearDist + 2.0, { isBoss = true })
			local add = makeEnemy(2, 10000, nearDist)
			DebuffEngine.applyWounded(boss, 10.0, 1)
			state.enemies = { boss, add }

			local goliath = makeTile("L1_Goliath", 1, 12)
			state.tiles[15] = goliath

			-- 100% immune to Silence and Energy Drain
			check.is_false(DebuffEngine.applyTileSilence(state, 15, 5.0))
			check.is_false(DebuffEngine.applyEnergyDrain(state, 15, 50))

			-- 3 normal shots + 4th shot Heavy Cleave Splash (Lv6 cadence=4) breaking Freeze early
			for _ = 1, 3 do
				goliath.units[1].attackCooldown = 0
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
			end
			DebuffEngine.applyFreeze(boss, 1.6, 50)
			goliath.units[1].attackCooldown = 0
			local cleaveStep = CombatLogic.step(state, 0.05, makeConstRng(0.01))
			check.equal(cleaveStep.shots[1].shape, "Splash")
			check.equal(boss.debuffs.freezeTimer, 0)
			check.is_true(boss.debuffs.chillTimer > 0)
			check.equal(goliath.units[1].spoolStacks, 4)
		end
	)

	test.case(
		"L2_Barrage deals bonus Controlled dmg without breaking Freeze on basics, and Saturation Salvo deals %Max HP + early Shatter",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local boss = makeEnemy(1, 20000, nearDist, { isBoss = true })
			DebuffEngine.applyFreeze(boss, 1.6, 50)
			state.enemies = { boss }

			local barrage = makeTile("L2_Barrage", 1, 12)
			state.tiles[15] = barrage

			-- Basic Splash attack deals bonus dmg vs Controlled and MUST preserve Freeze
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(boss.debuffs.freezeTimer > 0)
			check.equal(boss.debuffs.woundedStacks, 1)

			-- Saturation Salvo (Lv12: 8 rockets + Bunker-Buster) breaks Freeze -> drops to Chill & deals heavy %Max HP
			barrage.units[1].energy = 85
			barrage.units[1].attackCooldown = 0
			local salvoStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(salvoStep.shots[1].isSkill)
			check.equal(boss.debuffs.freezeTimer, 0)
			check.is_true(boss.debuffs.chillTimer > 0)
			check.is_true(salvoStep.shots[1].damage > 1500)

			local function measureSalvoDamage(level: number, isBoss: boolean): number
				local s = MatchLogic.createInitialState()
				s.wave = 5
				s.nextWaveCountdown = 100
				local e = makeEnemy(1, 200000, nearDist, { isBoss = isBoss })
				DebuffEngine.applyWounded(e, 20.0, 3)
				s.enemies = { e }
				local b = makeTile("L2_Barrage", 1, level)
				b.units[1].energy = 85
				s.tiles[15] = b
				local res = CombatLogic.step(s, 0.05, makeConstRng(0.99))
				return res.shots[1].damage
			end
			-- Non-Boss: Lv12 Bunker Buster must NOT double pctHpCapPerRocket (identical to Lv6)
			check.is_true(
				math.abs(measureSalvoDamage(12, false) - measureSalvoDamage(6, false)) < 1e-4
			)
			-- Boss: Lv12 Bunker Buster doubles 8th rocket cap (+600 * 1.45 Wounded * 1.35 Boss = +1174.5)
			local bossDelta = measureSalvoDamage(12, true) - measureSalvoDamage(6, true)
			check.is_true(math.abs(bossDelta - (600 * 1.45 * 1.35)) < 1e-3)
		end
	)

	test.case(
		"L3_Cipher triggers Shield-Break Overcharge (+Energy & Lv12 Hyper-Cadence) and Phantom Protocol 8-bolt unshielded %Max HP",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local boss = makeEnemy(1, 20000, nearDist, { shield = 200, isBoss = true })
			state.enemies = { boss }

			local cipher = makeTile("L3_Cipher", 1, 12)
			state.tiles[15] = cipher

			-- Basic hit breaks 200 Shield (105 * 1.30 * 2.8 = 382.2 > 200) -> triggers Overcharge + Hyper-Cadence cooldown reset!
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(boss.shield, 0)
			check.equal(cipher.units[1].attackCooldown, 0)
			check.is_true(cipher.units[1].energy >= 20)
			check.is_true((cipher.units[1].selfAsBoost or 0) > 0)

			-- Phantom Protocol at Lv6+ fires 8 bolts with %Max HP EMP vs unshielded Boss
			cipher.units[1].energy = 80
			cipher.units[1].attackCooldown = 0
			local skillStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			local skillBolts = 0
			for _, s in ipairs(skillStep.shots) do
				if s.isSkill then
					skillBolts += 1
				end
			end
			check.equal(skillBolts, 8)
			check.is_true(boss.debuffs.shieldRegenBlockTimer > 0)

			-- preferShielded prioritization & unshielded-only 6th-hit Overcharge cadence
			local cadenceState = MatchLogic.createInitialState()
			cadenceState.wave = 5
			cadenceState.nextWaveCountdown = 100
			local frontUnshielded = makeEnemy(1, 50000, nearDist + 5.0, { isBoss = true })
			local backShielded = makeEnemy(2, 50000, nearDist, { shield = 10000, isBoss = true })
			cadenceState.enemies = { frontUnshielded, backShielded }

			local cipherLv1 = makeTile("L3_Cipher", 1, 1)
			cadenceState.tiles[15] = cipherLv1
			local firstShotStep = CombatLogic.step(cadenceState, 0.05, makeConstRng(0.99))
			-- Must prioritize backShielded ahead of frontUnshielded
			check.equal(firstShotStep.shots[1].enemyId, backShielded.id)
			-- Hitting active Shield without breaking does NOT increment 6th-hit counter
			check.equal(cipherLv1.units[1].shotCount, 0)

			-- Drop shield and isolate single unshielded Boss: 5 hits don't Overcharge, 6th triggers Overcharge
			cadenceState.enemies = { backShielded }
			backShielded.shield = 0
			cipherLv1.units[1].energy = 0
			for _ = 1, 5 do
				cipherLv1.units[1].attackCooldown = 0
				local step = CombatLogic.step(cadenceState, 0.05, makeConstRng(0.99))
				check.equal(#step.shots, 1)
			end
			check.equal(cipherLv1.units[1].shotCount, 5)
			cipherLv1.units[1].attackCooldown = 0
			local sixthStep = CombatLogic.step(cadenceState, 0.05, makeConstRng(0.99))
			check.equal(cipherLv1.units[1].shotCount, 6)
			check.equal(#sixthStep.shots, 2) -- basic hit + Overcharge Splash
			check.equal(sixthStep.shots[2].shape, "Splash")
		end
	)

	test.case(
		"L4_Helios chains 4->6 targets, scales Ion Grid from InRange to OwnBoard at Lv12, and pulses anti-loop Ion Tempest Energy",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(1)
			state.enemies = {}
			for i = 1, 6 do
				table.insert(
					state.enemies,
					makeEnemy(i, 2000, nearDist + (6 - i) * 1.5, { shield = 100 })
				)
			end

			local helios = makeTile("L4_Helios", 1, 1)
			state.tiles[1] = helios
			local farTrooper = makeTile("C1_Trooper", 1, 1)
			farTrooper.units[1].attackCooldown = 999
			state.tiles[18] = farTrooper -- corner-to-corner from tile 1 (24.23 studs)
			local cap = makeTile("R4_Capacitor", 1, 1)
			cap.units[1].attackCooldown = 999
			state.tiles[2] = cap
			MatchLogic.markAurasDirty(state)

			-- Lv1 InRange does NOT reach tile 18
			check.equal(CombatLogic.getTileStats(state, 18).aura.techSkillDamageBonus, 0)
			-- Lv12 OwnBoard reaches tile 18 with +20% EMP/TechSkill Dmg + +20% ER
			helios.units[1].level = 12
			MatchLogic.markAurasDirty(state)
			local stats18 = CombatLogic.getTileStats(state, 18)
			check.is_true(math.abs(stats18.aura.techSkillDamageBonus - 0.20) < 1e-4)
			check.is_true(math.abs(stats18.aura.empDamageBonus - 0.20) < 1e-4)
			check.is_true(math.abs(stats18.energyRechargeMultiplier - 1.20) < 1e-4)

			-- Lv6+ basic Chain hits 6 targets; Ion Tempest gives Energy to Trooper while skipping Capacitor
			local basicStep = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#basicStep.shots, 6)

			helios.units[1].energy = 85
			helios.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(farTrooper.units[1].energy, 24)
			check.is_true(cap.units[1].energy < 1)
		end
	)

	test.case(
		"L5_Caustic creates AcidFire puddles, triggers Lv6 Chemical Flare bursts, and Lv12 Napalm-Acid death eruptions",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local frail = makeEnemy(1, 200, nearDist + 1.0)
			local tank = makeEnemy(2, 5000, nearDist)
			state.enemies = { frail, tank }

			local caustic = makeTile("L5_Caustic", 1, 12)
			state.tiles[15] = caustic

			-- First shot creates AcidFire puddle + applies Acid & Burn to both
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(#state.trackZones, 1)
			check.equal(state.trackZones[1].kind, "AcidFire")
			check.is_true(tank.debuffs.acidStacks >= 1 and tank.debuffs.burnDps > 0)

			-- Kill frail while afflicted with Acid+Burn -> Lv12 Napalm-Acid eruption spawns 2nd AcidFire puddle
			caustic.units[1].attackCooldown = 999
			frail.hp = 1
			CombatLogic.step(state, 0.9, makeConstRng(0.99))
			check.equal(#state.enemies, 1)
			check.is_true(#state.trackZones >= 2)
		end
	)

	test.case(
		"L6_Zero freezes in 3 hits, explodes AoE Shatter with Lv6 Chill spread, drops back to Chill, and deals Lv12 Boss %Max HP",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 5
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)

			local mob1 = makeEnemy(1, 5000, nearDist + 1.0)
			local mob2 = makeEnemy(2, 5000, nearDist)
			state.enemies = { mob1, mob2 }

			local zero = makeTile("L6_Zero", 1, 12)
			state.tiles[15] = zero

			-- 3 basic Splash hits reach CHILL_FREEZE_THRESHOLD = 3 and trigger Freeze
			for _ = 1, 3 do
				zero.units[1].attackCooldown = 0
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
			end
			check.is_true(mob1.debuffs.freezeTimer > 0)

			-- Absolute Zero detonates Shatter on already-Frozen mobs and spreads Chill
			local hp2Before = mob2.hp
			zero.units[1].energy = 80
			zero.units[1].attackCooldown = 0
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(mob1.debuffs.freezeTimer, 0)
			check.is_true(mob1.debuffs.chillTimer > 0)
			check.is_true(mob2.hp < hp2Before)

			-- C6_Coolant basic Chill + L6_Zero combo: snaps into Freeze in 1 Zero hit
			local comboState = MatchLogic.createInitialState()
			comboState.wave = 5
			comboState.nextWaveCountdown = 100
			local comboTarget = makeEnemy(1, 5000, nearDist)
			comboState.enemies = { comboTarget }

			local coolant = makeTile("C6_Coolant", 1, 1)
			comboState.tiles[14] = coolant
			CombatLogic.step(comboState, 0.05, makeConstRng(0.99))
			check.is_true(comboTarget.debuffs.chillTimer > 0)
			check.equal(comboTarget.debuffs.chillStacks, 0)
			check.is_true(comboTarget.debuffs.hasExternalChill)
			check.equal(comboTarget.debuffs.freezeTimer, 0)

			coolant.units[1].attackCooldown = 999
			local comboZero = makeTile("L6_Zero", 1, 1)
			comboState.tiles[15] = comboZero
			CombatLogic.step(comboState, 0.05, makeConstRng(0.99))
			check.is_true(comboTarget.debuffs.freezeTimer > 0)
			check.is_false(comboTarget.debuffs.hasExternalChill)
		end
	)

	test.case(
		"enforces %Max HP exclusivity strictly on Legendaries (Epics never scale with Boss maxHp)",
		function()
			local function measureHitDamage(
				unitId: UnitId,
				level: number,
				useSkill: boolean,
				bossMaxHp: number
			): number
				local state = MatchLogic.createInitialState()
				state.wave = 5
				state.nextWaveCountdown = 100
				local nearDist = findNearestTrackDistance(15)
				local boss = makeEnemy(1, bossMaxHp, nearDist, { isBoss = true })
				state.enemies = { boss }
				local tile = makeTile(unitId, 1, level)
				if useSkill then
					tile.units[1].energy = GameConfig.getUnitDef(unitId).energyCost
				end
				state.tiles[15] = tile
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
				return bossMaxHp - boss.hp
			end

			-- Epics (E1_Siege, E2_Deadeye, E4_Orbital) deal IDENTICAL damage to 2,000 HP vs 200,000 HP Boss
			local siegeLow = measureHitDamage("E1_Siege", 12, true, 2000)
			local siegeHigh = measureHitDamage("E1_Siege", 12, true, 200000)
			check.is_true(math.abs(siegeLow - siegeHigh) < 1e-4)

			local deadeyeLow = measureHitDamage("E2_Deadeye", 12, false, 2000)
			local deadeyeHigh = measureHitDamage("E2_Deadeye", 12, false, 200000)
			check.is_true(math.abs(deadeyeLow - deadeyeHigh) < 1e-4)

			local orbitalLow = measureHitDamage("E4_Orbital", 12, true, 2000)
			local orbitalHigh = measureHitDamage("E4_Orbital", 12, true, 200000)
			check.is_true(math.abs(orbitalLow - orbitalHigh) < 1e-4)

			-- Legendaries (L2_Barrage, L3_Cipher Lv6+, L6_Zero Lv12 Shatter) scale with Boss maxHp
			local barrageLow = measureHitDamage("L2_Barrage", 1, true, 2000)
			local barrageHigh = measureHitDamage("L2_Barrage", 1, true, 200000)
			check.is_true(barrageHigh > barrageLow + 100)

			local cipherLow = measureHitDamage("L3_Cipher", 6, true, 2000)
			local cipherHigh = measureHitDamage("L3_Cipher", 6, true, 200000)
			check.is_true(cipherHigh > cipherLow + 100)

			local function measureZeroShatter(bossMaxHp: number): number
				local state = MatchLogic.createInitialState()
				state.wave = 5
				state.nextWaveCountdown = 100
				local nearDist = findNearestTrackDistance(15)
				local boss = makeEnemy(1, bossMaxHp, nearDist, { isBoss = true })
				state.enemies = { boss }
				local tile = makeTile("L6_Zero", 1, 12)
				DebuffEngine.applyFreeze(boss, 1.6, 50)
				tile.units[1].energy = GameConfig.getUnitDef("L6_Zero").energyCost
				state.tiles[15] = tile
				CombatLogic.step(state, 0.05, makeConstRng(0.99))
				return bossMaxHp - boss.hp
			end
			check.is_true(measureZeroShatter(200000) > measureZeroShatter(2000) + 1000)
		end
	)
end)
