--!strict
-- Paste once in Studio's Edit command bar in a fresh local Rojo copy.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsEdit() and game.PlaceId == 0, "Use a local place in Edit mode")

local function requireEmptyWorld()
	for _, item in workspace:GetChildren() do
		assert(
			item:IsA("Camera") or item:IsA("Terrain"),
			"Keep " .. item:GetFullName() .. " intact. Convert in a fresh Rojo copy."
		)
	end
end

requireEmptyWorld()
local modules = game:GetService("ReplicatedStorage").Shared.Modules
local layout = require(modules.LobbyLayoutConfig)
local builder = require(modules.LobbyWorldBuilder)
local kit = require(modules.Lobby.LobbyBuildKit)
local catalog = require(modules.LobbyInteractionCatalog)
local selection = require(game:GetService("ServerScriptService").Server.LobbyWorldSelection)

local function model(parent: Instance, name: string): Model
	local group = Instance.new("Model")
	group.Name = name
	group.Parent = parent
	return group
end

-- Only rearrange the detached builder output. Keep each part and its descendants intact.
local staging = Instance.new("Folder")
local source = builder.buildServerWorld()
local function groupContents(folder: Instance, parent: Instance): Model
	local group = model(parent, folder.Name)
	for _, item in folder:GetChildren() do
		item.Parent = group
	end
	folder:Destroy()
	return group
end

local ship = groupContents(source, staging)
local function child(parent: Instance, name: string): Instance
	return assert(parent:FindFirstChild(name), "Missing " .. parent.Name .. "." .. name)
end

local function part(parent: Instance, name: string): BasePart
	local item = child(parent, name)
	assert(item:IsA("BasePart"), "Expected a part for " .. name)
	return item
end

local function moveParts(parent: Instance, destination: Model, prefix: string)
	for _, item in parent:GetChildren() do
		if item:IsA("BasePart") and item.Name:sub(1, #prefix) == prefix then
			item.Parent = destination
		end
	end
end

local decks = child(ship, "DeckTiers")
local stairs = child(ship, "Stairs")
local hull = model(ship, "Hull")
local levels = {
	base = model(decks, "base"),
	mid = model(decks, "mid"),
	top = model(decks, "top"),
}
local runways = { levels.base, levels.mid, levels.top }
for _, slab in layout.DECK_SLABS do
	part(decks, slab.id).Parent = levels[slab.tier]
	moveParts(decks, levels[slab.tier], slab.id .. "_Wear_")
end
for _, stair in layout.STAIRS do
	groupContents(child(stairs, stair.id), stairs)
	part(decks, stair.id .. "_LandingWear").Parent = levels[stair.toTier]
end
for _, item in decks:GetChildren() do
	if item:IsA("BasePart") then
		local tier = item.Name:match("^Runway_T(%d)")
		if tier then
			item.Parent = assert(runways[assert(tonumber(tier))])
		else
			assert(item.Name:find("Hull"), "Unclassified deck piece " .. item.Name)
			item.Parent = hull
		end
	end
end

local railings = child(ship, "Railings")
for _, rail in layout.RAILINGS do
	local group = model(railings, rail.id)
	moveParts(railings, group, rail.id .. "_")
	group.PrimaryPart = part(group, rail.id .. "_Collider")
end
local thrusters = child(ship, "HoverThrusters")
for _, pod in layout.HOVER_THRUSTERS do
	local group = model(thrusters, pod.id)
	moveParts(thrusters, group, pod.id .. "_")
	group.PrimaryPart = part(group, pod.id .. "_Pod")
end
local stations = child(ship, "Modules")
local byId: { [string]: Model } = {}
for _, spec in layout.MODULES do
	local station = groupContents(child(stations, spec.id), stations)
	station.WorldPivot = kit.getModuleCFrame(spec)
	byId[spec.id] = station
end
local arrival = groupContents(child(ship, "ArrivalFraming"), ship)
part(arrival, "HQSpawnLocation").Parent = byId.hq_spawn

-- A bay can move independently of its station. Include the solid deck, sign and trim.
local bayPieces: { [string]: { string } } = {
	coop_2p_pod_1 = { "POD1_" },
	coop_2p_pod_2 = { "POD2_" },
	coop_4p_squad_a = { "SQUADA_" },
	coop_4p_squad_b = { "SQUADB_" },
	pvp_duel_1 = { "QueuePad_1_" },
	pvp_duel_2 = { "QueuePad_2_" },
	mothership_breach_main = { "Launch", "CautionChevron_" },
}
for _, pad in catalog.LAUNCH_PADS do
	local station = byId[pad.moduleId]
	local trigger = part(station, "LaunchTrigger_" .. pad.padId)
	local group = model(station, pad.padId)
	trigger.Parent = group
	group.PrimaryPart = trigger
	local prefixes = assert(bayPieces[pad.padId], "Missing grouping rule for " .. pad.padId)
	for _, prefix in prefixes do
		moveParts(station, group, prefix)
	end
	assert(#group:GetChildren() > 1, "Missing pieces for " .. pad.padId)
end

selection.findSaved(staging, layout)
selection.resolveInteractions(ship, layout, catalog)
requireEmptyWorld()
ship.Parent = workspace
staging:Destroy()
game:GetService("Lighting").PrioritizeLightingQuality = layout.LIGHTING.prioritizeLightingQuality
local camera = workspace.CurrentCamera
if camera then
	camera.CFrame = CFrame.lookAt(Vector3.new(124, 153, 195), Vector3.new(0, 0, 0))
	camera.Focus = CFrame.new()
end
