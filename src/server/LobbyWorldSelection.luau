--!strict

type Layout = typeof(require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig"))

local LobbyWorldSelection = {}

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
function LobbyWorldSelection.findSaved(
	world: Instance,
	layout: Layout,
	generated: Folder?
): Instance?
	local root = uniqueChild(world, layout.SERVER_FOLDER_NAME)
	if root == nil or root == generated then
		return nil
	end
	checkGroup(root)

	local modules = requireGroup(root, "Modules")
	for _, spec in ipairs(layout.MODULES) do
		requireGroup(modules, spec.id)
	end
	local stairs = requireGroup(root, "Stairs")
	for _, stair in ipairs(layout.STAIRS) do
		requireGroup(stairs, stair.id)
	end
	-- Legacy HQs have loose slabs. The Edit-mode ship groups them by elevation.
	local decks = requireGroup(root, "DeckTiers")
	local tiers: { [string]: Instance } = {}
	for _, group in decks:GetChildren() do
		local tier = group.Name
		if layout.TIERS[tier] ~= nil then
			assert(not tiers[tier], "Duplicate deck tier " .. tier)
			checkGroup(group)
			tiers[tier] = group
		end
	end
	local grouped = next(tiers) ~= nil
	if grouped then
		requireGroup(root, "Hull")
	end
	for _, slab in ipairs(layout.DECK_SLABS) do
		local parent = if grouped then tiers[slab.tier] else decks
		assert(parent, "Restore deck tier " .. slab.tier)
		local part = uniqueChild(parent, slab.id)
		assert(
			part and part:IsA("BasePart"),
			"Restore deck slab " .. parent:GetFullName() .. "." .. slab.id
		)
		if parent ~= decks then
			assert(not uniqueChild(decks, slab.id), "Remove duplicate loose slab " .. slab.id)
			for _, other in tiers do
				assert(
					other == parent or not uniqueChild(other, slab.id),
					"Duplicate slab " .. slab.id
				)
			end
		end
	end
	for _, name in ipairs({ "Railings", "HoverThrusters", "ArrivalFraming" }) do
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
