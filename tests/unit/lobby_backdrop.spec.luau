--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local frktest = require("../vendor/frktest/frktest")
local backdrop = require("../../scripts/lobby/Backdrop")
local LobbyBackdrop = require("../../src/server/LobbyBackdrop")
local Layout = require("../../src/shared/Modules/LobbyLayoutConfig")
local check = frktest.assert.check

frktest.test.suite("Lobby backdrop export", function()
	frktest.test.case("refuses an empty celestial canvas or missing cirrus layer", function()
		local place = roblox.Instance.new("DataModel")
		backdrop.install(place, fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm"))
		local root = place.Workspace.SkyCarrierBackdrop
		for _, disc in { root.BrightMoon, root.SunsetSun } do
			local canvas = disc.BillboardGui
			local empty = roblox.Instance.new("BillboardGui")
			canvas.Parent = nil
			empty.Parent = disc
			check.is_false(pcall(backdrop.export, place))
			empty:Destroy()
			canvas.Parent = disc
		end
		for _, item in root.CloudSea:GetChildren() do
			if item.Name == "Cirrus" then
				item:Destroy()
			end
		end
		check.is_false(pcall(backdrop.export, place))
	end)

	frktest.test.case(
		"rejects mixed runtime, preview helper, and Edit roots instead of exporting a partial sky",
		function()
			local place = roblox.Instance.new("DataModel")
			backdrop.install(place, fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm"))
			local runtime = roblox.Instance.new("Folder")
			runtime.Name = "SkyCarrierClientVisuals"
			runtime.Parent = place.Workspace
			check.is_false(pcall(backdrop.export, place))
			check.equal(#place.Workspace:GetChildren(), 2)
			runtime:Destroy()

			local helper = roblox.Instance.new("Folder")
			helper.Name = "SkyPreviewHelpers"
			helper.Parent = place.Workspace
			check.is_false(pcall(backdrop.export, place))
			check.is_false(pcall(LobbyBackdrop.stage, place))
		end
	)

	frktest.test.case(
		"fails loudly when authored backdrop is missing or Lighting already exists",
		function()
			local emptyPlace = roblox.Instance.new("DataModel")
			local okStage, errStage = pcall(LobbyBackdrop.stage, emptyPlace)
			check.is_false(okStage)
			check.is_true(
				tostring(errStage):find("SkyCarrierBackdrop", 1, true) ~= nil,
				tostring(errStage)
			)
			check.is_true(tostring(errStage):find("build-dev", 1, true) ~= nil, tostring(errStage))

			local withLighting = roblox.Instance.new("DataModel")
			withLighting:GetService("Lighting")
			local okInstall = pcall(
				backdrop.install,
				withLighting,
				fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm")
			)
			check.is_false(okInstall)
		end
	)

	frktest.test.case(
		"reopens the saved scout, cloud bank and twilight and validates actual backdrop geometry",
		function()
			local place = roblox.Instance.new("DataModel")
			backdrop.install(place, fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm"))
			place.Lighting.ExposureCompensation = 0.17
			place.Workspace.SkyCarrierBackdrop.Horizon.Scout2.Scout.CFrame =
				roblox.CFrame.new(241, 102, -252)
			local rebuilt = roblox.Instance.new("DataModel")
			backdrop.install(rebuilt, backdrop.export(place))
			local reopened = roblox.deserializePlace(roblox.serializePlace(rebuilt))
			local root = reopened.Workspace.SkyCarrierBackdrop
			check.equal(
				root.Horizon.Scout1.Scout.CFrame.Position,
				roblox.Vector3.new(223, 94, -253)
			)
			check.equal(
				root.CloudSea.Cloud_01.PrimaryPart.CFrame.Position,
				roblox.Vector3.new(-256, -45, -230)
			)
			check.equal(root.CloudSea.Cloud_01:GetAttribute("DriftSpeed"), 0.85)
			check.is_true(math.abs(reopened.Lighting.ExposureCompensation - 0.17) < 0.001)
			check.equal(
				root.Horizon.Scout2.Scout.CFrame.Position,
				roblox.Vector3.new(241, 102, -252)
			)
			check.equal(reopened.Lighting.TimeOfDay, "18:27:00")
			check.is_true(math.abs(reopened.Lighting.Brightness - 2.3) < 0.001)
			check.equal(reopened.Lighting.Sky.StarCount, 5000)

			-- Validate actual exported backdrop geometry against shipped HQ spawn & footprint
			local ship =
				roblox.deserializeModel(fs.readFile("assets/exports/SkyCarrierLobby.rbxm"))[1]
			local spawnPos = (ship :: any).Modules.hq_spawn.HQSpawnLocation.CFrame.Position
			local keelPos = root.Mothership.CentralKeel.CFrame.Position
			check.is_true(keelPos.Z < -100 and keelPos.Y > 60)
			check.is_true(
				(keelPos - spawnPos).Magnitude <= 280,
				"Mothership too far from actual HQ spawn"
			)

			local sunPos = root.SunsetSun.CFrame.Position
			local moonPos = root.BrightMoon.CFrame.Position
			check.is_true(sunPos.X < 0 and sunPos.Y > 20 and sunPos.Z < -200)
			check.is_true(moonPos.X > 0 and moonPos.Y > 100 and moonPos.Z < -200)

			for i = 1, 18 do
				local bank = root.CloudSea:FindFirstChild(string.format("Cloud_%02d", i))
				check.not_nil(bank)
				check.is_true(bank.PrimaryPart.CFrame.Position.Y < -20)
				check.is_true(bank:GetAttribute("DriftSpeed") > 0)
			end
			for _, item in ipairs(root.Horizon:GetChildren()) do
				if item:IsA("Model") and item.PrimaryPart then
					local p = item.PrimaryPart.CFrame.Position
					local outsideFootprint = math.abs(p.X) > Layout.FOOTPRINT.maxX
						or math.abs(p.Z) > Layout.FOOTPRINT.maxZ
						or p.Y < -10
						or p.Y > 25
					check.is_true(
						outsideFootprint,
						"Horizon prop inside deck footprint: " .. item.Name
					)
				end
			end

			local count = 0
			for _, item in root:GetDescendants() do
				if item:IsA("BasePart") then
					count += 1
				end
			end
			check.equal(count, 217)
		end
	)
end)
