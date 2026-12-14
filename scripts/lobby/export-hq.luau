--!strict
-- Extract only the saved ship from the local Edit-mode place.
local fs = require("@lune/fs")
local args = require("@lune/process").args
local roblox = require("@lune/roblox")
local selection = require("../../src/server/LobbyWorldSelection")
local layout = require("../../src/shared/Modules/LobbyLayoutConfig")
local catalog = require("../../src/shared/Modules/LobbyInteractionCatalog")

local output = args[2]
assert(args[1] and output and output:match("%.rbxm$"), "Usage: export-hq saved.rbxl new.rbxm")
assert(not fs.isFile(output), "Choose a new export path. Keep the reviewed model intact.")
local place = roblox.deserializePlace(fs.readFile(args[1]))
local world = place:GetService("Workspace")
local ship = assert(selection.findSaved(world, layout), "No saved HQ")
selection.resolveInteractions(ship, layout, catalog)
assert(ship:IsA("Model") and ship:FindFirstChild("Hull"), "Expected the converted ship")
assert(not world:FindFirstChild("SkyCarrierClientVisuals"), "Export from Edit mode")

-- The pilot contains static geometry, its signs and the interaction anchors.
local allowed = {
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
for _, item in ship:GetDescendants() do
	assert(
		allowed[item.ClassName] and item.Archivable,
		"Unexpected HQ content " .. item:GetFullName()
	)
	if item:IsA("BasePart") then
		assert(item.Anchored, "Unanchored HQ part " .. item:GetFullName())
	end
end
fs.writeFile(output, roblox.serializeModel({ ship }))
print("Exported", output)
