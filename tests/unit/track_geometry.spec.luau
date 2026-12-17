--!strict

local frktest = require("../vendor/frktest/frktest")
local check = frktest.assert.check
local test = frktest.test

local AvatarClassLogic = require("../../src/shared/Modules/AvatarClassLogic")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")
local UnitCatalog = require("../../src/shared/Modules/UnitCatalog")

type BoardLayoutId = MatchTypes.BoardLayoutId
type BoardSide = MatchTypes.BoardSide
type EnemyState = MatchTypes.EnemyState

local function makeConstRng(value: number): () -> number
	return function(): number
		return value
	end
end

local function makeEnemy(id: number, hp: number, dist: number): EnemyState
	return {
		id = id,
		enemyId = "MOB_Drone",
		hp = hp,
		maxHp = hp,
		shield = 0,
		maxShield = 0,
		baseSpeed = 0,
		totalDistanceTraveled = dist,
		killGold = 5,
		isBoss = false,
		specialization = "Basic",
		debuffs = {
			woundedStacks = 0,
			woundedTimer = 0,
			woundedMaxCap = 0,
			chillSlow = 0,
			chillStacks = 0,
			chillTimer = 0,
			hasExternalChill = false,
			freezeTimer = 0,
			freezeShatterDamage = 0,
			freezeCritChance = 0,
			freezeCritMult = 1.5,
			freezeShatterRadius = 0,
			freezeShatterChillSlow = 0,
			freezeShatterBossPctHp = 0,
			freezeSourceId = nil,
			acidStacks = 0,
			acidDps = 0,
			acidCritChance = 0,
			acidCritMult = 1.5,
			acidTimer = 0,
			acidSourceId = nil,
			burnDps = 0,
			burnCritChance = 0,
			burnCritMult = 1.5,
			burnTimer = 0,
			burnPopDamage = 0,
			burnPopRadius = 0,
			burnPopRefresh = 0,
			napalmDeathLevel = 0,
			napalmDeathDamage = 0,
			burnSourceId = nil,
			contractTimer = 0,
			contractDamageAmp = 0,
			contractSourceLevel = 0,
			contractNextHpThreshold = 0,
			contractSourceTileIdx = 0,
			shieldRegenBlockTimer = 0,
			stunTimer = 0,
			rootTimer = 0,
			hardCcDrCount = 0,
			rootDrCount = 0,
		},
	}
end

local function distFromPointToTileAabb(px: number, pz: number, tileX: number, tileZ: number): number
	local halfTile = TrackGeometry.TILE_SIZE * 0.5
	local dx = math.max(0, math.abs(px - tileX) - halfTile)
	local dz = math.max(0, math.abs(pz - tileZ) - halfTile)
	return math.sqrt(dx * dx + dz * dz)
end

local function minDistFromTileToTrack(
	side: BoardSide,
	tileIdx: number,
	layout: BoardLayoutId,
	trackSide: BoardSide?
): number
	local tp = TrackGeometry.getTilePosition(side, tileIdx, layout)
	local loopLen = TrackGeometry.getLoopLength(layout)
	local minDist = math.huge
	local d = 0
	while d <= loopLen do
		local tx, tz = TrackGeometry.sampleTrackXZ(d, layout, trackSide)
		local dist = distFromPointToTileAabb(tx, tz, tp.x, tp.z)
		if dist < minDist then
			minDist = dist
		end
		d += 0.5
	end
	return minDist
end

local function minCenterDistFromTileToTrack(
	side: BoardSide,
	tileIdx: number,
	layout: BoardLayoutId
): number
	local tp = TrackGeometry.getTilePosition(side, tileIdx, layout)
	local loopLen = TrackGeometry.getLoopLength(layout)
	local minDist = math.huge
	local d = 0
	while d <= loopLen do
		local tx, tz = TrackGeometry.sampleTrackXZ(d, layout)
		local dx = tx - tp.x
		local dz = tz - tp.z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist < minDist then
			minDist = dist
		end
		d += 0.5
	end
	return minDist
end

local function assertLoopContinuity(layout: BoardLayoutId, boardSide: BoardSide?): ()
	local loopLen = TrackGeometry.getLoopLength(layout)
	local s0 = TrackGeometry.sampleTrackPosition(0, layout, boardSide)
	local sEnd = TrackGeometry.sampleTrackPosition(loopLen, layout, boardSide)
	check.is_true(math.abs(s0.x - sEnd.x) < 1e-4)
	check.is_true(math.abs(s0.z - sEnd.z) < 1e-4)
	check.is_true(math.abs(s0.yaw - sEnd.yaw) < 1e-4)

	local prevX, prevZ = TrackGeometry.sampleTrackXZ(0, layout, boardSide)
	local step = 0.5
	local d = step
	while d <= loopLen do
		local curX, curZ = TrackGeometry.sampleTrackXZ(d, layout, boardSide)
		local jump = math.sqrt((curX - prevX) ^ 2 + (curZ - prevZ) ^ 2)
		check.is_true(jump <= step + 0.05)
		prevX, prevZ = curX, curZ
		d += step
	end
end

test.suite("TrackGeometry", function()
	test.case(
		"SoloSingleGrid centers one 6x3 pad inside a tightened oval with zero overlap and full range coverage",
		function()
			local layout: BoardLayoutId = "SoloSingleGrid"
			check.is_false(TrackGeometry.hasDormantGrid(layout))
			local loopLen = TrackGeometry.getLoopLength(layout)
			check.is_true(loopLen > 80)

			assertLoopContinuity(layout)

			-- Single 6x3 pad centered at (0, GRID_Y, 0)
			local sumX = 0
			local sumZ = 0
			for tileIdx = 1, GameConfig.GRID_SIZE do
				local activePos = TrackGeometry.getTilePosition("Active", tileIdx, layout)
				local dormantPos = TrackGeometry.getTilePosition("Dormant", tileIdx, layout)
				check.is_true(math.abs(activePos.x - dormantPos.x) < 1e-4)
				check.is_true(math.abs(activePos.z - dormantPos.z) < 1e-4)
				sumX += activePos.x
				sumZ += activePos.z
				if activePos.row == 2 then
					check.is_true(math.abs(activePos.z) < 1e-4)
				end
			end
			check.is_true(math.abs(sumX) < 1e-4)
			check.is_true(math.abs(sumZ) < 1e-4)

			-- Non-overlapping tiles vs. track width + consistent 4-side margin
			local minRequiredClearance = TrackGeometry.TRACK_WIDTH * 0.5 + 1.5
			for tileIdx = 1, GameConfig.GRID_SIZE do
				local clearance = minDistFromTileToTrack("Active", tileIdx, layout)
				check.is_true(clearance > minRequiredClearance)
			end

			local cfg = TrackGeometry.getLayoutConfig(layout)
			local halfTrack = TrackGeometry.TRACK_WIDTH * 0.5
			local gridHalfX = (
				GameConfig.GRID_COLS * TrackGeometry.TILE_STEP - TrackGeometry.TILE_GAP
			) * 0.5
			local gridHalfZ = (
				GameConfig.GRID_ROWS * TrackGeometry.TILE_STEP - TrackGeometry.TILE_GAP
			) * 0.5
			local marginX = (cfg.trackHalfX - halfTrack) - gridHalfX
			local marginZ = (cfg.trackHalfZ - halfTrack) - gridHalfZ
			check.is_true(math.abs(marginX - marginZ) < 1e-4)
			check.is_true(marginX > 2.0)

			-- Every unit range (including Short = 15.5) reaches the track from every tile
			local minUnitRange = math.huge
			for _, unitId in UnitCatalog.getOrderedIds() do
				local def = UnitCatalog.get(unitId)
				if def.range < minUnitRange then
					minUnitRange = def.range
				end
			end
			for tileIdx = 1, GameConfig.GRID_SIZE do
				local distToTrack = minCenterDistFromTileToTrack("Active", tileIdx, layout)
				check.is_true(distToTrack < minUnitRange)
			end
		end
	)

	test.case(
		"CoopSplitLane spawns on left corners, walks left road into middle corridor, and maintains symmetric 2P clearance",
		function()
			local layout: BoardLayoutId = "CoopSplitLane"
			check.is_true(TrackGeometry.hasDormantGrid(layout))
			local loopLen = TrackGeometry.getLoopLength(layout)
			check.is_true(loopLen > 100)

			assertLoopContinuity(layout, "Active")
			assertLoopContinuity(layout, "Dormant")

			-- Active (+Z) spawns at bottom-left (-18, +17) and walks UP the left road first
			local activeSpawn = TrackGeometry.sampleTrackPosition(0, layout, "Active")
			check.is_true(math.abs(activeSpawn.x + 18) < 1e-4)
			check.is_true(math.abs(activeSpawn.z - 17) < 1e-4)
			local activeLeftMid = TrackGeometry.sampleTrackPosition(6, layout, "Active")
			check.is_true(math.abs(activeLeftMid.x + 18) < 1e-4)
			check.is_true(math.abs(activeLeftMid.z - 11) < 1e-4)
			check.is_true(math.abs(math.abs(activeLeftMid.yaw) - math.pi) < 1e-4)

			-- Dormant (-Z) spawns at top-left (-18, -17) and walks DOWN the left road first
			local dormantSpawn = TrackGeometry.sampleTrackPosition(0, layout, "Dormant")
			check.is_true(math.abs(dormantSpawn.x + 18) < 1e-4)
			check.is_true(math.abs(dormantSpawn.z + 17) < 1e-4)
			local dormantLeftMid = TrackGeometry.sampleTrackPosition(6, layout, "Dormant")
			check.is_true(math.abs(dormantLeftMid.x + 18) < 1e-4)
			check.is_true(math.abs(dormantLeftMid.z + 11) < 1e-4)
			check.is_true(math.abs(dormantLeftMid.yaw) < 1e-4)

			-- Both sides converge on shared middle corridor (z = 0, heading +X, yaw = +pi/2)
			local activeCenter = TrackGeometry.sampleTrackPosition(32.85, layout, "Active")
			local dormantCenter = TrackGeometry.sampleTrackPosition(32.85, layout, "Dormant")
			check.is_true(math.abs(activeCenter.z) < 1e-4)
			check.is_true(math.abs(dormantCenter.z) < 1e-4)
			check.is_true(math.abs(activeCenter.yaw - math.pi * 0.5) < 1e-4)
			check.is_true(math.abs(dormantCenter.yaw - math.pi * 0.5) < 1e-4)

			-- Exact Z-mirror symmetry between Active and Dormant track loops
			for d = 0, math.floor(loopLen), 2 do
				local ax, az = TrackGeometry.sampleTrackXZ(d, layout, "Active")
				local dx, dz = TrackGeometry.sampleTrackXZ(d, layout, "Dormant")
				check.is_true(math.abs(ax - dx) < 1e-4)
				check.is_true(math.abs(az + dz) < 1e-4)
			end

			-- Symmetric Active (+Z) vs Dormant (-Z) tiles and non-overlap against both loops
			local minRequiredClearance = TrackGeometry.TRACK_WIDTH * 0.5 + 1.5
			for tileIdx = 1, GameConfig.GRID_SIZE do
				local activePos = TrackGeometry.getTilePosition("Active", tileIdx, layout)
				local dormantPos = TrackGeometry.getTilePosition("Dormant", tileIdx, layout)
				check.is_true(math.abs(activePos.x - dormantPos.x) < 1e-4)
				check.is_true(activePos.z > 0)
				check.is_true(dormantPos.z < 0)
				check.is_true(math.abs(activePos.z + dormantPos.z) < 1e-4)

				check.is_true(
					minDistFromTileToTrack("Active", tileIdx, layout, "Active")
						> minRequiredClearance
				)
				check.is_true(
					minDistFromTileToTrack("Active", tileIdx, layout, "Dormant")
						> minRequiredClearance
				)
				check.is_true(
					minDistFromTileToTrack("Dormant", tileIdx, layout, "Active")
						> minRequiredClearance
				)
				check.is_true(
					minDistFromTileToTrack("Dormant", tileIdx, layout, "Dormant")
						> minRequiredClearance
				)
			end

			-- Both front-row and mid-row Short-range (15.5) tiles overlap on the center lane (z = 0)
			local frontActive = TrackGeometry.getTilePosition("Active", 3, layout)
			local frontDormant = TrackGeometry.getTilePosition("Dormant", 3, layout)
			check.is_true(math.abs(frontActive.z - frontDormant.z) > TrackGeometry.TRACK_WIDTH)
			check.is_true(frontActive.z < 15.5)
			check.is_true(math.abs(frontDormant.z) < 15.5)
		end
	)

	test.case(
		"CombatLogic and AvatarClassLogic respect state.boardLayout for SoloSingleGrid",
		function()
			local state = MatchLogic.createInitialState("Broker", nil, nil, "SoloSingleGrid")
			check.equal(state.boardLayout, "SoloSingleGrid")

			-- Place C1_Trooper on center tile (row 2, col 3 => tile 9 at z = 0)
			local tileIdx = 9
			local unitDef = GameConfig.getUnitDef("C1_Trooper")
			state.tiles[tileIdx] = {
				unitId = "C1_Trooper",
				count = 1,
				units = {
					{
						attackCooldown = 0,
						energy = 0,
						shotCount = 0,
						level = 1,
					},
				},
			}

			-- Find nearest SoloSingleGrid track point to tile 9
			local tilePos = TrackGeometry.getTilePosition("Active", tileIdx, "SoloSingleGrid")
			local loopLen = TrackGeometry.getLoopLength("SoloSingleGrid")
			local nearDist = 0
			local bestDistSq = math.huge
			for d = 0, math.floor(loopLen), 1 do
				local p = TrackGeometry.sampleTrackPosition(d, "SoloSingleGrid")
				local dSq = (p.x - tilePos.x) ^ 2 + (p.z - tilePos.z) ^ 2
				if dSq < bestDistSq then
					bestDistSq = dSq
					nearDist = d
				end
			end
			check.is_true(math.sqrt(bestDistSq) < unitDef.range)

			local enemy = makeEnemy(1, 200, nearDist)
			state.enemies = { enemy }
			state.nextWaveCountdown = 999

			local res = CombatLogic.step(state, 0.2, makeConstRng(0.99))
			check.is_true(#res.shots >= 1)
			check.is_true(enemy.hp < 200)

			-- Avatar Broker skill places BountyZone on SoloSingleGrid track (|z| <= 11.25)
			state.avatarTileIndex = tileIdx
			local castRes = AvatarClassLogic.castActiveSkill(state)
			check.is_true(castRes.ok)
			check.equal(#state.trackZones, 1)
			check.is_true(math.abs(state.trackZones[1].z) <= 11.3)
		end
	)
end)
