--!strict
-- Renders placeholder 3D units, tile selection/drag highlights, range rings, pooled enemies, and shot FX.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local MatchStateController = require("./MatchStateController")

type UnitId = MatchTypes.UnitId
type RgbColor = MatchTypes.RgbColor
type ClientMatchView = MatchStateController.ClientMatchView
type ClientShotEvent = MatchStateController.ClientShotEvent

type UnitSlotVisual = {
	part: Part,
	billboard: BillboardGui,
	label: TextLabel,
	visible: boolean,
}

type EnemyPoolSlot = {
	part: Part,
	billboard: BillboardGui,
	hpFill: Frame,
	active: boolean,
}

type ShotPoolSlot = {
	part: Part,
	expiresAt: number,
	active: boolean,
}

local VISUAL_FOLDER_NAME = "RollAndMergeVisuals"
local HIDDEN_CFRAME = CFrame.new(0, -200, 0)
local SHOT_POOL_SIZE = 32
local SHOT_DURATION_SECONDS = 0.12
local MAX_EXTRAPOLATION_SECONDS = 0.15

local BoardVisualController = {}

local controllerTrove = Trove.new()
local started = false

local unitSlots: { [number]: UnitSlotVisual } = {}
local enemyPool: { EnemyPoolSlot } = {}
local shotPool: { ShotPoolSlot } = {}
local nextShotSlot = 1

local selectionHighlight: Part? = nil
local dragTargetHighlight: Part? = nil
local rangeRingPart: Part? = nil

local function toColor3(rgb: RgbColor): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function makeVisualPart(name: string, size: Vector3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = HIDDEN_CFRAME
	return part
end

local function createUnitSlots(parent: Instance): ()
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local part = makeVisualPart(
			string.format("UnitVisual_%02d", tileIdx),
			Vector3.new(2.2, 2.2, 2.2),
			Enum.Material.SmoothPlastic
		)
		part.Parent = parent

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "UnitBadge"
		billboard.Adornee = part
		billboard.Size = UDim2.fromOffset(104, 34)
		billboard.StudsOffset = Vector3.new(0, 2.2, 0)
		billboard.AlwaysOnTop = true
		billboard.Enabled = false
		billboard.Parent = part

		local label = Instance.new("TextLabel")
		label.Name = "BadgeText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Theme.Colors.Background
		label.BackgroundTransparency = 0.2
		label.BorderSizePixel = 0
		label.Font = Theme.Typography.HeadingFont
		label.TextScaled = true
		label.TextColor3 = Theme.Colors.TextPrimary
		label.Text = ""
		label.Parent = billboard

		local corner = Instance.new("UICorner")
		corner.CornerRadius = Theme.Radii.Small
		corner.Parent = label

		unitSlots[tileIdx] = {
			part = part,
			billboard = billboard,
			label = label,
			visible = false,
		}
	end
end

local function createEnemyPool(parent: Instance): ()
	for i = 1, GameConfig.MOB_CAP do
		local part = makeVisualPart(
			string.format("EnemyVisual_%02d", i),
			Vector3.new(2.1, 2.1, 2.1),
			Enum.Material.SmoothPlastic
		)
		part.Color = Theme.Colors.Danger
		part.Parent = parent

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "HpBar"
		billboard.Adornee = part
		billboard.Size = UDim2.fromOffset(48, 8)
		billboard.StudsOffset = Vector3.new(0, 1.8, 0)
		billboard.AlwaysOnTop = true
		billboard.Enabled = false
		billboard.Parent = part

		local bg = Instance.new("Frame")
		bg.Name = "Bg"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Theme.Colors.Background
		bg.BorderSizePixel = 0
		bg.Parent = billboard

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Theme.Colors.Success
		fill.BorderSizePixel = 0
		fill.Parent = bg

		enemyPool[i] = {
			part = part,
			billboard = billboard,
			hpFill = fill,
			active = false,
		}
	end
end

local function createShotPool(parent: Instance): ()
	for i = 1, SHOT_POOL_SIZE do
		local part = makeVisualPart(
			string.format("ShotBeam_%02d", i),
			Vector3.new(0.22, 0.22, 1),
			Enum.Material.Neon
		)
		part.Color = Theme.Colors.Warning
		part.Parent = parent

		shotPool[i] = {
			part = part,
			expiresAt = 0,
			active = false,
		}
	end
end

local function createIndicators(parent: Instance): ()
	local sel = makeVisualPart(
		"SelectionHighlight",
		Vector3.new(TrackGeometry.TILE_SIZE + 0.25, 0.14, TrackGeometry.TILE_SIZE + 0.25),
		Enum.Material.Neon
	)
	sel.Color = Theme.Colors.Accent
	sel.Transparency = 0.35
	sel.Parent = parent
	selectionHighlight = sel

	local drag = makeVisualPart(
		"DragTargetHighlight",
		Vector3.new(TrackGeometry.TILE_SIZE + 0.3, 0.18, TrackGeometry.TILE_SIZE + 0.3),
		Enum.Material.Neon
	)
	drag.Color = Theme.Colors.Success
	drag.Transparency = 0.35
	drag.Parent = parent
	dragTargetHighlight = drag

	local ring = makeVisualPart("RangeRing", Vector3.new(0.12, 20, 20), Enum.Material.Neon)
	ring.Shape = Enum.PartType.Cylinder
	ring.Color = Theme.Colors.Accent
	ring.Transparency = 0.78
	ring.Parent = parent
	rangeRingPart = ring
end

local function getUnitBlockHeight(rarity: MatchTypes.Rarity, count: number): number
	local baseHeight = if rarity == "Mythic"
		then 3.4
		elseif rarity == "Legendary" then 2.9
		elseif rarity == "Epic" then 2.4
		elseif rarity == "Rare" then 2.0
		else 1.6
	return baseHeight + (count - 1) * 0.4
end

local function refreshBoardAndIndicators(): ()
	local state: ClientMatchView = MatchStateController.matchStateAtom()
	local selectedTile = MatchStateController.selectedTileAtom()
	local draggingFrom = MatchStateController.draggingFromTileAtom()
	local hoveredTarget = MatchStateController.hoveredDragTargetAtom()

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local slot = unitSlots[tileIdx]
		if slot ~= nil then
			local tile = state.tiles[tileIdx]
			if tile ~= nil and tile.count > 0 then
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local pos = TrackGeometry.getTilePosition("Active", tileIdx)
				local height = getUnitBlockHeight(def.rarity, tile.count)
				local width = if def.rarity == "Mythic" or def.rarity == "Legendary"
					then 2.6
					else 1.9 + (tile.count - 1) * 0.28

				slot.part.Size = Vector3.new(width, height, width)
				slot.part.Color = toColor3(def.color)
				slot.part.Transparency = if draggingFrom == tileIdx then 0.45 else 0
				slot.part.CFrame = CFrame.new(pos.x, pos.y + 0.2 + height * 0.5, pos.z)
				slot.label.Text = string.format("%s x%d", unitId, tile.count)
				slot.label.TextColor3 = toColor3(GameConfig.RARITY_COLORS[def.rarity])
				slot.billboard.StudsOffset = Vector3.new(0, height * 0.5 + 1.2, 0)
				slot.billboard.Enabled = true
				slot.visible = true
			elseif slot.visible then
				slot.part.CFrame = HIDDEN_CFRAME
				slot.billboard.Enabled = false
				slot.visible = false
			end
		end
	end

	-- Selection highlight & range ring
	local selPart = selectionHighlight
	local ringPart = rangeRingPart
	local highlightIdx = if draggingFrom ~= nil then draggingFrom else selectedTile
	if selPart ~= nil then
		if highlightIdx ~= nil then
			local pos = TrackGeometry.getTilePosition("Active", highlightIdx)
			selPart.CFrame = CFrame.new(pos.x, pos.y + 0.24, pos.z)
		else
			selPart.CFrame = HIDDEN_CFRAME
		end
	end

	if ringPart ~= nil then
		local rangeTileIdx = if draggingFrom ~= nil then draggingFrom else selectedTile
		local tile = if rangeTileIdx ~= nil then state.tiles[rangeTileIdx] else nil
		if rangeTileIdx ~= nil and tile ~= nil then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local pos = TrackGeometry.getTilePosition("Active", rangeTileIdx)
			local diameter = def.range * 2
			ringPart.Size = Vector3.new(0.12, diameter, diameter)
			ringPart.CFrame = CFrame.new(pos.x, pos.y + 0.26, pos.z)
				* CFrame.Angles(0, 0, math.pi * 0.5)
		else
			ringPart.CFrame = HIDDEN_CFRAME
		end
	end

	-- Drag destination highlight
	local dragPart = dragTargetHighlight
	if dragPart ~= nil then
		if draggingFrom ~= nil and hoveredTarget ~= nil and hoveredTarget ~= draggingFrom then
			local pos = TrackGeometry.getTilePosition("Active", hoveredTarget)
			dragPart.CFrame = CFrame.new(pos.x, pos.y + 0.28, pos.z)
		else
			dragPart.CFrame = HIDDEN_CFRAME
		end
	end
end

local function spawnShotBeam(shot: ClientShotEvent): ()
	local enemy = MatchStateController.getEnemyById(shot.enemyId)
	if enemy == nil then
		return
	end

	local tilePos = TrackGeometry.getTilePosition("Active", shot.tileIndex)
	local now = os.clock()
	local state = MatchStateController.matchStateAtom()
	local extrap = if state.status == "Active"
		then math.min(now - enemy.receivedAt, MAX_EXTRAPOLATION_SECONDS)
		else 0
	local targetSample =
		TrackGeometry.sampleTrackPosition(enemy.distance + extrap * GameConfig.ENEMY_BASE_SPEED)

	local fromVec = Vector3.new(tilePos.x, tilePos.y + 2.0, tilePos.z)
	local toVec = Vector3.new(targetSample.x, targetSample.y + 1.2, targetSample.z)
	local delta = toVec - fromVec
	local dist = delta.Magnitude
	if dist < 0.05 then
		return
	end

	local slot = shotPool[nextShotSlot]
	nextShotSlot = (nextShotSlot % SHOT_POOL_SIZE) + 1

	local tile = state.tiles[shot.tileIndex]
	if tile ~= nil then
		local unitId: UnitId = tile.unitId
		slot.part.Color = toColor3(GameConfig.getUnitDef(unitId).color)
	else
		slot.part.Color = Theme.Colors.Warning
	end

	slot.part.Size = Vector3.new(0.24, 0.24, dist)
	slot.part.CFrame = CFrame.lookAt((fromVec + toVec) * 0.5, toVec)
	slot.expiresAt = now + SHOT_DURATION_SECONDS
	slot.active = true
end

local function onRenderStepped(_dt: number): ()
	local now = os.clock()
	local state = MatchStateController.matchStateAtom()
	local isActive = state.status == "Active"
	local enemies = MatchStateController.getEnemies()
	local count = math.min(#enemies, GameConfig.MOB_CAP)

	for i = 1, count do
		local enemy = enemies[i]
		local slot = enemyPool[i]
		local extrap = if isActive
			then math.min(now - enemy.receivedAt, MAX_EXTRAPOLATION_SECONDS)
			else 0
		local renderDist = enemy.distance + extrap * GameConfig.ENEMY_BASE_SPEED
		local sample = TrackGeometry.sampleTrackPosition(renderDist)

		slot.part.CFrame = CFrame.new(sample.x, sample.y + 1.25, sample.z)
			* CFrame.Angles(0, sample.yaw, 0)
		local hpRatio = if enemy.maxHp > 0 then math.clamp(enemy.hp / enemy.maxHp, 0, 1) else 0
		slot.hpFill.Size = UDim2.fromScale(hpRatio, 1)
		slot.hpFill.BackgroundColor3 = if hpRatio > 0.5
			then Theme.Colors.Success
			elseif hpRatio > 0.25 then Theme.Colors.Warning
			else Theme.Colors.Danger
		if not slot.active then
			slot.billboard.Enabled = true
			slot.active = true
		end
	end

	for i = count + 1, GameConfig.MOB_CAP do
		local slot = enemyPool[i]
		if slot.active then
			slot.part.CFrame = HIDDEN_CFRAME
			slot.billboard.Enabled = false
			slot.active = false
		end
	end

	for i = 1, SHOT_POOL_SIZE do
		local shotSlot = shotPool[i]
		if shotSlot.active and now >= shotSlot.expiresAt then
			shotSlot.part.CFrame = HIDDEN_CFRAME
			shotSlot.active = false
		end
	end
end

function BoardVisualController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("BoardVisualController")
end

function BoardVisualController.Start(): ()
	if started then
		return
	end
	started = true

	local existing = Workspace:FindFirstChild(VISUAL_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = VISUAL_FOLDER_NAME
	folder.Parent = Workspace
	controllerTrove:Add(folder)

	createUnitSlots(folder)
	createEnemyPool(folder)
	createShotPool(folder)
	createIndicators(folder)

	controllerTrove:Add(Charm.effect(function()
		refreshBoardAndIndicators()
	end))

	controllerTrove:Add(
		MatchStateController.onShotBatch:Connect(function(shots: { ClientShotEvent })
			for i = 1, #shots do
				spawnShotBeam(shots[i])
			end
		end)
	)

	controllerTrove:Connect(
		RunService.RenderStepped,
		PerfMonitor.wrapDt("BoardVisualController.Render", onRenderStepped)
	)
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("BoardVisualController", BoardVisualController)
end

return BoardVisualController
