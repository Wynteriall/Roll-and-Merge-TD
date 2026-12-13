--!strict
-- Thin UI helpers: board summary formatting, reactive story control unwrapping,
-- and mock settings factory for UI stories.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type Rarity = MatchTypes.Rarity
type TelemetryEntryView = MatchTypes.TelemetryEntryView
type TelemetryRoleTab = MatchTypes.TelemetryRoleTab
type TelemetrySourceId = MatchTypes.TelemetrySourceId
type UnitId = MatchTypes.UnitId

export type BoardSummary = {
	totalUnits: number,
	occupiedTiles: number,
	highestRarity: string,
	totalUpgradeLevels: number,
}

type TelemetryWindowId = MatchTypes.TelemetryWindowId
type TelemetryBoardScope = MatchTypes.TelemetryBoardScope

local RARITY_RANK: { [Rarity]: number } = {
	Common = 1,
	Rare = 2,
	Epic = 3,
	Legendary = 4,
	Champion = 5,
}

local HudHelpers = {}

function HudHelpers.createWindowSource(
	initial: TelemetryWindowId
): (TelemetryWindowId?) -> TelemetryWindowId
	return (Vide.source(initial) :: any) :: (TelemetryWindowId?) -> TelemetryWindowId
end

function HudHelpers.createRoleSource(
	initial: TelemetryRoleTab
): (TelemetryRoleTab?) -> TelemetryRoleTab
	return (Vide.source(initial) :: any) :: (TelemetryRoleTab?) -> TelemetryRoleTab
end

function HudHelpers.createScopeSource(
	initial: TelemetryBoardScope
): (TelemetryBoardScope?) -> TelemetryBoardScope
	return (Vide.source(initial) :: any) :: (TelemetryBoardScope?) -> TelemetryBoardScope
end

function HudHelpers.parseTelemetryWindow(
	raw: unknown,
	fallback: TelemetryWindowId
): TelemetryWindowId
	if raw == "CurrentWave" then
		return "CurrentWave"
	elseif raw == "CurrentBoss" then
		return "CurrentBoss"
	elseif raw == "FullMatch" then
		return "FullMatch"
	end
	return fallback
end

function HudHelpers.parseTelemetryScope(
	raw: unknown,
	fallback: TelemetryBoardScope
): TelemetryBoardScope
	if raw == "Mine" then
		return "Mine"
	elseif raw == "Teammate" then
		return "Teammate"
	elseif raw == "Combined" then
		return "Combined"
	end
	return fallback
end

function HudHelpers.formatCompactNumber(value: number): string
	if value >= 1_000_000 then
		return string.format("%.2fM", value / 1_000_000)
	elseif value >= 1_000 then
		return string.format("%.1fK", value / 1_000)
	end
	return tostring(math.floor(value + 0.5))
end

function HudHelpers.formatTelemetryRoleMetrics(
	entry: TelemetryEntryView,
	role: TelemetryRoleTab
): string
	if role == "BossShield" then
		return string.format(
			"%s (B:%s | S:%s)",
			HudHelpers.formatCompactNumber(entry.bossDamage + entry.shieldDamage),
			HudHelpers.formatCompactNumber(entry.bossDamage),
			HudHelpers.formatCompactNumber(entry.shieldDamage)
		)
	elseif role == "SupportControl" then
		return string.format(
			"%d EN | %.1fs | %d CC",
			math.floor(entry.energyGranted + 0.5),
			entry.auraUptimeSeconds + entry.debuffUptimeSeconds,
			entry.debuffHits
		)
	elseif role == "EconomyUtility" then
		return string.format(
			"+%dG | +%dD | %dK | %d Sk",
			entry.goldGenerated,
			entry.diceGenerated,
			entry.kills,
			entry.skillCasts
		)
	end
	return string.format(
		"%s (%s/s)",
		HudHelpers.formatCompactNumber(entry.totalDamage),
		HudHelpers.formatCompactNumber(entry.dps)
	)
end

function HudHelpers.formatTelemetryEntryValue(
	entry: TelemetryEntryView,
	role: TelemetryRoleTab,
	shareRatio: number
): string
	local metrics = HudHelpers.formatTelemetryRoleMetrics(entry, role)
	if role == "Damage" then
		local pct = math.floor(shareRatio * 100 + 0.5)
		return string.format("%s (%d%%)", metrics, pct)
	end
	return metrics
end

function HudHelpers.getTelemetrySourceAccent(
	sourceId: TelemetrySourceId,
	settingsData: PlayerSettingsData
): Color3
	local rarity: Rarity? = CombatTelemetry.getSourceRarity(sourceId)
	if rarity == nil then
		return Theme.Colors.Accent
	end
	local rgb = PlayerSettings.getRarityColor(rarity, settingsData.colorblindMode)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

function HudHelpers.formatTelemetrySourceLabel(
	sourceId: TelemetrySourceId,
	settingsData: PlayerSettingsData
): string
	local name = CombatTelemetry.getSourceDisplayName(sourceId)
	if not settingsData.shapeBadges then
		return name
	end
	local rarity: Rarity? = CombatTelemetry.getSourceRarity(sourceId)
	local tag = if rarity ~= nil then PlayerSettings.getRarityShapeTag(rarity) else "★"
	return string.format("%s %s", tag, name)
end

function HudHelpers.getMutedTextColor(settingsData: PlayerSettingsData): Color3
	return if settingsData.highContrastText
		then Theme.Colors.TextPrimary
		else Theme.Colors.TextSecondary
end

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
