--!strict
-- Pure internal match utilities shared across MatchLogic, CombatLogic, ChapterLogic, and AvatarClassLogic.

local GameConfig = require("../GameConfig")
local MatchTypes = require("../MatchTypes")

type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TrackZoneState = MatchTypes.TrackZoneState

local MatchUtil = {}

function MatchUtil.sampleRandom01(rng: RngFn?): number
	local value = if rng ~= nil then rng() else math.random()
	if value < 0 then
		return 0
	end
	if value >= 1 then
		return 0.999999999
	end
	return value
end

function MatchUtil.isValidTileIndex(tileIdx: number): boolean
	return tileIdx >= 1 and tileIdx <= GameConfig.GRID_SIZE and math.floor(tileIdx) == tileIdx
end

function MatchUtil.getTileColRow(tileIdx: number): (number, number)
	local zeroIdx = tileIdx - 1
	local col = (zeroIdx % GameConfig.GRID_COLS) + 1
	local row = math.floor(zeroIdx / GameConfig.GRID_COLS) + 1
	return col, row
end

function MatchUtil.appendCappedTrackZone(state: MatchState, zone: TrackZoneState): ()
	if #state.trackZones >= GameConfig.MAX_TRACK_ZONES then
		local evictIdx = 1
		for i = 1, #state.trackZones do
			if state.trackZones[i].kind == zone.kind then
				evictIdx = i
				break
			end
		end
		table.remove(state.trackZones, evictIdx)
	end
	zone.id = state.nextZoneId
	state.nextZoneId += 1
	table.insert(state.trackZones, zone)
end

function MatchUtil.isFrontRowTile(tileIdx: number): boolean
	if not MatchUtil.isValidTileIndex(tileIdx) then
		return false
	end
	local _, row = MatchUtil.getTileColRow(tileIdx)
	return row == GameConfig.FRONT_ROW_INDEX
end

return table.freeze(MatchUtil)
