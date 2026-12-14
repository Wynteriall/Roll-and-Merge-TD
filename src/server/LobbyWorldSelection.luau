--!strict

type Layout = typeof(require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig"))
type Catalog = typeof(require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog"))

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

local function deckTiers(decks: Instance, layout: Layout): { [string]: Instance }
	-- Legacy HQs have loose slabs. The Edit-mode ship groups them by elevation.
	local tiers: { [string]: Instance } = {}
	for _, group in decks:GetChildren() do
		local tier = group.Name
		if layout.TIERS[tier] ~= nil then
			assert(not tiers[tier], "Duplicate deck tier " .. tier)
			checkGroup(group)
			tiers[tier] = group
		end
	end
	return tiers
end

local function requireSpawn(root: Instance): SpawnLocation
	local spawn: SpawnLocation? = nil
	for _, item in root:GetDescendants() do
		if item.Name == "HQSpawnLocation" or item:IsA("SpawnLocation") then
			assert(
				item:IsA("SpawnLocation")
					and item.Name == "HQSpawnLocation"
					and item.Enabled
					and item.Anchored,
				"Expected an enabled, anchored HQSpawnLocation at " .. item:GetFullName()
			)
			assert(not spawn, "Duplicate HQSpawnLocation at " .. item:GetFullName())
			spawn = item
		end
	end
	return assert(spawn, "Restore HQSpawnLocation in " .. root:GetFullName())
end

function LobbyWorldSelection.arrivalFrame(spawn: SpawnLocation, clearance: number): CFrame
	return spawn.CFrame + spawn.CFrame.UpVector * (spawn.Size.Y / 2 + clearance)
end

export type Anchors = {
	spawn: SpawnLocation,
	pads: { [string]: BasePart },
	visuals: { [string]: { BasePart } },
	prompts: { [string]: ProximityPrompt },
}

function LobbyWorldSelection.resolveInteractions(
	root: Instance,
	layout: Layout,
	catalog: Catalog
): Anchors
	local anchors: Anchors = { spawn = requireSpawn(root), pads = {}, visuals = {}, prompts = {} }
	local modules = requireGroup(root, "Modules")
	local byId: { [string]: Instance } = {}
	local stationParts: { [string]: BasePart } = {}
	for _, module in modules:GetChildren() do
		assert(layout.getModuleById(module.Name), "Unknown module " .. module:GetFullName())
		assert(not byId[module.Name], "Duplicate module " .. module:GetFullName())
		byId[module.Name] = module
	end
	for _, spec in layout.MODULES do
		assert(byId[spec.id], "Missing module " .. spec.id)
	end
	-- Generated HQs still keep the spawn in ArrivalFraming and pads loose in each module.
	local grouped = next(deckTiers(requireGroup(root, "DeckTiers"), layout)) ~= nil
	if grouped then
		assert(anchors.spawn:IsDescendantOf(byId.hq_spawn), "Move HQSpawnLocation into hq_spawn")
	end
	for _, item in root:GetDescendants() do
		local trigger = item:HasTag(catalog.TAG_LAUNCH_PAD)
		local visual = item:HasTag(catalog.TAG_LAUNCH_PAD_VISUAL)
		if trigger or visual then
			local id = item:GetAttribute("LaunchPadId")
			local path = item:GetFullName()
			assert(
				item:IsA("BasePart") and item.Anchored and trigger ~= visual,
				"Invalid pad part " .. path
			)
			assert(type(id) == "string", "Missing LaunchPadId at " .. path)
			local spec =
				assert(catalog.getLaunchPad(id), "Unknown LaunchPadId " .. id .. " at " .. path)
			local module = byId[spec.moduleId]
			local bay = if grouped then uniqueChild(module, id) else module
			assert(
				bay and item:IsDescendantOf(bay),
				"Misplaced pad piece for " .. id .. " at " .. path
			)
			if trigger then
				assert(item:GetAttribute("ModuleId") == spec.moduleId, "Wrong ModuleId at " .. path)
				assert(not anchors.pads[id], "Duplicate launch trigger " .. id .. " at " .. path)
				anchors.pads[id] = item
			else
				local hex = item:GetAttribute("BaseColorHex")
				assert(
					type(hex) == "string" and hex:match("^#%x%x%x%x%x%x$"),
					"Invalid BaseColorHex at " .. path
				)
				local pieces = anchors.visuals[id] or {}
				table.insert(pieces, item)
				anchors.visuals[id] = pieces
			end
		elseif
			item:GetAttribute("LaunchPadId") ~= nil or item:GetAttribute("BaseColorHex") ~= nil
		then
			error("Missing launch tag at " .. item:GetFullName())
		elseif item:HasTag(catalog.TAG_STATION_PROMPT) then
			local id = item:GetAttribute("StationId")
			local path = item:GetFullName()
			assert(item:IsA("ProximityPrompt") and item.Enabled, "Invalid prompt " .. path)
			assert(type(id) == "string", "Missing StationId at " .. path)
			assert(catalog.getStationPrompt(id), "Unknown StationId " .. id .. " at " .. path)
			local part = item.Parent
			assert(
				part
					and part:IsA("BasePart")
					and part.Anchored
					and part:GetAttribute("StationId") == id
					and part:IsDescendantOf(byId[id]),
				"Wrong anchor for " .. id .. " at " .. path
			)
			assert(not anchors.prompts[id], "Duplicate prompt " .. id .. " at " .. path)
			anchors.prompts[id] = item
		elseif item:GetAttribute("StationId") ~= nil then
			local id = item:GetAttribute("StationId")
			assert(
				item:IsA("BasePart") and type(id) == "string" and catalog.getStationPrompt(id),
				"Invalid station anchor " .. tostring(id) .. " at " .. item:GetFullName()
			)
			assert(
				not stationParts[id],
				"Duplicate station anchor " .. id .. " at " .. item:GetFullName()
			)
			stationParts[id] = item
		end
	end
	for _, pad in catalog.LAUNCH_PADS do
		assert(anchors.pads[pad.padId], "Missing launch trigger for " .. pad.padId)
		assert(anchors.visuals[pad.padId], "Missing pad visuals for " .. pad.padId)
	end
	for id in catalog.STATION_PROMPTS do
		assert(anchors.prompts[id], "Missing station prompt for " .. id)
		assert(stationParts[id] == anchors.prompts[id].Parent, "Missing station anchor for " .. id)
	end
	for _, shortcut in catalog.HUD_SHORTCUTS do
		assert(
			anchors.prompts[shortcut.stationId],
			"Missing shortcut target " .. shortcut.stationId
		)
	end
	return anchors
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
	local decks = requireGroup(root, "DeckTiers")
	local tiers = deckTiers(decks, layout)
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

	requireSpawn(root)
	return root
end

return table.freeze(LobbyWorldSelection)
