--!strict

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local frktest = require("../vendor/frktest/frktest")
local Layout = require("../../src/shared/Modules/LobbyLayoutConfig")
local Catalog = require("../../src/shared/Modules/LobbyInteractionCatalog")
local LobbyWorldSelection = require("../../src/server/LobbyWorldSelection")

local test = frktest.test
local check = frktest.assert.check

local function exportedHQ()
	return roblox.deserializeModel(fs.readFile("assets/exports/SkyCarrierLobby.rbxm"))[1]
end

test.suite("Saved HQ interactions", function()
	test.case("only occupies the rotated bay at its new local bounds", function()
		local pad = exportedHQ().Modules.coop_2p.coop_2p_pod_1.LaunchTrigger_coop_2p_pod_1
		local old = pad.CFrame.Position
		pad.CFrame = roblox.CFrame.new(10, 3, 20) * roblox.CFrame.Angles(0, math.pi / 2, 0)
		pad.Size = roblox.Vector3.new(4, 6, 10)
		check.is_false(Catalog.containsPoint(pad.CFrame, pad.Size, old))
		check.is_true(Catalog.containsPoint(pad.CFrame, pad.Size, roblox.Vector3.new(14, 3, 20)))
		check.is_false(Catalog.containsPoint(pad.CFrame, pad.Size, roblox.Vector3.new(10, 3, 24)))
		check.is_false(Catalog.containsPoint(pad.CFrame, pad.Size, roblox.Vector3.new(10, 7, 20)))
	end)

	test.case("uses the moved and rotated arrival anchor, including its top surface", function()
		local ship = exportedHQ()
		local spawn = ship.Modules.hq_spawn.HQSpawnLocation
		spawn.CFrame = roblox.CFrame.new(15, 20, -30) * roblox.CFrame.Angles(0, math.pi / 2, 0)
		spawn.Size = roblox.Vector3.new(10, 2, 10)
		local anchors = LobbyWorldSelection.resolveInteractions(ship, Layout, Catalog)
		local frame = LobbyWorldSelection.arrivalFrame(anchors.spawn, 3)
		check.equal(frame.Position, roblox.Vector3.new(15, 24, -30))
		check.is_true(frame.LookVector.X < -0.99)
	end)

	test.case(
		"resolves the reviewed ship and every shortcut with multiple pieces per bay",
		function()
			local world = roblox.Instance.new("Folder")
			local ship = exportedHQ()
			ship.Parent = world
			local unrelated = ship.Modules.units:Clone()
			unrelated.Parent = world
			check.equal(LobbyWorldSelection.findSaved(world, Layout), ship)
			local anchors = LobbyWorldSelection.resolveInteractions(ship, Layout, Catalog)
			check.equal(#ship.Modules:GetChildren(), 15)
			check.equal(#Catalog.LAUNCH_PADS, 7)
			for _, pad in Catalog.LAUNCH_PADS do
				check.equal(anchors.pads[pad.padId].Parent.Name, pad.padId)
				check.is_true(#anchors.visuals[pad.padId] >= 1)
			end
			check.equal(#anchors.visuals.coop_4p_squad_a, 4)
			local count = 0
			for id, prompt in anchors.prompts do
				check.equal(prompt.Parent.Parent, ship.Modules[id])
				count += 1
			end
			check.equal(count, 10)
			for _, shortcut in Catalog.HUD_SHORTCUTS do
				check.not_nil(anchors.prompts[shortcut.stationId])
			end
		end
	)

	local function reject(label, expected, mutate)
		test.case("identifies " .. label .. " without substituting another object", function()
			local ship = exportedHQ()
			local modules = ship.Modules
			local bay = modules.mothership_breach.mothership_breach_main
			mutate(
				modules,
				bay,
				bay.LaunchTrigger_mothership_breach_main,
				modules.units.StationInteract_units.StationPrompt
			)
			local ok, message =
				pcall(LobbyWorldSelection.resolveInteractions, ship, Layout, Catalog)
			check.is_false(ok)
			check.is_true(tostring(message):find(expected, 1, true) ~= nil, tostring(message))
		end)
	end

	reject("a missing spawn", "HQSpawnLocation", function(modules)
		modules.hq_spawn.HQSpawnLocation:Destroy()
	end)
	reject("a duplicate spawn", "HQSpawnLocation", function(modules)
		modules.hq_spawn.HQSpawnLocation:Clone().Parent = modules.hq_spawn
	end)
	reject("an unanchored spawn", "HQSpawnLocation", function(modules)
		modules.hq_spawn.HQSpawnLocation.Anchored = false
	end)
	reject("an extra module", "unknown_module", function(modules)
		local extra = modules.shop:Clone()
		extra.Name = "unknown_module"
		extra.Parent = modules
	end)
	reject(
		"a missing trigger with orphaned rings",
		"mothership_breach_main",
		function(_, _, trigger)
			trigger:RemoveTag("LobbyLaunchPad")
		end
	)
	reject("a duplicate trigger", "mothership_breach_main", function(_, bay, trigger)
		trigger:Clone().Parent = bay
	end)
	reject("an unknown trigger", "lost_pad", function(_, _, trigger)
		trigger:SetAttribute("LaunchPadId", "lost_pad")
	end)
	reject("a missing prompt", "units", function(_, _, _, prompt)
		prompt:Destroy()
	end)
	reject("a duplicate prompt", "units", function(_, _, _, prompt)
		prompt:Clone().Parent = prompt.Parent
	end)
	reject("an unknown station", "lost_station", function(_, _, _, prompt)
		prompt:SetAttribute("StationId", "lost_station")
	end)
	reject("a prompt in the wrong module", "units", function(modules, _, _, prompt)
		prompt.Parent.Parent = modules.shop
	end)
	reject("an orphaned visual", "lost_ring", function(_, bay)
		bay.LaunchCoreRing:SetAttribute("LaunchPadId", "lost_ring")
	end)
	reject("one missing tag among several visuals", "LaunchCoreRing", function(_, bay)
		bay.LaunchCoreRing:RemoveTag("LobbyLaunchPadVisual")
	end)
	reject("a spare prompt anchor", "units", function(_, _, _, prompt)
		local extra = prompt.Parent:Clone()
		extra.StationPrompt:Destroy()
		extra.Parent = prompt.Parent.Parent
	end)
	reject("a visual assigned to another valid bay", "LaunchCoreRing", function(_, bay)
		bay.LaunchCoreRing:SetAttribute("LaunchPadId", "pvp_duel_1")
	end)
	reject("a damaged visual color", "LaunchCoreRing", function(_, bay)
		bay.LaunchCoreRing:SetAttribute("BaseColorHex", "broken")
	end)
end)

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
	local spawn = child(root.ArrivalFraming, "SpawnLocation", "HQSpawnLocation")
	spawn.Enabled = true
	spawn.Anchored = true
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
