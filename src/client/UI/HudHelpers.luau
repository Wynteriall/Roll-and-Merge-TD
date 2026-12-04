--!strict
-- Thin UI helpers: bridges ClientMatchView into shared MatchLogic queries,
-- provides reactive story control unwrapping (UI Labs + UiStoryMounter), and mock story data.

local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView
type MatchReadView = MatchTypes.MatchReadView
type UnitId = MatchTypes.UnitId

export type MythicRecipeFlags = {
	hasLegendaryA: boolean,
	hasEpicA: boolean,
	hasCommonA: boolean,
	canCraft: boolean,
}

local HudHelpers = {}

function HudHelpers.asReadView(view: ClientMatchView): MatchReadView
	return view :: any
end

function HudHelpers.getMythicRecipeFlags(view: ClientMatchView): MythicRecipeFlags
	local readView = HudHelpers.asReadView(view)
	local status = MatchLogic.getMythicRecipeStatus(readView)
	return {
		hasLegendaryA = status["LegendaryA" :: UnitId] == true,
		hasEpicA = status["EpicA" :: UnitId] == true,
		hasCommonA = status["CommonA" :: UnitId] == true,
		canCraft = MatchLogic.canCraftMythic(readView),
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

function HudHelpers.createMockView(): ClientMatchView
	return {
		synced = true,
		status = "Active",
		wave = 4,
		nextWaveCountdown = 6.4,
		gold = 145,
		luckyStones = 32,
		stoneGeneratorProgress = 0.65,
		upgrades = {
			StoneGenerator = 2,
			SummonOdds = 3,
			BaseDamage = 2,
			HighTierDamage = 1,
		},
		aliveMobs = 18,
		mobCap = GameConfig.MOB_CAP,
		tiles = {
			[1] = { unitId = "CommonA", count = 3, attackCooldown = 0 },
			[2] = { unitId = "EpicA", count = 1, attackCooldown = 0 },
			[3] = { unitId = "LegendaryA", count = 1, attackCooldown = 0 },
			[8] = { unitId = "RareB", count = 2, attackCooldown = 0 },
		},
	}
end

return HudHelpers
