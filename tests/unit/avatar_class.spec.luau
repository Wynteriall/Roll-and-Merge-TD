--!strict

local frktest = require("../vendor/frktest/frktest")
local AvatarClassLogic = require("../../src/shared/Modules/AvatarClassLogic")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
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

local function makeEnemy(
	id: number,
	hp: number,
	dist: number,
	opts: { shield: number?, isBoss: boolean? }?
): MatchTypes.EnemyState
	local shield = if opts ~= nil and opts.shield ~= nil then opts.shield else 0
	local isBoss = if opts ~= nil and opts.isBoss ~= nil then opts.isBoss else false
	return {
		id = id,
		hp = hp,
		maxHp = hp,
		shield = shield,
		maxShield = shield,
		baseSpeed = 0,
		totalDistanceTraveled = dist,
		killGold = 5,
		isBoss = isBoss,
		specialization = if shield > 0 then "Shielded" else "Basic",
		debuffs = CombatLogic.createEnemyDebuffs(),
	}
end

test.suite("AvatarClassLogic", function()
	test.case(
		"Avatar occupies any grid tile alongside units without blocking actions or counting toward BoardUnitCap",
		function()
			local state = MatchLogic.createInitialState("Tactician")
			check.equal(state.avatarClassId, "Tactician")
			check.equal(state.avatarTileIndex, 15)
			check.equal(MatchLogic.getTotalBoardUnits(state), 0)

			-- Place unit stack on tile 15 (same tile as Avatar) -> works and cap only counts units
			state.tiles[15] = makeTile("C1_Trooper", 3)
			check.equal(MatchLogic.getTotalBoardUnits(state), 3)

			-- Reject out-of-grid tile indices (off-track boundary)
			check.is_false(AvatarClassLogic.moveAvatarToTile(state, 0).ok)
			check.is_false(AvatarClassLogic.moveAvatarToTile(state, GameConfig.GRID_SIZE + 1).ok)
			check.equal(state.avatarTileIndex, 15)

			-- Move Avatar onto another occupied tile -> succeeds and marks auras dirty
			state.tiles[8] = makeTile("C2_Marksman", 2)
			local moveRes = AvatarClassLogic.moveAvatarToTile(state, 8)
			check.is_true(moveRes.ok)
			check.equal(state.avatarTileIndex, 8)
			check.equal(MatchLogic.getTotalBoardUnits(state), 5)
		end
	)

	test.case(
		"Tile Captain passive aura updates immediately on Avatar movement and cleanses tile silence",
		function()
			-- Tactician: range + procRate boost on occupied tile
			local tact = MatchLogic.createInitialState("Tactician")
			tact.tiles[15] = makeTile("C1_Trooper", 1)
			tact.tiles[14] = makeTile("C1_Trooper", 1)
			CombatLogic.applyTileSilence(tact, 14, 5.0)
			check.is_true(tact.tileSilences[14] ~= nil)

			local aura15 = CombatLogic.getTileAuraStats(tact, 15)
			check.is_true(aura15.rangeBonus > 0)
			check.is_true(aura15.procRateBonus > 0)
			check.equal(CombatLogic.getTileAuraStats(tact, 14).rangeBonus, 0)

			-- Move Tactician to tile 14 -> cleanses silence and transfers aura immediately
			AvatarClassLogic.moveAvatarToTile(tact, 14)
			check.equal(tact.tileSilences[14], nil)
			check.equal(CombatLogic.getTileAuraStats(tact, 15).rangeBonus, 0)
			check.is_true(CombatLogic.getTileAuraStats(tact, 14).rangeBonus > 0)

			-- Breaker: Boss damage boost on occupied tile
			local breaker = MatchLogic.createInitialState("Breaker")
			check.is_true(CombatLogic.getTileAuraStats(breaker, 15).bossDamageBonus > 0)

			-- Broker: Attack Speed + proc boost on occupied tile
			local broker = MatchLogic.createInitialState("Broker")
			local brokerAura = CombatLogic.getTileAuraStats(broker, 15)
			check.is_true(brokerAura.attackSpeedBonus > 0)
			check.is_true(brokerAura.procRateBonus > 0)
		end
	)

	test.case(
		"Track Disruptor Active Skill enforces cooldown and applies Tactician, Breaker, and Broker effects",
		function()
			-- 1. Tactician: pushes enemies backward and applies Root
			local tact = MatchLogic.createInitialState("Tactician")
			tact.wave = 2
			tact.nextWaveCountdown = 100
			tact.enemies = { makeEnemy(1, 500, 25) }
			local tRes = AvatarClassLogic.castActiveSkill(tact)
			check.is_true(tRes.ok)
			check.is_true(tact.enemies[1].totalDistanceTraveled < 25)
			check.is_true(tact.enemies[1].debuffs.rootTimer > 0)
			check.is_true(tact.avatarSkillCooldown > 0)
			-- Cooldown blocks immediate recast
			check.is_false(AvatarClassLogic.castActiveSkill(tact).ok)

			-- 2. Breaker: cracks Shield and applies Wounded stacks to priority Boss
			local breaker = MatchLogic.createInitialState("Breaker")
			breaker.wave = 5
			breaker.nextWaveCountdown = 100
			breaker.enemies = {
				makeEnemy(1, 500, 20, { shield = 100, isBoss = false }),
				makeEnemy(2, 2000, 10, { shield = 1000, isBoss = true }),
			}
			local bRes = AvatarClassLogic.castActiveSkill(breaker)
			check.is_true(bRes.ok)
			check.is_true(breaker.enemies[2].shield < 1000)
			check.is_true(breaker.enemies[2].debuffs.woundedStacks >= 2)

			-- 3. Broker: drops a BountyZone on the track that awards bonus Gold + Dice on kill
			local broker = MatchLogic.createInitialState("Broker")
			broker.wave = 2
			broker.nextWaveCountdown = 100
			broker.gold = 0
			broker.dice = 0
			local brRes = AvatarClassLogic.castActiveSkill(broker)
			check.is_true(brRes.ok)
			check.equal(#broker.trackZones, 1)
			check.equal(broker.trackZones[1].kind, "BountyZone")

			-- Spawn an enemy inside the BountyZone and kill it with Burn -> bonus Gold + Dice!
			local zone = broker.trackZones[1]
			local victim = makeEnemy(1, 5, 0)
			-- Find a track distance inside the zone
			local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")
			local bestDist = 0
			local bestD2 = math.huge
			for d = 0, math.floor(TrackGeometry.getLoopLength()), 1 do
				local p = TrackGeometry.sampleTrackPosition(d)
				local dx = p.x - zone.x
				local dz = p.z - zone.z
				if dx * dx + dz * dz < bestD2 then
					bestD2 = dx * dx + dz * dz
					bestDist = d
				end
			end
			victim.totalDistanceTraveled = bestDist
			broker.enemies = { victim }
			CombatLogic.applyBurn(victim, 100, 1.0)
			CombatLogic.stepCombat(broker, 0.1, makeConstRng(0.99))
			check.is_true(broker.gold > victim.killGold)
			check.is_true(broker.dice >= 1)
		end
	)
end)
