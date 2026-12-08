--!strict
-- Renders 3D units (Trio3D vs SingleCompact), tile selection/drag highlights, range rings,
-- pooled enemies with configurable HP bars, and density-controlled shot FX.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local MatchStateController = require("./MatchStateController")
local SettingsController = require("./SettingsController")

type UnitId = MatchTypes.UnitId
type RgbColor = MatchTypes.RgbColor
type ClientMatchView = MatchStateController.ClientMatchView
type ClientShotEvent = MatchStateController.ClientShotEvent

type UnitSlotVisual = {
	parts: { Part },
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
local ENEMY_POOL_SIZE = GameConfig.MOB_CAP + 24
local SHOT_POOL_SIZE = 32
local SHOT_DURATION_SECONDS = 0.12
local MAX_EXTRAPOLATION_SECONDS = 0.15

-- Front triangle miniature layout for Trio3D stacks (per docs/design/core/board-mechanics.md)
local TRIO_OFFSETS_2 = {
	Vector2.new(-0.85, 0.2),
	Vector2.new(0.85, 0.2),
}
local TRIO_OFFSETS_3 = {
	Vector2.new(-0.92, 0.65),
	Vector2.new(0.92, 0.65),
	Vector2.new(0, -0.78),
}

local BoardVisualController = {}

local controllerTrove = Trove.new()
local started = false

local unitSlots: { [number]: UnitSlotVisual } = {}
local enemyPool: { EnemyPoolSlot } = {}
local shotPool: { ShotPoolSlot } = {}
local nextShotSlot = 1
local shotCounter = 0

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
		local parts: { Part } = {}
		for subIdx = 1, 3 do
			local part = makeVisualPart(
				string.format("UnitVisual_%02d_%d", tileIdx, subIdx),
				Vector3.new(2.0, 2.0, 2.0),
				Enum.Material.SmoothPlastic
			)
			part.Parent = parent
			parts[subIdx] = part
		end

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "UnitBadge"
		billboard.Adornee = parts[1]
		billboard.Size = UDim2.fromOffset(118, 34)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
		billboard.AlwaysOnTop = true
		billboard.Enabled = false
		billboard.Parent = parts[1]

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
			parts = parts,
			billboard = billboard,
			label = label,
			visible = false,
		}
	end
end

local function createEnemyPool(parent: Instance): ()
	for i = 1, ENEMY_POOL_SIZE do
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

local function getUnitBlockHeight(rarity: MatchTypes.Rarity, count: number, isTrio: boolean): number
	local baseHeight = if rarity == "Champion"
		then 3.4
		elseif rarity == "Legendary" then 2.9
		elseif rarity == "Epic" then 2.4
		elseif rarity == "Rare" then 2.0
		else 1.6
	if isTrio and count > 1 then
		return baseHeight * 0.85
	end
	return baseHeight + (count - 1) * 0.35
end

local function refreshBoardAndIndicators(): ()
	local state: ClientMatchView = MatchStateController.matchStateAtom()
	local settings = SettingsController.settingsAtom()
	local selectedTile = MatchStateController.selectedTileAtom()
	local draggingFrom = MatchStateController.draggingFromTileAtom()
	local hoveredTarget = MatchStateController.hoveredDragTargetAtom()

	local useTrio = settings.stackVisuals == "Trio3D"

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local slot = unitSlots[tileIdx]
		if slot ~= nil then
			local tile = state.tiles[tileIdx]
			if tile ~= nil and tile.count > 0 then
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local pos = TrackGeometry.getTilePosition("Active", tileIdx)
				local rarityRgb = PlayerSettings.getRarityColor(def.rarity, settings.colorblindMode)
				local rarityColor = toColor3(rarityRgb)
				local blockColor = if settings.colorblindMode == "Off"
					then toColor3(def.color)
					else rarityColor
				local transparency = if draggingFrom == tileIdx then 0.45 else 0

				local visibleCopies = if useTrio then math.clamp(tile.count, 1, 3) else 1
				local height = getUnitBlockHeight(def.rarity, tile.count, useTrio)
				local width = if visibleCopies > 1
					then 1.25
					elseif def.rarity == "Champion" or def.rarity == "Legendary" then 2.6
					else 1.9 + (tile.count - 1) * 0.25

				local firstOffsetX = 0
				local firstOffsetZ = 0
				for subIdx = 1, 3 do
					local part = slot.parts[subIdx]
					if subIdx <= visibleCopies then
						local ox = 0
						local oz = 0
						if visibleCopies == 2 then
							local off = TRIO_OFFSETS_2[subIdx]
							ox = off.X
							oz = off.Y
						elseif visibleCopies == 3 then
							local off = TRIO_OFFSETS_3[subIdx]
							ox = off.X
							oz = off.Y
						end
						if subIdx == 1 then
							firstOffsetX = ox
							firstOffsetZ = oz
						end
						part.Size = Vector3.new(width, height, width)
						part.Color = blockColor
						part.Transparency = transparency
						part.CFrame = CFrame.new(pos.x + ox, pos.y + 0.2 + height * 0.5, pos.z + oz)
					else
						part.CFrame = HIDDEN_CFRAME
					end
				end

				local badgeText =
					PlayerSettings.formatUnitBadge(settings, unitId, def.rarity, tile.count)
				if badgeText ~= nil then
					slot.label.Text = badgeText
					slot.label.TextColor3 = rarityColor
					slot.label.BackgroundTransparency = if settings.highContrastText
						then 0.05
						else 0.22
					slot.billboard.StudsOffsetWorldSpace =
						Vector3.new(-firstOffsetX, height * 0.5 + 1.2, -firstOffsetZ)
					slot.billboard.Enabled = true
				else
					slot.billboard.Enabled = false
				end
				slot.visible = true
			elseif slot.visible then
				for subIdx = 1, 3 do
					slot.parts[subIdx].CFrame = HIDDEN_CFRAME
				end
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
		local showRange =
			PlayerSettings.shouldShowRangeRing(settings, selectedTile ~= nil, draggingFrom ~= nil)
		local rangeTileIdx = if draggingFrom ~= nil then draggingFrom else selectedTile
		local tile = if showRange and rangeTileIdx ~= nil then state.tiles[rangeTileIdx] else nil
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
	local settings = SettingsController.settingsAtom()
	if settings.vfxDensity == "Minimal" then
		return
	end
	shotCounter += 1
	if settings.vfxDensity == "Reduced" and (shotCounter % 2) == 1 then
		return
	end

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
		local def = GameConfig.getUnitDef(unitId)
		slot.part.Color = if settings.colorblindMode == "Off"
			then toColor3(def.color)
			else toColor3(PlayerSettings.getRarityColor(def.rarity, settings.colorblindMode))
	else
		slot.part.Color = Theme.Colors.Warning
	end

	local thickness = if settings.vfxDensity == "Reduced" then 0.14 else 0.24
	slot.part.Size = Vector3.new(thickness, thickness, dist)
	slot.part.CFrame = CFrame.lookAt((fromVec + toVec) * 0.5, toVec)
	slot.expiresAt = now + SHOT_DURATION_SECONDS
	slot.active = true
end

local function onRenderStepped(_dt: number): ()
	local now = os.clock()
	local state = MatchStateController.matchStateAtom()
	local settings = SettingsController.settingsAtom()
	local isActive = state.status == "Active"
	local enemies = MatchStateController.getEnemies()
	local count = math.min(#enemies, ENEMY_POOL_SIZE)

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
		local showBar = PlayerSettings.shouldShowEnemyHpBar(settings, enemy.hp, enemy.maxHp, false)
		if slot.billboard.Enabled ~= showBar then
			slot.billboard.Enabled = showBar
		end
		slot.active = true
	end

	for i = count + 1, ENEMY_POOL_SIZE do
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
