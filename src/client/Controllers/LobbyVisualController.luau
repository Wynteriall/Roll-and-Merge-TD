--!strict
-- Client-local Sky-Carrier visuals (Mothership, Sunset Sun, Bright Moon, Cloud Sea),
-- Twilight Lighting, entry Spawn Photo framing, and PerfBudget benchmark station registration.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfBudget = require("@game/ReplicatedStorage/Shared/Devkit/PerfBudget")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")
local LobbyStationCatalog = require("@game/ReplicatedStorage/Shared/Modules/LobbyStationCatalog")
local LobbyWorldBuilder = require("@game/ReplicatedStorage/Shared/Modules/LobbyWorldBuilder")

type CloudDrifter = LobbyWorldBuilder.CloudDrifter

local LobbyVisualController = {}

local controllerTrove = Trove.new()
local initialized = false
local started = false
local visualsFolder: Folder? = nil
local cloudDrifters: { CloudDrifter } = {}
local driftElapsed = 0

local function registerBenchmarkStations(): ()
	for _, station in ipairs(LobbyLayoutConfig.BENCHMARK_STATIONS) do
		PerfBudget.registerStation({
			id = station.id,
			title = station.title,
			position = { x = station.position.x, y = station.position.y, z = station.position.z },
			lookTarget = {
				x = station.lookTarget.x,
				y = station.lookTarget.y,
				z = station.lookTarget.z,
			},
			sweepDeg = station.sweepDeg,
		})
	end
end

local function alignEntryCameraNorth(character: Model): ()
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart == nil or not rootPart:IsA("BasePart") then
		return
	end
	task.defer(function()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		camera.CameraType = Enum.CameraType.Custom
		local pos = rootPart.Position
		camera.CFrame = CFrame.lookAt(
			Vector3.new(pos.X, pos.Y + 4, pos.Z + 12),
			Vector3.new(pos.X, pos.Y + 6, pos.Z - 120)
		)
	end)
end

function LobbyVisualController.Init(_registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("LobbyVisualController")

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("LobbyVisualController", {
			getSummary = function()
				return {
					started = started,
					visualsExist = visualsFolder ~= nil and visualsFolder.Parent ~= nil,
					stationCount = #PerfBudget.BenchmarkStations,
				}
			end,
			getStationIds = function()
				local ids: { string } = {}
				for _, s in ipairs(PerfBudget.BenchmarkStations) do
					table.insert(ids, s.id)
				end
				return ids
			end,
		})
	end
end

function LobbyVisualController.Start(): ()
	if started then
		return
	end
	started = true

	LobbyWorldBuilder.applyTwilightLighting(Lighting)
	local built = LobbyWorldBuilder.buildClientVisuals(Workspace, controllerTrove)
	visualsFolder = built.root
	cloudDrifters = built.cloudDrifters
	driftElapsed = 0
	registerBenchmarkStations()

	local driftCfg = LobbyStationCatalog.CLOUD_DRIFT
	local wrapSpan = driftCfg.wrapHalfSpan * 2
	controllerTrove:Connect(
		RunService.Heartbeat,
		PerfMonitor.wrapDt("LobbyCloudDrift", function(dt: number)
			driftElapsed += dt
			for i = 1, #cloudDrifters do
				local d = cloudDrifters[i]
				local offsetX = (driftElapsed * driftCfg.speedX * d.speedMul) % wrapSpan
				local x = d.baseX + offsetX
				if x > driftCfg.wrapHalfSpan then
					x -= wrapSpan
				end
				local y = d.baseY
					+ math.sin(driftElapsed * driftCfg.bobSpeed + d.phase)
						* driftCfg.bobAmplitude
				d.part.CFrame = CFrame.new(x, y, d.baseZ)
			end
		end)
	)

	local localPlayer = Players.LocalPlayer
	if localPlayer ~= nil then
		controllerTrove:Connect(localPlayer.CharacterAdded, alignEntryCameraNorth)
		if localPlayer.Character ~= nil then
			alignEntryCameraNorth(localPlayer.Character)
		end
	end
end

function LobbyVisualController.Destroy(): ()
	controllerTrove:Clean()
	visualsFolder = nil
	cloudDrifters = {}
	driftElapsed = 0
	started = false
end

return LobbyVisualController
