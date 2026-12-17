--!strict
local roblox = require("@lune/roblox")
local validation = require("../../src/server/LobbyBackdrop")
local Backdrop = {}

function Backdrop.export(place)
	local root = assert(
		validation.findPreview(place:GetService("Workspace"), place:GetService("ReplicatedStorage")),
		"Missing Edit-mode backdrop"
	)
	local lighting = place:GetService("Lighting")
	validation.check(root, lighting)
	return roblox.serializeModel({ root, lighting })
end

function Backdrop.install(place, raw)
	local roots = roblox.deserializeModel(raw)
	assert(#roots == 2, "Expected backdrop and Lighting together")
	local root, lighting = roots[1], roots[2]
	validation.check(root, lighting)
	local workspace = place:GetService("Workspace")
	assert(
		not validation.findPreview(workspace, place:GetService("ReplicatedStorage"))
			and not place:FindFirstChildOfClass("Lighting"),
		"Assemble into a fresh Rojo build without a sky or Lighting"
	)
	root.Parent = workspace
	lighting.Parent = place
end

return Backdrop
