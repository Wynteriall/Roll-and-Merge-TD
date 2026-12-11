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

return table.freeze(MatchUtil)
