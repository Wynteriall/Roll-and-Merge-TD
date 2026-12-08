--!strict
-- Thin UI helpers: bridges ClientMatchView into shared MatchLogic queries,
-- provides reactive story control unwrapping (UI Labs + UiStoryMounter), and mock story data.

local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView
type MatchReadView = MatchTypes.MatchReadView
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

function HudHelpers.asReadView(view: ClientMatchView): MatchReadView
	return view :: any
end

function HudHelpers.summarizeBoard(view: ClientMatchView): BoardSummary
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

local function makeMockUnits(count: number): { MatchTypes.UnitInstanceState }
	local list: { MatchTypes.UnitInstanceState } = {}
	for i = 1, count do
		list[i] = { attackCooldown = 0, energy = 0, shotCount = 0, level = 1 }
	end
	return list
end

function HudHelpers.createMockView(): ClientMatchView
	return {
		synced = true,
		status = "Active",
		endReason = "None",
		wave = 12,
		maxWaves = GameConfig.MAX_WAVES,
		chapter = 2,
		upcomingBossArchetype = "Blitz",
		upcomingBossWave = 20,
		bossTimerRemaining = 0,
		bossTimerMax = 0,
		draftActive = false,
		draftRemainingSeconds = 0,
		draftChoices = {},
		bountyTier = 2,
		bountyActive = false,
		bountyCooldown = 0,
		bountyTimerRemaining = 0,
		missionsCompletedMask = 2,
		missionTotalCount = #GameConfig.IN_MATCH_MISSIONS,
		avatarClassId = "Tactician",
		avatarTileIndex = GameConfig.AVATAR_DEFAULT_TILE,
		avatarSkillCooldown = 0,
		avatarSkillCooldownMax = GameConfig.AVATAR_SKILL_COOLDOWN,
		elapsedSeconds = 185,
		nextWaveCountdown = 6.4,
		overflowCountdown = 0,
		gold = 145,
		dice = 32,
		diceGeneratorProgress = 0.65,
		upgrades = {
			DiceGenerator = 2,
			SummonOdds = 3,
			BaseDamage = 2,
			HighTierDamage = 1,
		},
		aliveMobs = 18,
		mobCap = GameConfig.MOB_CAP,
		boardUnits = 7,
		boardUnitCap = GameConfig.BOARD_UNIT_CAP,
		tiles = {
			[1] = {
				unitId = "C1_Trooper",
				count = 3,
				units = makeMockUnits(3),
				leadEnergyRatio = 0.72,
			},
			[2] = {
				unitId = "C2_Marksman",
				count = 1,
				units = makeMockUnits(1),
				leadEnergyRatio = 0,
			},
			[3] = {
				unitId = "C5_Relay",
				count = 2,
				units = makeMockUnits(2),
				leadEnergyRatio = 0.45,
			},
			[8] = {
				unitId = "C6_Coolant",
				count = 1,
				units = makeMockUnits(1),
				leadEnergyRatio = 0.85,
			},
		},
	}
end

return HudHelpers
