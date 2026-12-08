--!strict
-- Generates the 3D blockout oval track, active/dormant 6x3 grids, and fixed tactical camera.
-- Reacts to SettingsController gridContrast preference for accessibility.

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

local SettingsController = require("./SettingsController")

local ARENA_FOLDER_NAME = "RollAndMergeArena"
local ACTIVE_TILE_TAG = "ActiveGridTile"
local TRACK_SEGMENT_SAMPLES = 72

local ArenaController = {}

ArenaController.ACTIVE_TILE_TAG = ACTIVE_TILE_TAG

local controllerTrove = Trove.new()
local started = false
local activeTileOutlines: { SelectionBox } = {}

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
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	return part
end

local function buildArenaGeometry(): ()
	local existing = Workspace:FindFirstChild(ARENA_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end
	table.clear(activeTileOutlines)

	local folder = Instance.new("Folder")
	folder.Name = ARENA_FOLDER_NAME
	folder.Parent = Workspace
	controllerTrove:Add(folder)

	-- Base arena floor slab (elevated slightly above Y=0 to avoid Z-fighting any default Baseplate)
	local floorWidth = (TrackGeometry.TRACK_HALF_X + TrackGeometry.TRACK_WIDTH) * 2 + 12
	local floorDepth = (TrackGeometry.TRACK_HALF_Z + TrackGeometry.TRACK_WIDTH) * 2 + 12
	local floorPart = makeStaticPart(
		"ArenaFloor",
		Vector3.new(floorWidth, 0.2, floorDepth),
		CFrame.new(0, 0.15, 0),
		Theme.Colors.Background,
		false
	)
	floorPart.Parent = folder

	-- Midline divider between Active and Dormant 6x3 grids
	local dividerWidth = GameConfig.GRID_COLS * TrackGeometry.TILE_STEP
	local divider = makeStaticPart(
		"MidlineDivider",
		Vector3.new(dividerWidth, 0.16, 0.4),
		CFrame.new(0, 0.33, 0),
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
		local v0 = Vector3.new(p0.x, TrackGeometry.TRACK_Y + 0.1, p0.z)
		local v1 = Vector3.new(p1.x, TrackGeometry.TRACK_Y + 0.1, p1.z)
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
			CFrame.new(pos.x, pos.y, pos.z),
			tileColor,
			true
		)
		PerfUtil.setAttributeIfChanged(tilePart, "TileIndex", tileIdx)
		CollectionService:AddTag(tilePart, ACTIVE_TILE_TAG)

		local outline = Instance.new("SelectionBox")
		outline.Name = "TileBorder"
		outline.Adornee = tilePart
		outline.LineThickness = 0.03
		outline.Color3 = Theme.Colors.Border
		outline.SurfaceTransparency = 1
		outline.Parent = tilePart
		table.insert(activeTileOutlines, outline)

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
			CFrame.new(pos.x, pos.y - 0.05, pos.z),
			tileColor,
			false
		)
		tilePart.Transparency = 0.25
		tilePart.Parent = dormantFolder
	end
end

local function applyGridContrastSetting(): ()
	local settings = SettingsController.settingsAtom()
	local isHigh = settings.gridContrast == "HighContrast"
	local thickness = if isHigh then 0.075 else 0.03
	local color = if isHigh then Theme.Colors.Accent else Theme.Colors.Border
	for i = 1, #activeTileOutlines do
		local outline = activeTileOutlines[i]
		outline.LineThickness = thickness
		outline.Color3 = color
	end
end

local function computeTacticalCameraCFrame(viewportSize: Vector2): CFrame
	local aspect = if viewportSize.Y > 0 then viewportSize.X / viewportSize.Y else 16 / 9
	-- Pull camera further back on narrower/portrait screens so both grids + oval track stay framed
	local zoomScale = if aspect < 1.35
		then math.clamp(1.35 / math.max(aspect, 0.5), 1.0, 1.85)
		else 1.0
	local eye = Vector3.new(0, 52 * zoomScale, 26 * zoomScale)
	local lookTarget = Vector3.new(0, 0, 1.5)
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
	local targetCf = computeTacticalCameraCFrame(camera.ViewportSize)
	if (camera.CFrame.Position - targetCf.Position).Magnitude > 0.05 then
		camera.CFrame = targetCf
	end
end

local function suppressCharacterMovement(character: Model): ()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.AutoRotate = false
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp ~= nil and hrp:IsA("BasePart") then
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(0, -40, 0)
	end
end

local function disableDefaultPlayerControls(): ()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	end)

	local localPlayer = Players.LocalPlayer
	if localPlayer == nil then
		return
	end

	controllerTrove:Add(task.spawn(function()
		local playerScripts = localPlayer:WaitForChild("PlayerScripts", 5)
		if playerScripts == nil then
			return
		end
		local playerModule = playerScripts:FindFirstChild("PlayerModule")
		if playerModule ~= nil and playerModule:IsA("ModuleScript") then
			pcall(function()
				local loaded = (require :: any)(playerModule)
				if type(loaded) == "table" and type(loaded.GetControls) == "function" then
					local controls = loaded:GetControls()
					if controls ~= nil and type(controls.Disable) == "function" then
						controls:Disable()
					end
				end
			end)
		end
	end))

	if localPlayer.Character ~= nil then
		suppressCharacterMovement(localPlayer.Character)
	end
	controllerTrove:Connect(localPlayer.CharacterAdded, function(character: Model)
		controllerTrove:Add(task.defer(function()
			suppressCharacterMovement(character)
		end))
	end)
end

function ArenaController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("ArenaController")
end

function ArenaController.Start(): ()
	if started then
		return
	end
	started = true

	buildArenaGeometry()
	disableDefaultPlayerControls()
	updateTacticalCamera(0)

	controllerTrove:Add(Charm.effect(function()
		applyGridContrastSetting()
	end))

	controllerTrove:Connect(
		RunService.RenderStepped,
		PerfMonitor.wrapDt("ArenaController.Camera", updateTacticalCamera)
	)
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("ArenaController", ArenaController)
end

return ArenaController
