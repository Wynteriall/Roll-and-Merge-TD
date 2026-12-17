--!strict
-- Preallocated client visual presets for the 8 core alien bug chassis and Jammer telegraphs.
-- Zero per-frame allocations during RenderStepped rendering.

local EnemyCatalog = require("@game/ReplicatedStorage/Shared/Modules/EnemyCatalog")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")

type CoreEnemyId = MatchTypes.CoreEnemyId

export type EnemyVisualPreset = {
	partShape: Enum.PartType,
	normalSize: Vector3,
	eliteSize: Vector3,
	bossSize: Vector3,
	normalAccentSize: Vector3,
	eliteAccentSize: Vector3,
	bossAccentSize: Vector3,
	normalAccentCFrame: CFrame,
	eliteAccentCFrame: CFrame,
	bossAccentCFrame: CFrame,
	normalShieldSize: Vector3,
	eliteShieldSize: Vector3,
	bossShieldSize: Vector3,
	normalCenterOffsetY: number,
	eliteCenterOffsetY: number,
	bossCenterOffsetY: number,
	bodyColor: Color3,
	accentColor: Color3,
}

local EnemyVisualConfig = {}

EnemyVisualConfig.TELEGRAPH_COLOR = Color3.fromRGB(192, 132, 252)
EnemyVisualConfig.SILENCE_COLOR = Color3.fromRGB(168, 85, 247)
EnemyVisualConfig.SLOW_COLOR = Color3.fromRGB(245, 158, 11)
EnemyVisualConfig.ELITE_TRIM_COLOR = Color3.fromRGB(250, 204, 21)

local ELITE_SCALE = 1.18
local BOSS_SCALE = 1.45

local PRESETS: { [CoreEnemyId]: EnemyVisualPreset } = {}
for i = 1, #EnemyCatalog.CORE_IDS do
	local id: CoreEnemyId = EnemyCatalog.CORE_IDS[i]
	local v = EnemyCatalog.get(id).visual
	local normalSize = Vector3.new(v.sizeX, v.sizeY, v.sizeZ)
	local eliteSize = normalSize * ELITE_SCALE
	local bossSize = normalSize * BOSS_SCALE
	local normalAccentSize =
		Vector3.new(v.sizeX * 0.6, math.max(0.35, v.sizeY * 0.42), v.sizeZ * 0.55)
	local maxDim = math.max(v.sizeX, v.sizeY, v.sizeZ)
	local normalShieldSize = Vector3.new(maxDim * 1.32, maxDim * 1.32, maxDim * 1.32)

	PRESETS[id] = table.freeze({
		partShape = if v.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block,
		normalSize = normalSize,
		eliteSize = eliteSize,
		bossSize = bossSize,
		normalAccentSize = normalAccentSize,
		eliteAccentSize = normalAccentSize * ELITE_SCALE,
		bossAccentSize = normalAccentSize * BOSS_SCALE,
		normalAccentCFrame = CFrame.new(0, v.sizeY * 0.52, -v.sizeZ * 0.05),
		eliteAccentCFrame = CFrame.new(
			0,
			v.sizeY * ELITE_SCALE * 0.52,
			-v.sizeZ * ELITE_SCALE * 0.05
		),
		bossAccentCFrame = CFrame.new(0, v.sizeY * BOSS_SCALE * 0.52, -v.sizeZ * BOSS_SCALE * 0.05),
		normalShieldSize = normalShieldSize,
		eliteShieldSize = normalShieldSize * ELITE_SCALE,
		bossShieldSize = normalShieldSize * BOSS_SCALE,
		normalCenterOffsetY = v.heightOffset + v.sizeY * 0.52,
		eliteCenterOffsetY = v.heightOffset + v.sizeY * ELITE_SCALE * 0.52,
		bossCenterOffsetY = v.heightOffset + v.sizeY * BOSS_SCALE * 0.52,
		bodyColor = Color3.fromRGB(v.bodyColor.r, v.bodyColor.g, v.bodyColor.b),
		accentColor = Color3.fromRGB(v.accentColor.r, v.accentColor.g, v.accentColor.b),
	})
end
table.freeze(PRESETS)

local DEFAULT_PRESET: EnemyVisualPreset = PRESETS["MOB_Drone" :: CoreEnemyId]

function EnemyVisualConfig.getPreset(archetype: CoreEnemyId): EnemyVisualPreset
	return PRESETS[archetype] or DEFAULT_PRESET
end

return table.freeze(EnemyVisualConfig)
