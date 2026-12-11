--!strict
-- Pure Luau oval (rounded-rectangle) track geometry and dual 6x3 grid coordinates.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type BoardSide = MatchTypes.BoardSide

export type TrackSample = {
	x: number,
	y: number,
	z: number,
	yaw: number,
}

export type GridPoint = {
	x: number,
	y: number,
	z: number,
	col: number,
	row: number,
}

local TrackGeometry = {}

TrackGeometry.TILE_SIZE = 4.0
TrackGeometry.TILE_GAP = 0.5
TrackGeometry.TILE_STEP = TrackGeometry.TILE_SIZE + TrackGeometry.TILE_GAP
TrackGeometry.GRID_Y = 0.5
TrackGeometry.GRID_ROW_START_Z = 3.5

TrackGeometry.TRACK_Y = 0.25
TrackGeometry.TRACK_WIDTH = 5.0
TrackGeometry.TRACK_HALF_X = 18.0
TrackGeometry.TRACK_HALF_Z = 18.5
TrackGeometry.CORNER_RADIUS = 5.0

local STRAIGHT_HALF_X = TrackGeometry.TRACK_HALF_X - TrackGeometry.CORNER_RADIUS
local STRAIGHT_HALF_Z = TrackGeometry.TRACK_HALF_Z - TrackGeometry.CORNER_RADIUS
local TOP_LEN = STRAIGHT_HALF_X * 2
local SIDE_LEN = STRAIGHT_HALF_Z * 2
local ARC_LEN = (math.pi * 0.5) * TrackGeometry.CORNER_RADIUS
local LOOP_LENGTH = TOP_LEN * 2 + SIDE_LEN * 2 + ARC_LEN * 4

function TrackGeometry.getLoopLength(): number
	return LOOP_LENGTH
end

function TrackGeometry.sampleTrackXZ(distance: number): (number, number)
	local d = distance % LOOP_LENGTH
	if d < 0 then
		d += LOOP_LENGTH
	end

	local r = TrackGeometry.CORNER_RADIUS
	local hx = TrackGeometry.TRACK_HALF_X
	local hz = TrackGeometry.TRACK_HALF_Z
	local sx = STRAIGHT_HALF_X
	local sz = STRAIGHT_HALF_Z

	-- 1. Top straight (-sx -> +sx, z = -hz)
	if d < TOP_LEN then
		return -sx + d, -hz
	end
	d -= TOP_LEN

	-- 2. Top-right arc (-pi/2 -> 0)
	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return sx + r * math.cos(a), -sz + r * math.sin(a)
	end
	d -= ARC_LEN

	-- 3. Right straight (x = +hx, -sz -> +sz)
	if d < SIDE_LEN then
		return hx, -sz + d
	end
	d -= SIDE_LEN

	-- 4. Bottom-right arc (0 -> pi/2)
	if d < ARC_LEN then
		local a = d / r
		return sx + r * math.cos(a), sz + r * math.sin(a)
	end
	d -= ARC_LEN

	-- 5. Bottom straight (+sx -> -sx, z = +hz)
	if d < TOP_LEN then
		return sx - d, hz
	end
	d -= TOP_LEN

	-- 6. Bottom-left arc (pi/2 -> pi)
	if d < ARC_LEN then
		local a = math.pi * 0.5 + (d / r)
		return -sx + r * math.cos(a), sz + r * math.sin(a)
	end
	d -= ARC_LEN

	-- 7. Left straight (x = -hx, +sz -> -sz)
	if d < SIDE_LEN then
		return -hx, sz - d
	end
	d -= SIDE_LEN

	-- 8. Top-left arc (pi -> 3*pi/2)
	local a = math.pi + (d / r)
	return -sx + r * math.cos(a), -sz + r * math.sin(a)
end

function TrackGeometry.sampleTrackPosition(distance: number): TrackSample
	local d = distance % LOOP_LENGTH
	if d < 0 then
		d += LOOP_LENGTH
	end

	local r = TrackGeometry.CORNER_RADIUS
	local hx = TrackGeometry.TRACK_HALF_X
	local hz = TrackGeometry.TRACK_HALF_Z
	local sx = STRAIGHT_HALF_X
	local sz = STRAIGHT_HALF_Z
	local y = TrackGeometry.TRACK_Y

	-- 1. Top straight (-sx -> +sx, z = -hz)
	if d < TOP_LEN then
		return {
			x = -sx + d,
			y = y,
			z = -hz,
			yaw = math.atan2(1, 0),
		}
	end
	d -= TOP_LEN

	-- 2. Top-right arc (-pi/2 -> 0)
	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return {
			x = sx + r * math.cos(a),
			y = y,
			z = -sz + r * math.sin(a),
			yaw = math.atan2(-math.sin(a), math.cos(a)),
		}
	end
	d -= ARC_LEN

	-- 3. Right straight (x = +hx, -sz -> +sz)
	if d < SIDE_LEN then
		return {
			x = hx,
			y = y,
			z = -sz + d,
			yaw = math.atan2(0, 1),
		}
	end
	d -= SIDE_LEN

	-- 4. Bottom-right arc (0 -> pi/2)
	if d < ARC_LEN then
		local a = d / r
		return {
			x = sx + r * math.cos(a),
			y = y,
			z = sz + r * math.sin(a),
			yaw = math.atan2(-math.sin(a), math.cos(a)),
		}
	end
	d -= ARC_LEN

	-- 5. Bottom straight (+sx -> -sx, z = +hz)
	if d < TOP_LEN then
		return {
			x = sx - d,
			y = y,
			z = hz,
			yaw = math.atan2(-1, 0),
		}
	end
	d -= TOP_LEN

	-- 6. Bottom-left arc (pi/2 -> pi)
	if d < ARC_LEN then
		local a = math.pi * 0.5 + (d / r)
		return {
			x = -sx + r * math.cos(a),
			y = y,
			z = sz + r * math.sin(a),
			yaw = math.atan2(-math.sin(a), math.cos(a)),
		}
	end
	d -= ARC_LEN

	-- 7. Left straight (x = -hx, +sz -> -sz)
	if d < SIDE_LEN then
		return {
			x = -hx,
			y = y,
			z = sz - d,
			yaw = math.atan2(0, -1),
		}
	end
	d -= SIDE_LEN

	-- 8. Top-left arc (pi -> 3*pi/2)
	local a = math.pi + (d / r)
	return {
		x = -sx + r * math.cos(a),
		y = y,
		z = -sz + r * math.sin(a),
		yaw = math.atan2(-math.sin(a), math.cos(a)),
	}
end

function TrackGeometry.getTileXZ(boardSide: BoardSide, tileIdx: number): (number, number)
	local cols = GameConfig.GRID_COLS
	local clamped = math.clamp(math.floor(tileIdx), 1, GameConfig.GRID_SIZE)
	local zeroIdx = clamped - 1
	local col = (zeroIdx % cols) + 1
	local row = math.floor(zeroIdx / cols) + 1

	local x = (col - (cols + 1) * 0.5) * TrackGeometry.TILE_STEP
	local zMag = TrackGeometry.GRID_ROW_START_Z + (row - 1) * TrackGeometry.TILE_STEP
	local z = if boardSide == "Active" then zMag else -zMag
	return x, z
end

function TrackGeometry.getTilePosition(boardSide: BoardSide, tileIdx: number): GridPoint
	local cols = GameConfig.GRID_COLS
	local clamped = math.clamp(math.floor(tileIdx), 1, GameConfig.GRID_SIZE)
	local zeroIdx = clamped - 1
	local col = (zeroIdx % cols) + 1
	local row = math.floor(zeroIdx / cols) + 1

	local x = (col - (cols + 1) * 0.5) * TrackGeometry.TILE_STEP
	local zMag = TrackGeometry.GRID_ROW_START_Z + (row - 1) * TrackGeometry.TILE_STEP
	local z = if boardSide == "Active" then zMag else -zMag

	return {
		x = x,
		y = TrackGeometry.GRID_Y,
		z = z,
		col = col,
		row = row,
	}
end

table.freeze(TrackGeometry)

return TrackGeometry
