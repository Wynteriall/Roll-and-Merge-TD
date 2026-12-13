--!strict
-- Thin UI helpers: board summary formatting, reactive story control unwrapping,
-- and mock settings factory for UI stories.

local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId

export type BoardSummary = {
	totalUnits: number,
	occupiedTiles: number,
	highestRarity: string,
	totalUpgradeLevels: number,
}

local RARITY_RANK: { [Rarity]: number } = {
	Common = 1,
	Rare = 2,
	Epic = 3,
	Legendary = 4,
	Champion = 5,
}

local HudHelpers = {}

function HudHelpers.summarizeBoard(view: MatchView): BoardSummary
	local totalUnits = 0
	local occupiedTiles = 0
	local bestRank = 0
	local highestRarity = "None"

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = view.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			occupiedTiles += 1
			totalUnits += tile.count
			local unitId: UnitId = tile.unitId
			local rarity: Rarity = GameConfig.getUnitDef(unitId).rarity
			local rank = RARITY_RANK[rarity] or 0
			if rank > bestRank then
				bestRank = rank
				highestRarity = rarity
			end
		end
	end

	local upg = view.upgrades
	local upgradesBought = (upg.DiceGenerator - 1)
		+ (upg.SummonOdds - 1)
		+ (upg.BaseDamage - 1)
		+ (upg.HighTierDamage - 1)

	return {
		totalUnits = totalUnits,
		occupiedTiles = occupiedTiles,
		highestRarity = highestRarity,
		totalUpgradeLevels = math.max(0, upgradesBought),
	}
end

function HudHelpers.readControl<T>(control: any, fallback: T): T
	if type(control) == "function" then
		local value = control()
		if value ~= nil then
			return value :: T
		end
		return fallback
	end
	if control ~= nil then
		return control :: T
	end
	return fallback
end

function HudHelpers.createMockSettings(): PlayerSettingsData
	return PlayerSettings.createDefault()
end

return HudHelpers
