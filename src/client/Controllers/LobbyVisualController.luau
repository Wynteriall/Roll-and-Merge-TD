--!strict
-- Client-local Sky-Carrier visuals (Mothership, Sunset Sun, Bright Moon, Cloud Sea),
-- Twilight Lighting, entry Spawn Photo framing, and PerfBudget benchmark station registration.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfBudget = require("@game/ReplicatedStorage/Shared/Devkit/PerfBudget")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")
local LobbyStationCatalog = require("@game/ReplicatedStorage/Shared/Modules/LobbyStationCatalog")
local LobbyWorldBuilder = require("@game/ReplicatedStorage/Shared/Modules/LobbyWorldBuilder")

local Twilight = require("../Twilight")
local SessionController = require("./SessionController")

type CloudDrifter = LobbyWorldBuilder.CloudDrifter

local LobbyVisualController = {}

local controllerTrove = Trove.new()
local initialized = false
local started = false
local visualsFolder: Folder? = nil
local cloudDrifters: { CloudDrifter } = {}
local driftElapsed = 0
local alignGen = 0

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

local function alignEntryCamera(character: Model): ()
	alignGen += 1
	local gen = alignGen
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart == nil or not rootPart:IsA("BasePart") or gen ~= alignGen then
		return
	end
	local function isStale(): boolean
		return gen ~= alignGen
			or character.Parent == nil
			or SessionController.sessionAtom().mode ~= "Lobby"
	end
	local function applyCamera(): ()
		if isStale() then
			return
		end
		local spawn = Players.LocalPlayer.RespawnLocation
		if spawn == nil then
			return
		end
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		camera.CameraType = Enum.CameraType.Custom
		local frame = spawn.CFrame
		local pos = frame.Position + frame.UpVector * (spawn.Size.Y / 2 + 3)
		camera.Focus = CFrame.new(pos)
		camera.CFrame = CFrame.lookAt(
			pos - frame.LookVector * 12 + Vector3.yAxis * 4,
			pos + frame.LookVector * 120 + Vector3.yAxis * 3
		)
	end
	-- Wait two PreRender frames so PlayerModule.CameraModule finishes frame-1 initialization.
	controllerTrove:Add(
		RunService.PreRender:Once(PerfMonitor.wrapNoArg("LobbyEntryCamera", function()
			if isStale() then
				return
			end
			controllerTrove:Add(
				RunService.PreRender:Once(PerfMonitor.wrapNoArg("LobbyEntryCamera", applyCamera))
			)
		end))
	)
	controllerTrove:Add(task.delay(0.3, function()
		if isStale() then
			return
		end
		local spawn = Players.LocalPlayer.RespawnLocation
		local camera = Workspace.CurrentCamera
		if
			spawn ~= nil
			and camera ~= nil
			and camera.CFrame.LookVector:Dot(spawn.CFrame.LookVector) < 0.7
		then
			controllerTrove:Add(
				RunService.PreRender:Once(PerfMonitor.wrapNoArg("LobbyEntryCamera", applyCamera))
			)
		end
	end))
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

local function mountBackdrop(): ()
	if ReplicatedStorage:GetAttribute("BackdropSource") == nil then
		ReplicatedStorage:GetAttributeChangedSignal("BackdropSource"):Wait()
	end
	local source = ReplicatedStorage:GetAttribute("BackdropSource")
	if source == "Authored" then
		local template = ReplicatedStorage:WaitForChild("SkyCarrierBackdrop")
		assert(template:IsA("Folder"), "Missing backdrop folder")
		local root = template:Clone()
		controllerTrove:Add(root)
		root.Name = LobbyWorldBuilder.CLIENT_FOLDER_NAME
		visualsFolder = root
		local clouds = assert(root:FindFirstChild("CloudSea"), "Incomplete sky template")
		for _, bank in clouds:GetChildren() do
			if bank:IsA("Model") then
				table.insert(cloudDrifters, {
					target = bank,
					origin = bank:GetPivot(),
					phase = bank:GetAttribute("DriftPhase"),
					speedMul = bank:GetAttribute("DriftSpeed"),
				})
			end
		end
	elseif source == "Generated" then
		local built = LobbyWorldBuilder.buildClientVisuals(Workspace, controllerTrove)
		visualsFolder = built.root
		cloudDrifters = built.cloudDrifters
	else
		warn("Lobby sky unavailable. Check the server backdrop validation.")
		return
	end
	driftElapsed = 0
	registerBenchmarkStations()

	local driftCfg = LobbyStationCatalog.CLOUD_DRIFT
	local wrapSpan = driftCfg.wrapHalfSpan * 2
	local nextDrift = 0
	controllerTrove:Connect(
		RunService.Heartbeat,
		PerfMonitor.wrapDt("LobbyCloudDrift", function(dt: number)
			if SessionController.sessionAtom().mode == "Match" then
				return
			end
			driftElapsed += dt
			if driftElapsed < nextDrift then
				return
			end
			nextDrift = driftElapsed + 1 / 20
			for i = 1, #cloudDrifters do
				local d = cloudDrifters[i]
				local offsetX = (driftElapsed * driftCfg.speedX * d.speedMul) % wrapSpan
				local limit = if math.abs(d.origin.X) < driftCfg.wrapHalfSpan
					then driftCfg.wrapHalfSpan
					else d.origin.X + driftCfg.wrapHalfSpan
				if d.origin.X + offsetX > limit then
					offsetX -= wrapSpan
				end
				local bob = (
					math.sin(driftElapsed * driftCfg.bobSpeed + d.phase) - math.sin(d.phase)
				) * driftCfg.bobAmplitude
				d.target:PivotTo(d.origin + Vector3.new(offsetX, bob, 0))
			end
		end)
	)

	-- Own both presets here so they can never borrow one another's effects.
	local lightingTrove = controllerTrove:Extend()
	local function applySessionMode(
		session: SessionController.ClientSessionView,
		prevSession: SessionController.ClientSessionView?
	): ()
		if prevSession and prevSession.mode == session.mode then
			return
		end
		lightingTrove:Clean()
		if session.mode == "Match" then
			lightingTrove:Add(Twilight.applyMatch())
			if visualsFolder ~= nil then
				visualsFolder.Parent = nil
			end
			return
		end

		if source == "Generated" then
			lightingTrove:Add(Twilight.applyGeneratedLobby())
		end
		if visualsFolder ~= nil and visualsFolder.Parent ~= Workspace then
			visualsFolder.Parent = Workspace
		end

		if prevSession ~= nil and prevSession.mode == "Match" then
			local player = Players.LocalPlayer
			if player ~= nil and player.Character ~= nil then
				alignEntryCamera(player.Character)
			end
		end
	end

	applySessionMode(SessionController.sessionAtom(), nil)
	controllerTrove:Add(Charm.subscribe(SessionController.sessionAtom, applySessionMode))

	local localPlayer = Players.LocalPlayer
	if localPlayer ~= nil then
		controllerTrove:Connect(localPlayer.CharacterAdded, function(character: Model)
			if SessionController.sessionAtom().mode == "Lobby" then
				alignEntryCamera(character)
			end
		end)
		if localPlayer.Character ~= nil and SessionController.sessionAtom().mode == "Lobby" then
			alignEntryCamera(localPlayer.Character)
		end
		controllerTrove:Connect(localPlayer:GetPropertyChangedSignal("RespawnLocation"), function()
			if
				localPlayer.RespawnLocation ~= nil
				and localPlayer.Character ~= nil
				and SessionController.sessionAtom().mode == "Lobby"
			then
				alignEntryCamera(localPlayer.Character)
			end
		end)
	end
end

function LobbyVisualController.Start(): ()
	if started then
		return
	end
	started = true
	-- Template replication must not stall other controllers. Clean cancels pending waits.
	controllerTrove:Add(task.defer(mountBackdrop))
end

function LobbyVisualController.Destroy(): ()
	controllerTrove:Clean()
	visualsFolder = nil
	cloudDrifters = {}
	driftElapsed = 0
	alignGen = 0
	started = false
end

return LobbyVisualController
