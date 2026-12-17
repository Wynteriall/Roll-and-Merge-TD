--!strict
local roblox = require("@lune/roblox")
local validation = require("../../src/server/LobbyBackdrop")
local Backdrop = {}

function Backdrop.validateModelBytes(raw: string): (Instance, Instance)
	assert(type(raw) == "string" and #raw > 0, "Backdrop model bytes are empty")
	local ok, roots = pcall(roblox.deserializeModel, raw)
	assert(ok and type(roots) == "table", "Invalid backdrop .rbxm model bytes")
	assert(#roots == 2, "Expected backdrop and Lighting together")
	local root, lighting = roots[1], roots[2]
	validation.check(root, lighting)
	return root, lighting
end

function Backdrop.validatePlace(place: any): (Instance, Instance)
	local workspace = place:GetService("Workspace")
	local storage = place:GetService("ReplicatedStorage")
	local root = assert(validation.findPreview(workspace, storage), "Missing Edit-mode backdrop")
	local lighting = place:FindFirstChildOfClass("Lighting")
	assert(lighting ~= nil, "Missing Lighting service in place")
	validation.check(root, lighting)
	return root, lighting
end

function Backdrop.export(place: any): string
	local root, lighting = Backdrop.validatePlace(place)
	return roblox.serializeModel({ root, lighting })
end

function Backdrop.install(place: any, raw: string): (Instance, Instance)
	local root, lighting = Backdrop.validateModelBytes(raw)
	local workspace = place:GetService("Workspace")
	assert(
		not validation.findPreview(workspace, place:GetService("ReplicatedStorage"))
			and not place:FindFirstChildOfClass("Lighting"),
		"Assemble into a fresh Rojo build without a sky or Lighting"
	)
	root.Parent = workspace
	lighting.Parent = place
	return Backdrop.validatePlace(place)
end

return Backdrop
