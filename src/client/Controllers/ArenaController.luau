--!strict
-- Generates the 3D blockout oval track, active/dormant 6x3 grids, and fixed tactical camera.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local PerfUtil = require("@game/ReplicatedStorage/Shared/Devkit/PerfUtil")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local SessionController = require("./SessionController")

local ARENA_FOLDER_NAME = "RollAndMergeArena"
local ACTIVE_TILE_TAG = "ActiveGridTile"
local TRACK_SEGMENT_SAMPLES = 72

local ArenaController = {}

ArenaController.ACTIVE_TILE_TAG = ACTIVE_TILE_TAG

local controllerTrove = Trove.new()
local matchTrove = controllerTrove:Extend()
local started = false
local isMatchActive = false
local currentArenaOrigin = Vector3.zero

local function makeStaticPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	canQuery: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = canQuery
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	return part
end

local function buildArenaGeometry(arenaOrigin: Vector3): ()
	local existing = Workspace:FindFirstChild(ARENA_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = ARENA_FOLDER_NAME
	folder.Parent = Workspace
	matchTrove:Add(folder)

	-- Base arena floor slab (elevated slightly above Y=0 to avoid Z-fighting any default Baseplate)
	local floorWidth = (TrackGeometry.TRACK_HALF_X + TrackGeometry.TRACK_WIDTH) * 2 + 12
	local floorDepth = (TrackGeometry.TRACK_HALF_Z + TrackGeometry.TRACK_WIDTH) * 2 + 12
	local floorPart = makeStaticPart(
		"ArenaFloor",
		Vector3.new(floorWidth, 0.2, floorDepth),
		CFrame.new(arenaOrigin + Vector3.new(0, 0.15, 0)),
		Theme.Colors.Background,
		false
	)
	floorPart.Parent = folder

	-- Midline divider between Active and Dormant 6x3 grids
	local dividerWidth = GameConfig.GRID_COLS * TrackGeometry.TILE_STEP
	local divider = makeStaticPart(
		"MidlineDivider",
		Vector3.new(dividerWidth, 0.16, 0.4),
		CFrame.new(arenaOrigin + Vector3.new(0, 0.33, 0)),
		Theme.Colors.Border,
		false
	)
	divider.Parent = folder

	-- Oval track road segments sampled directly from TrackGeometry
	local trackFolder = Instance.new("Folder")
	trackFolder.Name = "OvalTrack"
	trackFolder.Parent = folder

	local loopLen = TrackGeometry.getLoopLength()
	local segStep = loopLen / TRACK_SEGMENT_SAMPLES
	local trackColor = Color3.fromRGB(40, 48, 64)
	for i = 0, TRACK_SEGMENT_SAMPLES - 1 do
		local d0 = i * segStep
		local d1 = (i + 1) * segStep
		local p0 = TrackGeometry.sampleTrackPosition(d0)
		local p1 = TrackGeometry.sampleTrackPosition(d1)
		local v0 = arenaOrigin + Vector3.new(p0.x, TrackGeometry.TRACK_Y + 0.1, p0.z)
		local v1 = arenaOrigin + Vector3.new(p1.x, TrackGeometry.TRACK_Y + 0.1, p1.z)
		local delta = v1 - v0
		local segLen = delta.Magnitude + 0.65
		local mid = (v0 + v1) * 0.5
		local cf = CFrame.lookAt(mid, v1)
		local segPart = makeStaticPart(
			string.format("TrackSeg_%02d", i + 1),
			Vector3.new(TrackGeometry.TRACK_WIDTH, 0.2, segLen),
			cf,
			trackColor,
			false
		)
		segPart.Parent = trackFolder
	end

	-- Active Solo 6x3 grid (raycastable, CollectionService tagged)
	local activeFolder = Instance.new("Folder")
	activeFolder.Name = "ActiveGrid"
	activeFolder.Parent = folder

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local pos = TrackGeometry.getTilePosition("Active", tileIdx)
		local isCheckerAlt = ((pos.col + pos.row) % 2) == 0
		local tileColor = if isCheckerAlt then Theme.Colors.Surface else Theme.Colors.SurfaceHover
		local tilePart = makeStaticPart(
			string.format("ActiveTile_%02d", tileIdx),
			Vector3.new(TrackGeometry.TILE_SIZE, 0.4, TrackGeometry.TILE_SIZE),
			CFrame.new(arenaOrigin + Vector3.new(pos.x, pos.y, pos.z)),
			tileColor,
			true
		)
		PerfUtil.setAttributeIfChanged(tilePart, "TileIndex", tileIdx)
		PerfUtil.setAttributeIfChanged(tilePart, "IsInteractable", true)
		CollectionService:AddTag(tilePart, ACTIVE_TILE_TAG)

		local outline = Instance.new("SelectionBox")
		outline.Name = "TileBorder"
		outline.Adornee = tilePart
		outline.LineThickness = 0.03
		outline.Color3 = Theme.Colors.Border
		outline.SurfaceTransparency = 1
		outline.Parent = tilePart

		tilePart.Parent = activeFolder
	end

	-- Dormant opposing 6x3 grid (co-op layout placeholder)
	local dormantFolder = Instance.new("Folder")
	dormantFolder.Name = "DormantGrid"
	dormantFolder.Parent = folder

	local dormantColorA = Color3.fromRGB(22, 26, 34)
	local dormantColorB = Color3.fromRGB(26, 31, 40)
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local pos = TrackGeometry.getTilePosition("Dormant", tileIdx)
		local isCheckerAlt = ((pos.col + pos.row) % 2) == 0
		local tileColor = if isCheckerAlt then dormantColorA else dormantColorB
		local tilePart = makeStaticPart(
			string.format("DormantTile_%02d", tileIdx),
			Vector3.new(TrackGeometry.TILE_SIZE, 0.3, TrackGeometry.TILE_SIZE),
			CFrame.new(arenaOrigin + Vector3.new(pos.x, pos.y - 0.05, pos.z)),
			tileColor,
			false
		)
		tilePart.Parent = dormantFolder
	end
end

local function computeTacticalCameraCFrame(viewportSize: Vector2, arenaOrigin: Vector3): CFrame
	local aspect = if viewportSize.Y > 0 then viewportSize.X / viewportSize.Y else 16 / 9
	-- Pull camera further back on narrower/portrait screens so both grids + oval track stay framed
	local zoomScale = if aspect < 1.35
		then math.clamp(1.35 / math.max(aspect, 0.5), 1.0, 1.85)
		else 1.0
	local eye = arenaOrigin + Vector3.new(0, 52 * zoomScale, 26 * zoomScale)
	local lookTarget = arenaOrigin + Vector3.new(0, 0, 1.5)
	return CFrame.lookAt(eye, lookTarget)
end

local function updateTacticalCamera(_dt: number): ()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if math.abs(camera.FieldOfView - 48) > 0.1 then
		camera.FieldOfView = 48
	end
	local targetCf = computeTacticalCameraCFrame(camera.ViewportSize, currentArenaOrigin)
	if (camera.CFrame.Position - targetCf.Position).Magnitude > 0.05 then
		camera.CFrame = targetCf
	end
end

local function suppressCharacterMovement(character: Model, arenaOrigin: Vector3): ()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.AutoRotate = false
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp ~= nil and hrp:IsA("BasePart") then
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(arenaOrigin + Vector3.new(0, -40, 0))
	end
end

local function setPlayerControlsEnabled(enabled: boolean): ()
	local localPlayer = Players.LocalPlayer
	if localPlayer == nil then
		return
	end
	local playerScripts = localPlayer:FindFirstChild("PlayerScripts")
		or localPlayer:WaitForChild("PlayerScripts", 5)
	if playerScripts == nil then
		return
	end
	local playerModule = playerScripts:FindFirstChild("PlayerModule")
	if playerModule ~= nil and playerModule:IsA("ModuleScript") then
		pcall(function()
			local loaded = (require :: any)(playerModule)
			if type(loaded) == "table" and type(loaded.GetControls) == "function" then
				local controls = loaded:GetControls()
				if controls ~= nil then
					if enabled and type(controls.Enable) == "function" then
						controls:Enable()
					elseif not enabled and type(controls.Disable) == "function" then
						controls:Disable()
					end
				end
			end
		end)
	end
end

local function disableDefaultPlayerControls(arenaOrigin: Vector3): ()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	end)

	local localPlayer = Players.LocalPlayer
	if localPlayer == nil then
		return
	end

	matchTrove:Add(task.spawn(function()
		setPlayerControlsEnabled(false)
	end))

	if localPlayer.Character ~= nil then
		suppressCharacterMovement(localPlayer.Character, arenaOrigin)
	end
	matchTrove:Connect(localPlayer.CharacterAdded, function(character: Model)
		matchTrove:Add(task.defer(function()
			suppressCharacterMovement(character, arenaOrigin)
		end))
	end)
end

local function restoreLobbyCharacterAndCamera(): ()
	setPlayerControlsEnabled(true)

	local localPlayer = Players.LocalPlayer
	local character = if localPlayer ~= nil then localPlayer.Character else nil
	if character ~= nil then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid ~= nil then
			humanoid.WalkSpeed = 16
			humanoid.JumpPower = 50
			humanoid.AutoRotate = true
		end
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp ~= nil and hrp:IsA("BasePart") then
			hrp.Anchored = false
		end
	end

	local camera = Workspace.CurrentCamera
	if camera ~= nil then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
end

local function enterMatch(arenaOrigin: Vector3): ()
	matchTrove:Clean()
	isMatchActive = true
	currentArenaOrigin = arenaOrigin

	buildArenaGeometry(arenaOrigin)
	disableDefaultPlayerControls(arenaOrigin)
	updateTacticalCamera(0)

	matchTrove:Connect(
		RunService.RenderStepped,
		PerfMonitor.wrapDt("ArenaController.Camera", updateTacticalCamera)
	)
end

local function exitMatch(): ()
	if not isMatchActive then
		return
	end
	isMatchActive = false
	matchTrove:Clean()
	restoreLobbyCharacterAndCamera()
end

local function applySession(session: SessionController.ClientSessionView): ()
	if session.mode == "Match" then
		if not isMatchActive or currentArenaOrigin ~= session.arenaOrigin then
			enterMatch(session.arenaOrigin)
		end
	else
		exitMatch()
	end
end

function ArenaController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("ArenaController")
end

function ArenaController.Start(): ()
	if started then
		return
	end
	started = true

	applySession(SessionController.sessionAtom())
	controllerTrove:Add(Charm.subscribe(SessionController.sessionAtom, applySession))
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("ArenaController", ArenaController)
end

return ArenaController
