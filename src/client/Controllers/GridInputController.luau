--!strict
-- Mobile-first & mouse-friendly tap-to-select and drag-and-drop controller for the active 6x3 grid.
-- Supports SettingsController dragSnapAssist (Magnetic tile drop snapping).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfUtil = require("@game/ReplicatedStorage/Shared/Devkit/PerfUtil")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local ArenaController = require("./ArenaController")
local MatchStateController = require("./MatchStateController")
local SettingsController = require("./SettingsController")

local DRAG_THRESHOLD_PX = 14
local RAYCAST_LENGTH = 250
local MAGNETIC_SNAP_RADIUS = TrackGeometry.TILE_STEP * 0.95

local GridInputController = {}

local controllerTrove = Trove.new()
local started = false

-- Module-level reusable RaycastParams (zero per-frame allocations)
local tileRaycastParams = PerfUtil.createExcludeRaycastParams(false)
tileRaycastParams.FilterType = Enum.RaycastFilterType.Include

local pointerActive = false
local activeTouchInput: InputObject? = nil
local pressScreenPos = Vector2.zero
local pressTileIndex: number? = nil
local isDragging = false
local hoveredTileIndex: number? = nil

local function refreshTileFilter(): ()
	tileRaycastParams.FilterDescendantsInstances =
		CollectionService:GetTagged(ArenaController.ACTIVE_TILE_TAG)
end

local function findNearestActiveTileOnPlane(screenPosition: Vector2): number?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local unitRay = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local dirY = unitRay.Direction.Y
	if math.abs(dirY) < 1e-4 then
		return nil
	end
	local t = ((TrackGeometry.TRACK_Y + 0.2) - unitRay.Origin.Y) / dirY
	if t <= 0 then
		return nil
	end
	local hitX = unitRay.Origin.X + unitRay.Direction.X * t
	local hitZ = unitRay.Origin.Z + unitRay.Direction.Z * t

	local bestTile: number? = nil
	local bestDistSq = MAGNETIC_SNAP_RADIUS * MAGNETIC_SNAP_RADIUS
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local pos = TrackGeometry.getTilePosition("Active", tileIdx)
		local dx = hitX - pos.x
		local dz = hitZ - pos.z
		local dSq = dx * dx + dz * dz
		if dSq <= bestDistSq then
			bestDistSq = dSq
			bestTile = tileIdx
		end
	end
	return bestTile
end

local function raycastActiveTile(screenPosition: Vector2, allowMagneticSnap: boolean): number?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local unitRay = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local result =
		Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAYCAST_LENGTH, tileRaycastParams)
	if result ~= nil and result.Instance ~= nil then
		local tileIndex = result.Instance:GetAttribute("TileIndex")
		if type(tileIndex) == "number" and tileIndex >= 1 and tileIndex <= GameConfig.GRID_SIZE then
			return tileIndex
		end
	end
	if allowMagneticSnap and SettingsController.getSettings().dragSnapAssist == "Magnetic" then
		return findNearestActiveTileOnPlane(screenPosition)
	end
	return nil
end

local function resetPointerState(): ()
	pointerActive = false
	activeTouchInput = nil
	pressTileIndex = nil
	isDragging = false
	hoveredTileIndex = nil
	MatchStateController.setDragState(nil, nil)
end

local function isPointerBeginInput(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function onInputBegan(input: InputObject, gameProcessedEvent: boolean): ()
	if gameProcessedEvent then
		return
	end
	if not isPointerBeginInput(input) then
		return
	end
	if pointerActive then
		return
	end
	if SettingsController.settingsOpenAtom() then
		return
	end

	local state = MatchStateController.matchStateAtom()
	if state.status ~= "Active" then
		return
	end

	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local hitTile = raycastActiveTile(pos, false)

	pointerActive = true
	activeTouchInput = if input.UserInputType == Enum.UserInputType.Touch then input else nil
	pressScreenPos = pos
	pressTileIndex = hitTile
	isDragging = false
	hoveredTileIndex = hitTile
end

local function onInputChanged(input: InputObject, _gameProcessedEvent: boolean): ()
	if not pointerActive then
		return
	end

	if activeTouchInput ~= nil then
		if input ~= activeTouchInput then
			return
		end
	elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end

	local fromTile = pressTileIndex
	if fromTile == nil then
		return
	end

	local state = MatchStateController.matchStateAtom()
	if state.status ~= "Active" or state.tiles[fromTile] == nil then
		return
	end

	local pos = Vector2.new(input.Position.X, input.Position.Y)
	if not isDragging then
		if (pos - pressScreenPos).Magnitude >= DRAG_THRESHOLD_PX then
			isDragging = true
		else
			return
		end
	end

	local nextHover = raycastActiveTile(pos, true)
	if nextHover ~= hoveredTileIndex or MatchStateController.draggingFromTileAtom() ~= fromTile then
		hoveredTileIndex = nextHover
		MatchStateController.setDragState(fromTile, nextHover)
	end
end

local function onInputEnded(input: InputObject, _gameProcessedEvent: boolean): ()
	if not pointerActive then
		return
	end

	if activeTouchInput ~= nil then
		if input ~= activeTouchInput then
			return
		end
	elseif input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end

	local releasePos = Vector2.new(input.Position.X, input.Position.Y)
	local fromTile = pressTileIndex
	local wasDragging = isDragging
	local releaseTile = raycastActiveTile(releasePos, wasDragging)

	resetPointerState()

	local state = MatchStateController.matchStateAtom()
	if state.status ~= "Active" then
		return
	end

	if wasDragging then
		if fromTile ~= nil and releaseTile ~= nil and releaseTile ~= fromTile then
			MatchStateController.moveOrSwapTile(fromTile, releaseTile)
		end
		return
	end

	-- Tap / click behavior
	if releaseTile == nil or state.tiles[releaseTile] == nil then
		MatchStateController.setSelectedTile(nil)
		return
	end

	local currentSelected = MatchStateController.selectedTileAtom()
	if currentSelected == releaseTile then
		MatchStateController.setSelectedTile(nil)
	else
		MatchStateController.setSelectedTile(releaseTile)
	end
end

function GridInputController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("GridInputController")
end

function GridInputController.Start(): ()
	if started then
		return
	end
	started = true

	refreshTileFilter()
	controllerTrove:Connect(
		CollectionService:GetInstanceAddedSignal(ArenaController.ACTIVE_TILE_TAG),
		refreshTileFilter
	)
	controllerTrove:Connect(
		CollectionService:GetInstanceRemovedSignal(ArenaController.ACTIVE_TILE_TAG),
		refreshTileFilter
	)

	controllerTrove:Connect(UserInputService.InputBegan, onInputBegan)
	controllerTrove:Connect(UserInputService.InputChanged, onInputChanged)
	controllerTrove:Connect(UserInputService.InputEnded, onInputEnded)
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("GridInputController", GridInputController)
end

return GridInputController
