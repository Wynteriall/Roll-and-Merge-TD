--!strict

local roblox = require("@lune/roblox")
local frktest = require("../vendor/frktest/frktest")
local Layout = require("../../src/shared/Modules/LobbyLayoutConfig")
local LobbyWorldSelection = require("../../src/server/LobbyWorldSelection")

local test = frktest.test
local check = frktest.assert.check

local function child(parent, className, name)
	local instance = roblox.Instance.new(className)
	instance.Name = name
	instance.Parent = parent
	return instance
end

local function savedHQ(world)
	local root = child(world, "Folder", "SkyCarrierLobby")
	for _, group in ipairs({ "Railings", "HoverThrusters", "ArrivalFraming" }) do
		child(child(root, "Folder", group), "Part", "Trim")
	end
	local stairs = child(root, "Folder", "Stairs")
	for _, stair in ipairs(Layout.STAIRS) do
		child(child(stairs, "Folder", stair.id), "Part", "Step_01")
	end
	local decks = child(root, "Folder", "DeckTiers")
	for _, slab in ipairs(Layout.DECK_SLABS) do
		child(decks, "Part", slab.id)
	end
	local modules = child(root, "Folder", "Modules")
	for _, spec in ipairs(Layout.MODULES) do
		child(child(modules, "Model", spec.id), "Part", "Marker")
	end
	child(root.ArrivalFraming, "SpawnLocation", "HQSpawnLocation").Enabled = true
	return root
end

test.suite("Sky-Carrier world selection", function()
	test.case(
		"only permits rebuilding the exact runtime root and refuses mixed ownership",
		function()
			local world = roblox.Instance.new("Folder")
			local owned = savedHQ(world)
			check.equal(LobbyWorldSelection.findSaved(world, Layout, owned), nil)
			local saved = owned:Clone()
			saved.Parent = world
			local ok = pcall(LobbyWorldSelection.findSaved, world, Layout, owned)
			check.is_false(ok)
			check.equal(#world:GetChildren(), 2)
			owned.Parent = nil
			check.equal(LobbyWorldSelection.findSaved(world, Layout, owned), saved)
		end
	)

	local function expectRejection(world, message)
		local ok, problem = pcall(LobbyWorldSelection.findSaved, world, Layout)
		check.is_false(ok)
		check.is_true(string.find(tostring(problem), message, 1, true) ~= nil, tostring(problem))
	end

	test.case("selects the same marked HQ repeatedly", function()
		local world = roblox.Instance.new("Folder")
		local saved = savedHQ(world)
		local marker = saved.Modules.units.Marker
		check.equal(LobbyWorldSelection.findSaved(world, Layout), saved)
		check.equal(LobbyWorldSelection.findSaved(world, Layout), saved)
		check.equal(saved.Modules.units.Marker, marker)
		check.equal(#world:GetChildren(), 1)
	end)

	test.case("identifies a missing staircase when other routes remain", function()
		local world = roblox.Instance.new("Folder")
		local root = savedHQ(world)
		root.Stairs.GrandCentralStairs:Destroy()
		expectRejection(world, "GrandCentralStairs")
		check.equal(root.Stairs.BreachPierSouthStairs.Parent, root.Stairs)
	end)

	test.case("identifies missing or ambiguous HQ content and leaves the rest intact", function()
		for _, defect in ipairs({
			{
				expectedMessage = "Modules",
				mutate = function(root)
					root.Modules:Destroy()
				end,
			},
			{
				expectedMessage = "units",
				mutate = function(root)
					root.Modules.units:Destroy()
				end,
			},
			{
				expectedMessage = "units",
				mutate = function(root)
					child(root.Modules, "Folder", "units")
				end,
			},
			{
				expectedMessage = "shop",
				mutate = function(root)
					root.Modules.shop.Marker:Destroy()
				end,
			},
			{
				expectedMessage = "CoreMainDeck",
				mutate = function(root)
					root.DeckTiers.CoreMainDeck:Destroy()
				end,
			},
			{
				expectedMessage = "HQSpawnLocation",
				mutate = function(root)
					root.ArrivalFraming.HQSpawnLocation.Enabled = false
				end,
			},
			{
				expectedMessage = "HQSpawnLocation",
				mutate = function(root)
					child(root, "SpawnLocation", "HQSpawnLocation")
				end,
			},
		}) do
			local world = roblox.Instance.new("Folder")
			local root = savedHQ(world)
			defect.mutate(root)
			local count = #root:GetDescendants()
			expectRejection(world, defect.expectedMessage)
			check.equal(#root:GetDescendants(), count)
			check.equal(root.Parent, world)
		end
	end)

	test.case("rejects a name collision without replacing the object", function()
		local world = roblox.Instance.new("Folder")
		local part = child(world, "Part", "SkyCarrierLobby")
		expectRejection(world, "Folder or Model")
		check.equal(part.Parent, world)
	end)

	test.case("reports duplicate roots before inspecting or replacing either", function()
		local world = roblox.Instance.new("Folder")
		local first = child(world, "Folder", "SkyCarrierLobby")
		local second = child(world, "Model", "SkyCarrierLobby")
		expectRejection(world, "duplicate")
		check.equal(first.Parent, world)
		check.equal(second.Parent, world)
	end)

	test.case("allows generation when only unrelated scenery exists", function()
		local world = roblox.Instance.new("Folder")
		child(world, "Part", "Baseplate")
		child(world, "SpawnLocation", "SpawnLocation")
		check.equal(LobbyWorldSelection.findSaved(world, Layout), nil)
		check.equal(#world:GetChildren(), 2)
	end)
end)
