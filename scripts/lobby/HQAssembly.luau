--!strict
-- Reusable Lune module for exporting, installing, and validating the script-free SkyCarrierLobby model.

local roblox = require("@lune/roblox")
local selection = require("../../src/server/LobbyWorldSelection")
local layout = require("../../src/shared/Modules/LobbyLayoutConfig")
local catalog = require("../../src/shared/Modules/LobbyInteractionCatalog")

local HQAssembly = {}

local ALLOWED_CLASSES: { [string]: boolean } = {
	Folder = true,
	Model = true,
	Part = true,
	WedgePart = true,
	SpawnLocation = true,
	Decal = true,
	SurfaceGui = true,
	Frame = true,
	TextLabel = true,
	ProximityPrompt = true,
}

local function assertEditModeWorld(place: any): any
	local world = place:GetService("Workspace")
	assert(not world:FindFirstChild("SkyCarrierClientVisuals"), "Export from Edit mode")
	return world
end

local function validateShipContent(ship: Instance): ()
	assert(
		ship:IsA("Model")
			and ship.Name == layout.SERVER_FOLDER_NAME
			and ship:FindFirstChild("Hull") ~= nil,
		"Expected the converted ship Model with Hull"
	)
	for _, item in ship:GetDescendants() do
		assert(
			ALLOWED_CLASSES[item.ClassName] == true and item.Archivable,
			"Unexpected HQ content " .. item:GetFullName()
		)
		if item:IsA("BasePart") then
			assert(item.Anchored, "Unanchored HQ part " .. item:GetFullName())
		end
	end
end

function HQAssembly.validateModelBytes(raw: string): Instance
	assert(type(raw) == "string" and #raw > 0, "HQ model bytes are empty")
	local ok, roots = pcall(roblox.deserializeModel, raw)
	assert(ok and type(roots) == "table", "Invalid HQ .rbxm model bytes")
	assert(#roots == 1, string.format("Expected exactly 1 root in HQ .rbxm, got %d", #roots))

	local root = roots[1]
	local staging = roblox.Instance.new("Folder")
	staging.Name = "__HQValidationStaging"
	root.Parent = staging

	local okCheck, errOrShip = pcall(function()
		local ship = assert(selection.findSaved(staging, layout), "Invalid HQ hierarchy in .rbxm")
		validateShipContent(ship)
		selection.resolveInteractions(ship, layout, catalog)
		return ship
	end)

	root.Parent = nil
	staging:Destroy()

	if not okCheck then
		error(errOrShip, 0)
	end
	return errOrShip
end

function HQAssembly.export(place: any): string
	local world = assertEditModeWorld(place)
	local ship = assert(selection.findSaved(world, layout), "No saved HQ")
	validateShipContent(ship)
	selection.resolveInteractions(ship, layout, catalog)
	return roblox.serializeModel({ ship })
end

function HQAssembly.validatePlace(place: any): (Instance, selection.Anchors)
	local world = assertEditModeWorld(place)
	local ship = assert(
		selection.findSaved(world, layout),
		"Built place is missing Workspace." .. layout.SERVER_FOLDER_NAME
	)
	validateShipContent(ship)
	local anchors = selection.resolveInteractions(ship, layout, catalog)
	return ship, anchors
end

function HQAssembly.install(place: any, raw: string): Instance
	local world = assertEditModeWorld(place)
	assert(
		not world:FindFirstChild(layout.SERVER_FOLDER_NAME),
		"Workspace already contains "
			.. layout.SERVER_FOLDER_NAME
			.. "; refusing to overwrite or duplicate"
	)

	local ship = HQAssembly.validateModelBytes(raw)
	ship.Parent = world

	local lighting = place:GetService("Lighting")
	pcall(function()
		(lighting :: any).PrioritizeLightingQuality = layout.LIGHTING.prioritizeLightingQuality
	end)

	HQAssembly.validatePlace(place)
	return ship
end

return HQAssembly
