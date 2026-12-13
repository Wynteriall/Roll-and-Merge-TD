--!strict
-- Modular client-side 3D unit visual registry with asset-override seam.
-- Future Blender .glb/.fbx rigs drop in via registerModelOverride(unitId, builder)
-- with zero changes to combat simulation, networking, or UI.

local LobbyBuildKit = require("@game/ReplicatedStorage/Shared/Modules/Lobby/LobbyBuildKit")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local UnitCatalog = require("@game/ReplicatedStorage/Shared/Modules/UnitCatalog")

type UnitId = MatchTypes.UnitId
type UnitDefinition = MatchTypes.UnitDefinition

export type ModelBuilderFn = (
	unitId: UnitId,
	name: string,
	rootCf: CFrame,
	scale: number,
	parent: Instance
) -> ()

local UnitVisualRegistry = {}

local MODEL_SCALE = 0.42
local SCALE_BY_RARITY: { [MatchTypes.Rarity]: number } = table.freeze({
	Common = 0.42,
	Rare = 0.45,
	Epic = 0.48,
	Legendary = 0.56,
	Champion = 0.62,
})
local modelOverrides: { [UnitId]: ModelBuilderFn } = {}

local TRIANGLE_OFFSETS_BY_COUNT: { [number]: { Vector3 } } = {
	[1] = {
		Vector3.new(0, 0, 0),
	},
	[2] = {
		Vector3.new(-0.92, 0, 0.15),
		Vector3.new(0.92, 0, 0.15),
	},
	[3] = {
		Vector3.new(0, 0, -0.78),
		Vector3.new(-0.98, 0, 0.65),
		Vector3.new(0.98, 0, 0.65),
	},
}

local function toColor3(rgb: MatchTypes.RgbColor): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

function UnitVisualRegistry.getRarityScale(rarity: MatchTypes.Rarity): number
	return SCALE_BY_RARITY[rarity] or MODEL_SCALE
end

function UnitVisualRegistry.registerModelOverride(unitId: UnitId, builder: ModelBuilderFn): ()
	modelOverrides[unitId] = builder
end

function UnitVisualRegistry.clearModelOverride(unitId: UnitId): ()
	modelOverrides[unitId] = nil
end

function UnitVisualRegistry.getFormationOffsets(
	count: number,
	performanceMode: boolean
): { Vector3 }
	if performanceMode or count <= 1 then
		return TRIANGLE_OFFSETS_BY_COUNT[1]
	end
	local clamped = math.clamp(count, 1, 3)
	return TRIANGLE_OFFSETS_BY_COUNT[clamped] or TRIANGLE_OFFSETS_BY_COUNT[1]
end

local function buildDefaultFigure(
	def: UnitDefinition,
	name: string,
	rootCf: CFrame,
	scale: number,
	parent: Instance
): ()
	local primary = toColor3(def.color)
	local accent = toColor3(def.accentColor)
	local raw = def.poseStyle
	if raw == "sniper" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "sniper", parent)
	elseif raw == "broker" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "broker", parent)
	elseif raw == "tactician" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "tactician", parent)
	elseif raw == "shield" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "shield", parent)
	elseif raw == "duel" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "duel", parent)
	elseif raw == "breaker" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "breaker", parent)
	elseif raw == "hero" then
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "hero", parent)
	else
		LobbyBuildKit.buildBlockyFigure(name, rootCf, primary, accent, scale, "rifle", parent)
	end
end

function UnitVisualRegistry.buildTileUnits(
	unitId: UnitId,
	count: number,
	tileCenter: Vector3,
	performanceMode: boolean,
	isDragging: boolean,
	parent: Instance
): Folder
	local def = UnitCatalog.get(unitId)
	local folder = Instance.new("Folder")
	folder.Name = string.format("UnitRig_%s_x%d", unitId, count)

	local offsets = UnitVisualRegistry.getFormationOffsets(count, performanceMode)
	local overrideBuilder = modelOverrides[unitId]
	local baseScale = UnitVisualRegistry.getRarityScale(def.rarity)
	local rigScale = if performanceMode and count > 1 then baseScale * 1.1 else baseScale

	for i = 1, #offsets do
		local offset = offsets[i]
		-- Face toward the top/north track (-Z in arena local space; LobbyBuildKit faces local +Z so rotate 180 deg)
		local rootCf = CFrame.new(tileCenter + offset) * CFrame.Angles(0, math.pi, 0)
		local rigName = string.format("%s_%d", unitId, i)
		if overrideBuilder ~= nil then
			overrideBuilder(unitId, rigName, rootCf, rigScale, folder)
		else
			buildDefaultFigure(def, rigName, rootCf, rigScale, folder)
		end
	end

	if isDragging then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("BasePart") then
				child.Transparency = math.max(child.Transparency, 0.45)
			end
		end
	end

	folder.Parent = parent
	return folder
end

return UnitVisualRegistry
