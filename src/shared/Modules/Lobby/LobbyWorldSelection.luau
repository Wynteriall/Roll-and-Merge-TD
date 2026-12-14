--!strict

local Layout = require("../LobbyLayoutConfig")

local LobbyWorldSelection = {}
LobbyWorldSelection.ROOT_NAME = "SkyCarrierLobby"

local function uniqueChild(parent: Instance, name: string): Instance?
	local match: Instance? = nil
	for _, child in ipairs(parent:GetChildren()) do
		if child.Name == name then
			assert(
				match == nil,
				"Rename the duplicate " .. child:GetFullName() .. " before starting HQ"
			)
			match = child
		end
	end
	return match
end

local function checkGroup(group: Instance): ()
	assert(
		group:IsA("Folder") or group:IsA("Model"),
		group:GetFullName() .. " must be a Folder or Model"
	)
end

local function requireGroup(parent: Instance, name: string): Instance
	local group = uniqueChild(parent, name)
	assert(group, "Restore missing " .. parent:GetFullName() .. "." .. name)
	checkGroup(group)
	assert(
		group:FindFirstChildWhichIsA("BasePart", true),
		"Restore geometry in " .. group:GetFullName()
	)
	return group
end

-- A name collision is never permission to generate. Only the exact instance created
-- by this running service may be replaced, and only after checking for duplicates.
function LobbyWorldSelection.findSaved(world: Instance, generated: Folder?): Instance?
	local root = uniqueChild(world, LobbyWorldSelection.ROOT_NAME)
	if root == nil or root == generated then
		return nil
	end
	checkGroup(root)

	local modules = requireGroup(root, "Modules")
	for _, spec in ipairs(Layout.MODULES) do
		requireGroup(modules, spec.id)
	end
	local decks = requireGroup(root, "DeckTiers")
	for _, slab in ipairs(Layout.DECK_SLABS) do
		local part = uniqueChild(decks, slab.id)
		assert(
			part and part:IsA("BasePart"),
			"Restore deck slab " .. decks:GetFullName() .. "." .. slab.id
		)
	end
	for _, name in ipairs({ "Stairs", "Railings", "HoverThrusters", "ArrivalFraming" }) do
		requireGroup(root, name)
	end

	local spawnCount = 0
	for _, item in ipairs(root:GetDescendants()) do
		if item.Name == "HQSpawnLocation" or item:IsA("SpawnLocation") then
			assert(
				item:IsA("SpawnLocation") and item.Name == "HQSpawnLocation" and item.Enabled,
				"Expected an enabled HQSpawnLocation at " .. item:GetFullName()
			)
			spawnCount += 1
		end
	end
	assert(spawnCount == 1, "Restore exactly one HQSpawnLocation in " .. root:GetFullName())
	return root
end

return table.freeze(LobbyWorldSelection)
