--!strict
-- Pure Luau mode-aware track geometry (SoloSingleGrid vs. CoopSplitLane) and 6x3 grid coordinates.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type BoardSide = MatchTypes.BoardSide
export type BoardLayoutId = MatchTypes.BoardLayoutId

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

export type BoardLayoutConfig = {
	id: BoardLayoutId,
	hasDormantGrid: boolean,
	hasCenterLane: boolean,
	gridRowStartZ: number,
	trackHalfX: number,
	trackHalfZ: number,
	cornerRadius: number,
	loopLength: number,
}

local TrackGeometry = {}

local DEFAULT_LAYOUT: BoardLayoutId = "CoopSplitLane"
TrackGeometry.DEFAULT_LAYOUT = DEFAULT_LAYOUT

function TrackGeometry.getDefaultLayout(): BoardLayoutId
	return DEFAULT_LAYOUT
end

function TrackGeometry.normalizeLayout(layout: string?): BoardLayoutId
	if layout == "SoloSingleGrid" then
		return "SoloSingleGrid" :: BoardLayoutId
	end
	return "CoopSplitLane" :: BoardLayoutId
end

TrackGeometry.TILE_SIZE = 4.0
TrackGeometry.TILE_GAP = 0.5
TrackGeometry.TILE_STEP = TrackGeometry.TILE_SIZE + TrackGeometry.TILE_GAP
TrackGeometry.GRID_Y = 0.5
TrackGeometry.GRID_ROW_START_Z = 6.5

TrackGeometry.TRACK_Y = 0.25
TrackGeometry.TRACK_WIDTH = 5.0
TrackGeometry.TRACK_HALF_X = 18.0
TrackGeometry.TRACK_HALF_Z = 22.0
TrackGeometry.CORNER_RADIUS = 5.0

local CORNER_RADIUS = TrackGeometry.CORNER_RADIUS
local ARC_LEN = (math.pi * 0.5) * CORNER_RADIUS

-- SoloSingleGrid (Mothership Breach): one 6x3 pad centered at (0, GRID_Y, 0) inside a tightened oval.
local SOLO_HALF_X = 18.0
local SOLO_HALF_Z = 11.25
local SOLO_STRAIGHT_HALF_X = SOLO_HALF_X - CORNER_RADIUS
local SOLO_STRAIGHT_HALF_Z = SOLO_HALF_Z - CORNER_RADIUS
local SOLO_TOP_LEN = SOLO_STRAIGHT_HALF_X * 2
local SOLO_SIDE_LEN = SOLO_STRAIGHT_HALF_Z * 2
local SOLO_LOOP_LENGTH = SOLO_TOP_LEN * 2 + SOLO_SIDE_LEN * 2 + ARC_LEN * 4

-- CoopSplitLane (2P World Defense): two mirrored 6x3 pads separated by a shared center lane at z = 0.
local COOP_GRID_ROW_START_Z = 6.5
local COOP_HALF_X = 18.0
local COOP_HALF_Z = 22.0
local COOP_STRAIGHT_HALF_X = COOP_HALF_X - CORNER_RADIUS
local COOP_SZ_LOW = CORNER_RADIUS
local COOP_SZ_HIGH = COOP_HALF_Z - CORNER_RADIUS
local COOP_HORIZ_LEN = COOP_STRAIGHT_HALF_X * 2
local COOP_VERT_LEN = COOP_SZ_HIGH - COOP_SZ_LOW
local COOP_LOOP_LENGTH = COOP_HORIZ_LEN * 2 + COOP_VERT_LEN * 2 + ARC_LEN * 4

local LAYOUT_CONFIGS: { [BoardLayoutId]: BoardLayoutConfig } = {
	SoloSingleGrid = table.freeze({
		id = "SoloSingleGrid" :: BoardLayoutId,
		hasDormantGrid = false,
		hasCenterLane = false,
		gridRowStartZ = 0,
		trackHalfX = SOLO_HALF_X,
		trackHalfZ = SOLO_HALF_Z,
		cornerRadius = CORNER_RADIUS,
		loopLength = SOLO_LOOP_LENGTH,
	}),
	CoopSplitLane = table.freeze({
		id = "CoopSplitLane" :: BoardLayoutId,
		hasDormantGrid = true,
		hasCenterLane = true,
		gridRowStartZ = COOP_GRID_ROW_START_Z,
		trackHalfX = COOP_HALF_X,
		trackHalfZ = COOP_HALF_Z,
		cornerRadius = CORNER_RADIUS,
		loopLength = COOP_LOOP_LENGTH,
	}),
}
table.freeze(LAYOUT_CONFIGS)

local function resolveLayout(layout: BoardLayoutId?): BoardLayoutId
	if layout == "SoloSingleGrid" then
		return "SoloSingleGrid"
	end
	return "CoopSplitLane"
end

function TrackGeometry.getLayoutConfig(layout: BoardLayoutId?): BoardLayoutConfig
	return LAYOUT_CONFIGS[resolveLayout(layout)]
end

function TrackGeometry.hasDormantGrid(layout: BoardLayoutId?): boolean
	return LAYOUT_CONFIGS[resolveLayout(layout)].hasDormantGrid
end

function TrackGeometry.getLoopLength(layout: BoardLayoutId?): number
	return LAYOUT_CONFIGS[resolveLayout(layout)].loopLength
end

local function sampleSoloOvalXZ(distance: number): (number, number)
	local d = distance % SOLO_LOOP_LENGTH
	if d < 0 then
		d += SOLO_LOOP_LENGTH
	end

	local r = CORNER_RADIUS
	local hx = SOLO_HALF_X
	local hz = SOLO_HALF_Z
	local sx = SOLO_STRAIGHT_HALF_X
	local sz = SOLO_STRAIGHT_HALF_Z

	if d < SOLO_TOP_LEN then
		return -sx + d, -hz
	end
	d -= SOLO_TOP_LEN

	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return sx + r * math.cos(a), -sz + r * math.sin(a)
	end
	d -= ARC_LEN

	if d < SOLO_SIDE_LEN then
		return hx, -sz + d
	end
	d -= SOLO_SIDE_LEN

	if d < ARC_LEN then
		local a = d / r
		return sx + r * math.cos(a), sz + r * math.sin(a)
	end
	d -= ARC_LEN

	if d < SOLO_TOP_LEN then
		return sx - d, hz
	end
	d -= SOLO_TOP_LEN

	if d < ARC_LEN then
		local a = math.pi * 0.5 + (d / r)
		return -sx + r * math.cos(a), sz + r * math.sin(a)
	end
	d -= ARC_LEN

	if d < SOLO_SIDE_LEN then
		return -hx, sz - d
	end
	d -= SOLO_SIDE_LEN

	local a = math.pi + (d / r)
	return -sx + r * math.cos(a), -sz + r * math.sin(a)
end

local function sampleSoloOvalXZYaw(distance: number): (number, number, number)
	local d = distance % SOLO_LOOP_LENGTH
	if d < 0 then
		d += SOLO_LOOP_LENGTH
	end

	local r = CORNER_RADIUS
	local hx = SOLO_HALF_X
	local hz = SOLO_HALF_Z
	local sx = SOLO_STRAIGHT_HALF_X
	local sz = SOLO_STRAIGHT_HALF_Z

	if d < SOLO_TOP_LEN then
		return -sx + d, -hz, math.atan2(1, 0)
	end
	d -= SOLO_TOP_LEN

	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return sx + r * math.cos(a), -sz + r * math.sin(a), math.atan2(-math.sin(a), math.cos(a))
	end
	d -= ARC_LEN

	if d < SOLO_SIDE_LEN then
		return hx, -sz + d, math.atan2(0, 1)
	end
	d -= SOLO_SIDE_LEN

	if d < ARC_LEN then
		local a = d / r
		return sx + r * math.cos(a), sz + r * math.sin(a), math.atan2(-math.sin(a), math.cos(a))
	end
	d -= ARC_LEN

	if d < SOLO_TOP_LEN then
		return sx - d, hz, math.atan2(-1, 0)
	end
	d -= SOLO_TOP_LEN

	if d < ARC_LEN then
		local a = math.pi * 0.5 + (d / r)
		return -sx + r * math.cos(a), sz + r * math.sin(a), math.atan2(-math.sin(a), math.cos(a))
	end
	d -= ARC_LEN

	if d < SOLO_SIDE_LEN then
		return -hx, sz - d, math.atan2(0, -1)
	end
	d -= SOLO_SIDE_LEN

	local a = math.pi + (d / r)
	return -sx + r * math.cos(a), -sz + r * math.sin(a), math.atan2(-math.sin(a), math.cos(a))
end

local function sampleCoopHalfLoopXZ(d: number, zSign: number): (number, number)
	local r = CORNER_RADIUS
	local hx = COOP_HALF_X
	local hz = COOP_HALF_Z
	local sx = COOP_STRAIGHT_HALF_X

	-- 1. Left straight toward middle (Active: bottom-left -> middle; Dormant: top-left -> middle)
	if d < COOP_VERT_LEN then
		return -hx, (COOP_SZ_HIGH - d) * zSign
	end
	d -= COOP_VERT_LEN

	-- 2. Center-left arc into shared middle corridor
	if d < ARC_LEN then
		local a = math.pi + (d / r)
		return -sx + r * math.cos(a), (COOP_SZ_LOW + r * math.sin(a)) * zSign
	end
	d -= ARC_LEN

	-- 3. Shared middle straight (-sx -> +sx, z = 0)
	if d < COOP_HORIZ_LEN then
		return -sx + d, 0
	end
	d -= COOP_HORIZ_LEN

	-- 4. Center-right arc out of middle
	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return sx + r * math.cos(a), (COOP_SZ_LOW + r * math.sin(a)) * zSign
	end
	d -= ARC_LEN

	-- 5. Right straight toward outer corner
	if d < COOP_VERT_LEN then
		return hx, (COOP_SZ_LOW + d) * zSign
	end
	d -= COOP_VERT_LEN

	-- 6. Outer-right arc
	if d < ARC_LEN then
		local a = d / r
		return sx + r * math.cos(a), (COOP_SZ_HIGH + r * math.sin(a)) * zSign
	end
	d -= ARC_LEN

	-- 7. Outer straight (+sx -> -sx, z = +-hz)
	if d < COOP_HORIZ_LEN then
		return sx - d, hz * zSign
	end
	d -= COOP_HORIZ_LEN

	-- 8. Outer-left arc back to left-corner spawn
	local a = math.pi * 0.5 + (d / r)
	return -sx + r * math.cos(a), (COOP_SZ_HIGH + r * math.sin(a)) * zSign
end

local function sampleCoopHalfLoopXZYaw(d: number, zSign: number): (number, number, number)
	local r = CORNER_RADIUS
	local hx = COOP_HALF_X
	local hz = COOP_HALF_Z
	local sx = COOP_STRAIGHT_HALF_X

	-- 1. Left straight toward middle
	if d < COOP_VERT_LEN then
		return -hx, (COOP_SZ_HIGH - d) * zSign, math.atan2(0, -zSign)
	end
	d -= COOP_VERT_LEN

	-- 2. Center-left arc into shared middle corridor
	if d < ARC_LEN then
		local a = math.pi + (d / r)
		return -sx + r * math.cos(a),
			(COOP_SZ_LOW + r * math.sin(a)) * zSign,
			math.atan2(-math.sin(a), math.cos(a) * zSign)
	end
	d -= ARC_LEN

	-- 3. Shared middle straight (-sx -> +sx, z = 0)
	if d < COOP_HORIZ_LEN then
		return -sx + d, 0, math.atan2(1, 0)
	end
	d -= COOP_HORIZ_LEN

	-- 4. Center-right arc out of middle
	if d < ARC_LEN then
		local a = -math.pi * 0.5 + (d / r)
		return sx + r * math.cos(a),
			(COOP_SZ_LOW + r * math.sin(a)) * zSign,
			math.atan2(-math.sin(a), math.cos(a) * zSign)
	end
	d -= ARC_LEN

	-- 5. Right straight toward outer corner
	if d < COOP_VERT_LEN then
		return hx, (COOP_SZ_LOW + d) * zSign, math.atan2(0, zSign)
	end
	d -= COOP_VERT_LEN

	-- 6. Outer-right arc
	if d < ARC_LEN then
		local a = d / r
		return sx + r * math.cos(a),
			(COOP_SZ_HIGH + r * math.sin(a)) * zSign,
			math.atan2(-math.sin(a), math.cos(a) * zSign)
	end
	d -= ARC_LEN

	-- 7. Outer straight (+sx -> -sx, z = +-hz)
	if d < COOP_HORIZ_LEN then
		return sx - d, hz * zSign, math.atan2(-1, 0)
	end
	d -= COOP_HORIZ_LEN

	-- 8. Outer-left arc back to left-corner spawn
	local a = math.pi * 0.5 + (d / r)
	return -sx + r * math.cos(a),
		(COOP_SZ_HIGH + r * math.sin(a)) * zSign,
		math.atan2(-math.sin(a), math.cos(a) * zSign)
end

local function sampleCoopSplitLaneXZ(distance: number, boardSide: BoardSide?): (number, number)
	local d = distance % COOP_LOOP_LENGTH
	if d < 0 then
		d += COOP_LOOP_LENGTH
	end
	local zSign = if boardSide == "Dormant" then -1 else 1
	return sampleCoopHalfLoopXZ(d, zSign)
end

local function sampleCoopSplitLaneXZYaw(
	distance: number,
	boardSide: BoardSide?
): (number, number, number)
	local d = distance % COOP_LOOP_LENGTH
	if d < 0 then
		d += COOP_LOOP_LENGTH
	end
	local zSign = if boardSide == "Dormant" then -1 else 1
	return sampleCoopHalfLoopXZYaw(d, zSign)
end

function TrackGeometry.sampleTrackXZ(
	distance: number,
	layout: BoardLayoutId?,
	boardSide: BoardSide?
): (number, number)
	if resolveLayout(layout) == "SoloSingleGrid" then
		return sampleSoloOvalXZ(distance)
	end
	return sampleCoopSplitLaneXZ(distance, boardSide)
end

function TrackGeometry.sampleTrackXZYaw(
	distance: number,
	layout: BoardLayoutId?,
	boardSide: BoardSide?
): (number, number, number)
	if resolveLayout(layout) == "SoloSingleGrid" then
		return sampleSoloOvalXZYaw(distance)
	end
	return sampleCoopSplitLaneXZYaw(distance, boardSide)
end

function TrackGeometry.sampleTrackPosition(
	distance: number,
	layout: BoardLayoutId?,
	boardSide: BoardSide?
): TrackSample
	local x, z, yaw = TrackGeometry.sampleTrackXZYaw(distance, layout, boardSide)
	return {
		x = x,
		y = TrackGeometry.TRACK_Y,
		z = z,
		yaw = yaw,
	}
end

local function computeTileCoords(
	boardSide: BoardSide,
	tileIdx: number,
	layout: BoardLayoutId?
): (number, number, number, number)
	local cols = GameConfig.GRID_COLS
	local rows = GameConfig.GRID_ROWS
	local clamped = math.clamp(math.floor(tileIdx), 1, GameConfig.GRID_SIZE)
	local zeroIdx = clamped - 1
	local col = (zeroIdx % cols) + 1
	local row = math.floor(zeroIdx / cols) + 1

	local x = (col - (cols + 1) * 0.5) * TrackGeometry.TILE_STEP
	local resolved = resolveLayout(layout)
	if resolved == "SoloSingleGrid" then
		local z = (row - (rows + 1) * 0.5) * TrackGeometry.TILE_STEP
		return x, z, col, row
	end

	local zMag = COOP_GRID_ROW_START_Z + (row - 1) * TrackGeometry.TILE_STEP
	local z = if boardSide == "Active" then zMag else -zMag
	return x, z, col, row
end

function TrackGeometry.getTileXZ(
	boardSide: BoardSide,
	tileIdx: number,
	layout: BoardLayoutId?
): (number, number)
	local x, z = computeTileCoords(boardSide, tileIdx, layout)
	return x, z
end

function TrackGeometry.getTilePosition(
	boardSide: BoardSide,
	tileIdx: number,
	layout: BoardLayoutId?
): GridPoint
	local x, z, col, row = computeTileCoords(boardSide, tileIdx, layout)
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
