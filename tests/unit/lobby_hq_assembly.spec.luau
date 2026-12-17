--!strict

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local frktest = require("../vendor/frktest/frktest")
local HQ = require("../../scripts/lobby/HQAssembly")
local WorldAuditCore = require("../../src/shared/Devkit/WorldAuditCore")
local Catalog = require("../../src/shared/Modules/LobbyInteractionCatalog")

local test = frktest.test
local check = frktest.assert.check

local function loadExportBytes(): string
	return fs.readFile("assets/exports/SkyCarrierLobby.rbxm")
end

local function loadShip(): Instance
	return roblox.deserializeModel(loadExportBytes())[1]
end

local function countMapKeys(tbl: { [any]: any }): number
	local n = 0
	for _ in tbl do
		n += 1
	end
	return n
end

test.suite("Lobby HQ assembly & export", function()
	test.case(
		"installs, round-trips through place serialization, validates catalog, and passes WorldAuditCore",
		function()
			local place = roblox.Instance.new("DataModel")
			local raw = loadExportBytes()

			local installed = HQ.install(place, raw)
			check.equal(installed.Name, "SkyCarrierLobby")
			check.equal(installed.Parent, place:GetService("Workspace"))

			local serializedPlace = roblox.serializePlace(place)
			local reopened = roblox.deserializePlace(serializedPlace)

			local ship, anchors = HQ.validatePlace(reopened)
			check.equal(ship.Name, "SkyCarrierLobby")
			check.equal(#ship.Modules:GetChildren(), 15)
			check.equal(countMapKeys(anchors.pads), #Catalog.LAUNCH_PADS)
			check.equal(countMapKeys(anchors.prompts), 10)
			check.is_true(anchors.spawn.Enabled and anchors.spawn.Anchored)
			check.equal(
				(ship :: any).Railings.Rail_T3_NorthLeft.Rail_T3_NorthLeft_Accent.Color:ToHex(),
				"ffa64d"
			)
			check.equal(
				(ship :: any).Railings.Rail_T3_NorthRight.Rail_T3_NorthRight_Accent.Color:ToHex(),
				"ffa64d"
			)

			local report = WorldAuditCore.runAudit(
				reopened:GetService("Workspace"),
				reopened:GetService("Lighting"),
				reopened:GetService("MaterialService")
			)
			check.equal(report.overallVerdict, "PASS")

			local reexported = HQ.export(reopened)
			local revalidated = HQ.validateModelBytes(reexported)
			check.equal(revalidated.Name, "SkyCarrierLobby")
		end
	)

	test.case("rejects empty or corrupt model bytes", function()
		check.is_false(pcall(HQ.validateModelBytes, ""))
		check.is_false(pcall(HQ.validateModelBytes, "not-valid-rbxm-bytes"))
	end)

	test.case("rejects duplicated roots inside a single .rbxm", function()
		local ship1 = loadShip()
		local ship2 = ship1:Clone()
		local dupBytes = roblox.serializeModel({ ship1, ship2 })
		local ok, err = pcall(HQ.validateModelBytes, dupBytes)
		check.is_false(ok)
		check.is_true(tostring(err):find("Expected exactly 1 root", 1, true) ~= nil, tostring(err))
	end)

	test.case("rejects script-bearing or PackageLink exports", function()
		for _, className in ipairs({ "Script", "LocalScript", "ModuleScript", "PackageLink" }) do
			local ship = loadShip()
			local bad = roblox.Instance.new(className)
			bad.Name = "Forbidden_" .. className
			bad.Parent = ship
			local bytes = roblox.serializeModel({ ship })
			local ok, err = pcall(HQ.validateModelBytes, bytes)
			check.is_false(ok)
			check.is_true(
				tostring(err):find("Unexpected HQ content", 1, true) ~= nil,
				tostring(err)
			)
		end
	end)

	test.case("rejects unanchored BaseParts inside ship export", function()
		local ship = loadShip()
		local target = ship.Railings.Rail_T3_NorthRight.Rail_T3_NorthRight_Accent
		target.Anchored = false
		local bytes = roblox.serializeModel({ ship })
		local ok, err = pcall(HQ.validateModelBytes, bytes)
		check.is_false(ok)
		check.is_true(tostring(err):find("Unanchored HQ part", 1, true) ~= nil, tostring(err))
	end)

	test.case(
		"rejects missing module, missing spawn, missing trigger, and unknown station ID",
		function()
			local cases: { { expected: string, mutate: (Instance) -> () } } = {
				{
					expected = "units",
					mutate = function(ship)
						(ship :: any).Modules.units:Destroy()
					end,
				},
				{
					expected = "HQSpawnLocation",
					mutate = function(ship)
						(ship :: any).Modules.hq_spawn.HQSpawnLocation:Destroy()
					end,
				},
				{
					expected = "mothership_breach_main",
					mutate = function(ship)
						(ship :: any).Modules.mothership_breach.mothership_breach_main.LaunchTrigger_mothership_breach_main:Destroy()
					end,
				},
				{
					expected = "unknown_station",
					mutate = function(ship)
						(ship :: any).Modules.units.StationInteract_units.StationPrompt:SetAttribute(
							"StationId",
							"unknown_station"
						)
					end,
				},
			}

			for _, caseDef in ipairs(cases) do
				local ship = loadShip()
				caseDef.mutate(ship)
				local bytes = roblox.serializeModel({ ship })
				local ok, err = pcall(HQ.validateModelBytes, bytes)
				check.is_false(ok)
				check.is_true(tostring(err):find(caseDef.expected, 1, true) ~= nil, tostring(err))
			end
		end
	)

	test.case(
		"refuses to overwrite or duplicate an existing SkyCarrierLobby in Workspace",
		function()
			local place = roblox.Instance.new("DataModel")
			local raw = loadExportBytes()
			local first = HQ.install(place, raw)
			local marker = roblox.Instance.new("StringValue")
			marker.Name = "DesignerMarker"
			marker.Parent = first

			local ok, err = pcall(HQ.install, place, raw)
			check.is_false(ok)
			check.is_true(tostring(err):find("already contains", 1, true) ~= nil, tostring(err))
			check.equal(first.Parent, place:GetService("Workspace"))
			check.not_nil(first:FindFirstChild("DesignerMarker"))
		end
	)

	test.case("rejects SkyCarrierClientVisuals on both export and install", function()
		local place = roblox.Instance.new("DataModel")
		local raw = loadExportBytes()
		HQ.install(place, raw)

		local clientVisuals = roblox.Instance.new("Folder")
		clientVisuals.Name = "SkyCarrierClientVisuals"
		clientVisuals.Parent = place:GetService("Workspace")

		local okExport, errExport = pcall(HQ.export, place)
		check.is_false(okExport)
		check.is_true(tostring(errExport):find("Edit mode", 1, true) ~= nil, tostring(errExport))

		local place2 = roblox.Instance.new("DataModel")
		local clientVisuals2 = roblox.Instance.new("Folder")
		clientVisuals2.Name = "SkyCarrierClientVisuals"
		clientVisuals2.Parent = place2:GetService("Workspace")

		local okInstall, errInstall = pcall(HQ.install, place2, raw)
		check.is_false(okInstall)
		check.is_true(tostring(errInstall):find("Edit mode", 1, true) ~= nil, tostring(errInstall))
	end)
end)
