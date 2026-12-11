--!strict
-- Pure internal match utilities shared across MatchLogic, CombatLogic, ChapterLogic, and AvatarClassLogic.

local GameConfig = require("../GameConfig")
local MatchTypes = require("../MatchTypes")

type RngFn = MatchTypes.RngFn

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

return table.freeze(MatchUtil)
