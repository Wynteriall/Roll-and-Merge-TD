--!strict
-- Thin UI helpers: bridges ClientMatchView into shared MatchLogic queries,
-- provides reactive story control unwrapping (UI Labs + UiStoryMounter), and mock story data.

local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView
type MatchReadView = MatchTypes.MatchReadView

local HudHelpers = {}

function HudHelpers.asReadView(view: ClientMatchView): MatchReadView
	return view :: any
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
		wave = 4,
		nextWaveCountdown = 6.4,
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
		overflowCountdown = 0,
		boardUnitCount = 7,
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
