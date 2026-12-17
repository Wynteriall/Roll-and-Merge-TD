--!strict
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local frktest = require("../vendor/frktest/frktest")
local backdrop = require("../../scripts/lobby/Backdrop")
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
		"rejects mixed runtime and Edit roots instead of exporting a partial sky",
		function()
			local place = roblox.Instance.new("DataModel")
			backdrop.install(place, fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm"))
			local runtime = roblox.Instance.new("Folder")
			runtime.Name = "SkyCarrierClientVisuals"
			runtime.Parent = place.Workspace
			check.is_false(pcall(backdrop.export, place))
			check.equal(#place.Workspace:GetChildren(), 2)
		end
	)

	frktest.test.case(
		"reopens the saved scout, cloud bank and twilight without the preview carrier",
		function()
			local place = roblox.Instance.new("DataModel")
			backdrop.install(place, fs.readFile("assets/exports/SkyCarrierBackdrop.rbxm"))
			local preview = roblox.Instance.new("Folder")
			preview.Name = "SkyPreviewHelpers"
			preview.Parent = place.Workspace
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
			check.is_true(reopened.Workspace:FindFirstChild("SkyPreviewHelpers") == nil)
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
