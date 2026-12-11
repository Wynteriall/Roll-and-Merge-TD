--!strict

local frktest = require("../vendor/frktest/frktest")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchSession = require("../../src/shared/Modules/MatchSession")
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

local function makeEnemy(id: number, hp: number, dist: number): EnemyState
	return {
		id = id,
		hp = hp,
		maxHp = hp,
		shield = 0,
		maxShield = 0,
		baseSpeed = 0,
		totalDistanceTraveled = dist,
		killGold = 5,
		isBoss = false,
		specialization = "Basic",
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

test.suite("EnergyShapesAuras", function()
	test.case(
		"Energy Recharge multiplies energyOnHit and energyPerSec and triggers Tech Skill deterministically",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(15)
			state.enemies = { makeEnemy(1, 1000, nearDist) }

			local relay = makeTile("C5_Relay", 1)
			state.tiles[15] = relay
			-- Grant +50% Energy Recharge via tile surge
			state.tileSurges[15] = {
				remaining = 5.0,
				attackSpeedBonus = 0,
				energyRechargeBonus = 0.5,
			}
			check.is_true(
				math.abs(CombatLogic.getTileEnergyRechargeMultiplier(state, 15) - 1.5) < 1e-4
			)

			-- C5_Relay has energyPerSec = 4, energyOnHit = 10 -> 1.0s step + 1 hit => (4*1 + 10) * 1.5 = 21 energy
			CombatLogic.stepCombat(state, 1.0, makeConstRng(0.99))
			check.is_true(math.abs(relay.units[1].energy - 21) < 1e-4)

			-- Push to energyCost (70) -> next ready shot casts Tech Skill and resets energy to 0
			relay.units[1].energy = 70
			relay.units[1].attackCooldown = 0
			local step = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			check.is_true(step.shots[1].isSkill)
			check.equal(relay.units[1].energy, 0)
		end
	)

	test.case(
		"Zero-Energy units remain strictly immune to Energy Drain and Silence while Energy units are affected",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			state.enemies = { makeEnemy(1, 2000, nearDist) }

			-- Zero-Energy unit (C2_Marksman) on tile 18
			local marksman = makeTile("C2_Marksman", 1)
			state.tiles[18] = marksman
			check.is_false(CombatLogic.applyEnergyDrain(state, 18, 25))
			check.is_false(CombatLogic.applyTileSilence(state, 18, 3.0))
			check.equal(state.tileSilences[18], nil)

			-- Energy unit (C1_Trooper) on tile 17
			local trooper = makeTile("C1_Trooper", 1)
			trooper.units[1].energy = 60
			state.tiles[17] = trooper

			-- Drain reduces energy cleanly (clamped >= 0)
			check.is_true(CombatLogic.applyEnergyDrain(state, 17, 25))
			check.equal(trooper.units[1].energy, 35)

			-- Silence prevents Energy gain and Tech Skill casting while active
			trooper.units[1].energy = 60
			check.is_true(CombatLogic.applyTileSilence(state, 17, 2.0))
			local stepSilenced = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			local trooperShot: MatchTypes.ShotEvent? = nil
			for _, s in ipairs(stepSilenced.shots) do
				if s.tileIndex == 17 then
					trooperShot = s
					break
				end
			end
			check.is_true(trooperShot ~= nil)
			if trooperShot ~= nil then
				check.is_false(trooperShot.isSkill)
			end
			check.equal(trooper.units[1].energy, 60)

			-- After Silence expires, Tech Skill fires normally
			trooper.units[1].attackCooldown = 0
			local stepReady = CombatLogic.stepCombat(state, 2.1, makeConstRng(0.99))
			local castSkill = false
			for _, s in ipairs(stepReady.shots) do
				if s.tileIndex == 17 and s.isSkill then
					castSkill = true
					break
				end
			end
			check.is_true(castSkill)
		end
	)

	test.case(
		"selectTargetsForShape resolves all 5 locked attack shapes deterministically along the track",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local tileIdx = 15
			local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
			local nearDist = findNearestTrackDistance(tileIdx)

			-- Place 4 enemies along the track near tile 15
			state.enemies = {
				makeEnemy(1, 500, nearDist),
				makeEnemy(2, 500, nearDist + 3),
				makeEnemy(3, 500, nearDist + 6),
				makeEnemy(4, 500, nearDist + 30),
			}
			local enemyX: { number } = {}
			local enemyZ: { number } = {}
			for i = 1, #state.enemies do
				local s = TrackGeometry.sampleTrackPosition(state.enemies[i].totalDistanceTraveled)
				enemyX[i] = s.x
				enemyZ[i] = s.z
			end

			local baseDef = GameConfig.getUnitDef("C1_Trooper")

			-- 1. Single
			local singleDef = table.clone(baseDef)
			singleDef.shape = "Single"
			local singleTargets = CombatLogic.selectTargetsForShape(
				state,
				enemyX,
				enemyZ,
				tilePos.x,
				tilePos.z,
				2,
				singleDef
			)
			check.equal(#singleTargets, 1)
			check.equal(singleTargets[1], 2)

			-- 2. Splash (radius 5 covers enemies 1, 2, 3 around enemy 2, excludes 4)
			local splashDef = table.clone(baseDef)
			splashDef.shape = "Splash"
			splashDef.splashRadius = 5.0
			local splashTargets = CombatLogic.selectTargetsForShape(
				state,
				enemyX,
				enemyZ,
				tilePos.x,
				tilePos.z,
				2,
				splashDef
			)
			check.equal(#splashTargets, 3)

			-- 3. Line (corridor from tile through enemy 1 hits primary enemy 1 and any collinear enemies)
			local lineDef = table.clone(baseDef)
			lineDef.shape = "Line"
			lineDef.lineWidth = 4.0
			local lineTargets = CombatLogic.selectTargetsForShape(
				state,
				enemyX,
				enemyZ,
				tilePos.x,
				tilePos.z,
				1,
				lineDef
			)
			check.is_true(#lineTargets >= 1)
			check.equal(lineTargets[1], 1)

			-- 4. Chain (starts at enemy 1, bounces to 2 then 3 within 5.0 radius, never repeats, skips 4)
			local chainDef = table.clone(baseDef)
			chainDef.shape = "Chain"
			chainDef.chainTargets = 3
			chainDef.chainRadius = 5.0
			local chainTargets = CombatLogic.selectTargetsForShape(
				state,
				enemyX,
				enemyZ,
				tilePos.x,
				tilePos.z,
				1,
				chainDef
			)
			check.equal(#chainTargets, 3)
			check.equal(chainTargets[1], 1)
			check.equal(chainTargets[2], 2)
			check.equal(chainTargets[3], 3)

			-- 5. MultiTarget (picks up to 2 distinct highest-progress enemies in range)
			local multiDef = table.clone(baseDef)
			multiDef.shape = "MultiTarget"
			multiDef.multiTargetCount = 2
			multiDef.range = 10
			local multiTargets = CombatLogic.selectTargetsForShape(
				state,
				enemyX,
				enemyZ,
				tilePos.x,
				tilePos.z,
				3,
				multiDef
			)
			check.equal(#multiTargets, 2)
			check.equal(multiTargets[1], 3)
			check.equal(multiTargets[2], 2)
		end
	)

	test.case(
		"x3 stacked tiles roll independent per-unit procs and independent Tech Skill casts",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 1
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)
			state.enemies = { makeEnemy(1, 5000, nearDist) }

			-- x3 C3_Collector: unit 1 procs (0.10), unit 2 misses (0.90), unit 3 procs (0.10)
			-- Each unit rolls crit first (0.99 -> no crit), then proc
			state.tiles[18] = makeTile("C3_Collector", 3)
			local stepGold = CombatLogic.stepCombat(
				state,
				0.05,
				makeSeqRng({ 0.99, 0.10, 0.99, 0.90, 0.99, 0.10 })
			)
			check.equal(#stepGold.goldProcs, 2)
			check.equal(state.gold, 6)

			-- x3 C1_Trooper: only unit 1 has full energy (60); units 2 and 3 fire basic attacks
			state.tiles[18] = nil
			local troo = makeTile("C1_Trooper", 3)
			troo.units[1].energy = 60
			troo.units[2].energy = 0
			troo.units[3].energy = 0
			state.tiles[18] = troo
			local stepSkill = CombatLogic.stepCombat(state, 0.05, makeConstRng(0.99))
			local skillShots = 0
			local basicShots = 0
			for _, s in ipairs(stepSkill.shots) do
				if s.isSkill then
					skillShots += 1
				else
					basicShots += 1
				end
			end
			check.equal(skillShots, 5)
			check.equal(basicShots, 2)
			check.equal(troo.units[1].energy, 0)
			check.equal(troo.units[2].energy, 12)
			check.equal(troo.units[3].energy, 12)
		end
	)

	test.case(
		"cached tile auras recompute cleanly on board mutations without reallocating aura tables",
		function()
			local session = MatchSession.create()
			local state = MatchSession.getState(session)
			state.dice = 100
			-- Place C5_Relay x2 on tile 14 (adjacent to 15)
			state.tiles[14] = makeTile("C5_Relay", 2)
			MatchLogic.markAurasDirty(state)

			local aura15Ref = state.tileAuras[15]
			local stats15 = CombatLogic.getTileAuraStats(state, 15)
			check.equal(stats15, aura15Ref)
			check.is_false(state.aurasDirty)
			check.is_true(math.abs(stats15.attackSpeedBonus - 0.24) < 1e-4)

			-- Move Relay from tile 14 to tile 1 -> marks dirty, recompute clears tile 15 and buffs tile 2
			local moveOut = MatchSession.dispatch(session, {
				kind = "MoveOrSwapTile",
				fromTile = 14,
				toTile = 1,
			})
			check.is_true(moveOut.result.ok)
			check.is_true(state.aurasDirty)

			local after15 = CombatLogic.getTileAuraStats(state, 15)
			local after2 = CombatLogic.getTileAuraStats(state, 2)
			check.equal(after15, aura15Ref) -- reused table, zero reallocation
			check.is_true(math.abs(after15.attackSpeedBonus - 0) < 1e-4)
			check.is_true(math.abs(after2.attackSpeedBonus - 0.24) < 1e-4)

			-- Selling 1 Relay unit drops tile 2 bonus from 0.24 to 0.12
			local sellOut = MatchSession.dispatch(session, {
				kind = "SellTileUnit",
				tileIndex = 1,
			})
			check.is_true(sellOut.result.ok)
			check.is_true(state.aurasDirty)
			check.is_true(
				math.abs(CombatLogic.getTileAuraStats(state, 2).attackSpeedBonus - 0.12) < 1e-4
			)
		end
	)
end)
