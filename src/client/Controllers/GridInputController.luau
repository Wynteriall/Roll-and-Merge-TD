--!strict
-- Mobile-first & mouse-friendly tap-to-select and drag-and-drop controller for the active 6x3 grid.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfUtil = require("@game/ReplicatedStorage/Shared/Devkit/PerfUtil")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local ArenaController = require("./ArenaController")
local MatchStateController = require("./MatchStateController")
local SessionController = require("./SessionController")
local SettingsController = require("./SettingsController")

local DRAG_THRESHOLD_PX = 14
local RAYCAST_LENGTH = 250
local MAGNETIC_SNAP_MAX_DIST_SQ = 3.5 * 3.5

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

local function raycastActiveTile(screenPosition: Vector2, allowMagneticSnap: boolean?): number?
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

	-- Magnetic drag snap assist: project ray onto grid plane and snap to nearest tile within 3.5 studs
	if
		allowMagneticSnap == true
		and SettingsController.settingsAtom().dragSnapAssist == "Magnetic"
		and math.abs(unitRay.Direction.Y) > 1e-4
	then
		local origin = SessionController.sessionAtom().arenaOrigin
		local t = (origin.Y - unitRay.Origin.Y) / unitRay.Direction.Y
		if t > 0 and t <= RAYCAST_LENGTH then
			local hit = unitRay.Origin + unitRay.Direction * t
			local relX = hit.X - origin.X
			local relZ = hit.Z - origin.Z
			local bestTile: number? = nil
			local bestDistSq = MAGNETIC_SNAP_MAX_DIST_SQ
			local rawLayout = MatchStateController.matchStateAtom().boardLayout
			local layout: MatchTypes.BoardLayoutId = if rawLayout == "SoloSingleGrid"
				then "SoloSingleGrid"
				else "CoopSplitLane"
			for tileIdx = 1, GameConfig.GRID_SIZE do
				local tp = TrackGeometry.getTilePosition("Active", tileIdx, layout)
				local dx = relX - tp.x
				local dz = relZ - tp.z
				local dSq = dx * dx + dz * dz
				if dSq <= bestDistSq then
					bestDistSq = dSq
					bestTile = tileIdx
				end
			end
			return bestTile
		end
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
	if not SessionController.isMatchMode() then
		return
	end
	if gameProcessedEvent then
		return
	end
	if not isPointerBeginInput(input) then
		return
	end
	if pointerActive then
		return
	end

	local state = MatchStateController.matchStateAtom()
	if state.status ~= "Active" then
		return
	end

	local pos = Vector2.new(input.Position.X, input.Position.Y)
	local hitTile = raycastActiveTile(pos)

	pointerActive = true
	activeTouchInput = if input.UserInputType == Enum.UserInputType.Touch then input else nil
	pressScreenPos = pos
	pressTileIndex = hitTile
	isDragging = false
	hoveredTileIndex = hitTile
end

local function onInputChanged(input: InputObject, _gameProcessedEvent: boolean): ()
	if not SessionController.isMatchMode() then
		return
	end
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
	local avatarMoveActive = MatchStateController.avatarMoveModeAtom()
	local canDragAvatar = avatarMoveActive
		or (state.tiles[fromTile] == nil and fromTile == state.avatarTileIndex)
	if state.status ~= "Active" or (state.tiles[fromTile] == nil and not canDragAvatar) then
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
	if not SessionController.isMatchMode() then
		return
	end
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
	local avatarMoveActive = MatchStateController.avatarMoveModeAtom()
	local releaseTile = raycastActiveTile(releasePos, isDragging or avatarMoveActive)
	local fromTile = pressTileIndex
	local wasDragging = isDragging

	resetPointerState()

	local state = MatchStateController.matchStateAtom()
	if state.status ~= "Active" then
		return
	end

	-- Explicit Avatar move mode: tap or drag onto any grid tile (occupied or empty) to reposition Avatar
	if avatarMoveActive then
		if releaseTile ~= nil then
			MatchStateController.moveAvatar(releaseTile)
		else
			MatchStateController.setAvatarMoveMode(false)
		end
		return
	end

	if wasDragging then
		if fromTile ~= nil and releaseTile ~= nil and releaseTile ~= fromTile then
			if state.tiles[fromTile] == nil and fromTile == state.avatarTileIndex then
				MatchStateController.moveAvatar(releaseTile)
			else
				MatchStateController.moveOrSwapTile(fromTile, releaseTile)
			end
		end
		return
	end

	-- Tap / click behavior: tapping an empty tile when nothing is selected moves Avatar smoothly
	if releaseTile == nil then
		MatchStateController.setSelectedTile(nil)
		return
	end
	if state.tiles[releaseTile] == nil then
		if MatchStateController.selectedTileAtom() == nil then
			MatchStateController.moveAvatar(releaseTile)
		else
			MatchStateController.setSelectedTile(nil)
		end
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

	controllerTrove:Add(
		Charm.subscribe(
			SessionController.sessionAtom,
			function(session: SessionController.ClientSessionView)
				if session.mode == "Match" then
					refreshTileFilter()
				else
					resetPointerState()
				end
			end
		)
	)

	controllerTrove:Connect(UserInputService.InputBegan, onInputBegan)
	controllerTrove:Connect(UserInputService.InputChanged, onInputChanged)
	controllerTrove:Connect(UserInputService.InputEnded, onInputEnded)
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("GridInputController", GridInputController)
end

return GridInputController
