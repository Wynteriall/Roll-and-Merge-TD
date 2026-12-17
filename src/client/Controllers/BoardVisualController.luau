--!strict
-- Renders modular 3D unit mini-rigs (via UnitVisualRegistry), tile selection/drag highlights,
-- range rings, pooled enemies (HP + Shield + Debuffs), and pooled Damage-Type / AoE / Gold VFX.
-- Session-aware: builds and tears down cleanly inside matchTrove only while in "Match" mode.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local EnemyVisualConfig = require("../Visuals/EnemyVisualConfig")
local UnitVisualRegistry = require("../Visuals/UnitVisualRegistry")
local MatchStateController = require("./MatchStateController")
local SessionController = require("./SessionController")
local SettingsController = require("./SettingsController")

type CoreEnemyId = MatchTypes.CoreEnemyId
type UnitId = MatchTypes.UnitId
type DamageType = MatchTypes.DamageType
type RgbColor = MatchTypes.RgbColor
type MatchView = MatchViewCodec.MatchView
type ClientShotEvent = MatchStateController.ClientShotEvent

type UnitSlotVisual = {
	anchor: Part,
	rigFolder: Folder?,
	billboard: BillboardGui,
	label: TextLabel,
	energyBg: Frame,
	energyFill: Frame,
	renderedUnitId: UnitId?,
	renderedCount: number,
	renderedPerfMode: boolean,
	renderedDragging: boolean,
	visible: boolean,
}

type EnemyPoolSlot = {
	part: Part,
	accentPart: Part,
	shieldShell: Part,
	telegraphRing: Part,
	billboard: BillboardGui,
	hpFill: Frame,
	shieldBg: Frame,
	shieldFill: Frame,
	debuffLabel: TextLabel,
	lastDebuffMask: number,
	lastShapeBadges: boolean,
	lastArchetype: CoreEnemyId?,
	lastIsBoss: boolean,
	lastIsElite: boolean,
	lastShieldVisible: boolean,
	lastTelegraphActive: boolean,
	lastTelegraphProgress: number,
	active: boolean,
}

type ShotPoolSlot = {
	part: Part,
	expiresAt: number,
	active: boolean,
}

type RingPoolSlot = {
	part: Part,
	startedAt: number,
	duration: number,
	maxDiameter: number,
	center: Vector3,
	active: boolean,
}

local VISUAL_FOLDER_NAME = "RollAndMergeVisuals"
local HIDDEN_CFRAME = CFrame.new(0, -240, 0)
local TELEGRAPH_RING_ROT = CFrame.Angles(0, 0, math.pi * 0.5)
local ENEMY_POOL_SIZE = GameConfig.MOB_CAP + 20
local SHOT_POOL_SIZE = 40
local RING_POOL_SIZE = 16
local SHOT_DURATION_SECONDS = 0.14
local RING_DURATION_SECONDS = 0.28
local MAX_EXTRAPOLATION_SECONDS = 0.15

local GOLD_PROC_COLOR = Theme.Combat.GoldProc
local CHILL_EXTRAP_SPEED_FACTOR = 0.7
local IMMOBILIZE_MASK = MatchTypes.DebuffFlags.FREEZE
	+ MatchTypes.DebuffFlags.STUN
	+ MatchTypes.DebuffFlags.ROOT

local BoardVisualController = {}

local controllerTrove = Trove.new()
local matchTrove = controllerTrove:Extend()
local started = false
local visualsActive = false
local activeOrigin = Vector3.zero

local cachedHpColor = Theme.Colors.Success
local cachedShieldColor = Theme.Combat.Shield
local cachedBossColor = Theme.Combat.Boss
local cachedDebuffTextColor = Theme.Combat.DebuffText
local cachedDamageColors: { [DamageType]: Color3 } = {
	Physical = Theme.Combat.Physical,
	EMP = Theme.Combat.Emp,
	Elemental = Theme.Combat.Elemental,
}
local lastColorblindMode: PlayerSettings.ColorblindMode? = nil

local visualsRoot: Folder? = nil
local unitSlots: { [number]: UnitSlotVisual } = {}
local enemyPool: { EnemyPoolSlot } = {}
local shotPool: { ShotPoolSlot } = {}
local ringPool: { RingPoolSlot } = {}
local tileDisruptParts: { [number]: Part } = {}
local tileDisruptMode: { [number]: number } = {}
local nextShotSlot = 1
local nextRingSlot = 1
local basicShotCounter = 0

local selectionHighlight: Part? = nil
local dragTargetHighlight: Part? = nil
local rangeRingPart: Part? = nil
local avatarMarkerBody: Part? = nil
local avatarMarkerRing: Part? = nil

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
	part.CastShadow = false
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = HIDDEN_CFRAME
	return part
end

local function createUnitSlots(parent: Instance): ()
	unitSlots = {}
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local anchor = makeVisualPart(
			string.format("UnitAnchor_%02d", tileIdx),
			Vector3.new(0.2, 0.2, 0.2),
			Enum.Material.SmoothPlastic
		)
		anchor.Transparency = 1
		anchor.Parent = parent

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "UnitBadge"
		billboard.Adornee = anchor
		billboard.Size = UDim2.fromOffset(104, 34)
		billboard.StudsOffset = Vector3.new(0, 3.0, 0)
		billboard.MaxDistance = 85
		billboard.AlwaysOnTop = true
		billboard.Enabled = false
		billboard.Parent = anchor

		local container = Instance.new("Frame")
		container.Name = "Container"
		container.Size = UDim2.fromScale(1, 1)
		container.BackgroundColor3 = Theme.Colors.Background
		container.BackgroundTransparency = 0.2
		container.BorderSizePixel = 0
		container.Parent = billboard

		local corner = Instance.new("UICorner")
		corner.CornerRadius = Theme.Radii.Small
		corner.Parent = container

		local label = Instance.new("TextLabel")
		label.Name = "BadgeText"
		label.Size = UDim2.new(1, -4, 0, 22)
		label.Position = UDim2.fromOffset(2, 1)
		label.BackgroundTransparency = 1
		label.Font = Theme.Typography.HeadingFont
		label.TextScaled = true
		label.TextColor3 = Theme.Colors.TextPrimary
		label.Text = ""
		label.Parent = container

		local energyBg = Instance.new("Frame")
		energyBg.Name = "EnergyBg"
		energyBg.Size = UDim2.new(1, -8, 0, 5)
		energyBg.Position = UDim2.new(0, 4, 1, -7)
		energyBg.BackgroundColor3 = Theme.Colors.Surface
		energyBg.BorderSizePixel = 0
		energyBg.Visible = false
		energyBg.Parent = container

		local energyFill = Instance.new("Frame")
		energyFill.Name = "EnergyFill"
		energyFill.Size = UDim2.fromScale(0, 1)
		energyFill.BackgroundColor3 = Theme.Colors.Accent
		energyFill.BorderSizePixel = 0
		energyFill.Parent = energyBg

		unitSlots[tileIdx] = {
			anchor = anchor,
			rigFolder = nil,
			billboard = billboard,
			label = label,
			energyBg = energyBg,
			energyFill = energyFill,
			renderedUnitId = nil,
			renderedCount = 0,
			renderedPerfMode = false,
			renderedDragging = false,
			visible = false,
		}
	end
end

local function createEnemyPool(parent: Instance): ()
	enemyPool = {}
	for i = 1, ENEMY_POOL_SIZE do
		local part = makeVisualPart(
			string.format("EnemyVisual_%02d", i),
			Vector3.new(2.1, 2.1, 2.1),
			Enum.Material.SmoothPlastic
		)
		part.Color = Theme.Colors.Danger
		part.Parent = parent

		local accentPart = makeVisualPart(
			string.format("EnemyAccent_%02d", i),
			Vector3.new(1.1, 0.8, 1.0),
			Enum.Material.Neon
		)
		accentPart.Color = Theme.Colors.Warning
		accentPart.Parent = parent

		local shieldShell = makeVisualPart(
			string.format("EnemyShield_%02d", i),
			Vector3.new(2.8, 2.8, 2.8),
			Enum.Material.ForceField
		)
		shieldShell.Shape = Enum.PartType.Ball
		shieldShell.Color = cachedShieldColor
		shieldShell.Transparency = 0.62
		shieldShell.Parent = parent

		local telegraphRing = makeVisualPart(
			string.format("EnemyTelegraph_%02d", i),
			Vector3.new(0.14, 3.6, 3.6),
			Enum.Material.Neon
		)
		telegraphRing.Shape = Enum.PartType.Cylinder
		telegraphRing.Color = EnemyVisualConfig.TELEGRAPH_COLOR
		telegraphRing.Transparency = 0.4
		telegraphRing.Parent = parent

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "EnemyStatus"
		billboard.Adornee = part
		billboard.Size = UDim2.fromOffset(62, 24)
		billboard.StudsOffset = Vector3.new(0, 2.1, 0)
		billboard.MaxDistance = 85
		billboard.AlwaysOnTop = true
		billboard.Enabled = false
		billboard.Parent = part

		local debuffLabel = Instance.new("TextLabel")
		debuffLabel.Name = "Debuffs"
		debuffLabel.Size = UDim2.new(1, 0, 0, 10)
		debuffLabel.Position = UDim2.fromOffset(0, 0)
		debuffLabel.BackgroundTransparency = 1
		debuffLabel.Font = Theme.Typography.HeadingFont
		debuffLabel.TextSize = Theme.Typography.CaptionSize
		debuffLabel.TextScaled = true
		debuffLabel.TextColor3 = Theme.Combat.DebuffText
		debuffLabel.Text = ""
		debuffLabel.Parent = billboard

		local shieldBg = Instance.new("Frame")
		shieldBg.Name = "ShieldBg"
		shieldBg.Size = UDim2.new(1, 0, 0, 4)
		shieldBg.Position = UDim2.fromOffset(0, 11)
		shieldBg.BackgroundColor3 = Theme.Colors.Background
		shieldBg.BorderSizePixel = 0
		shieldBg.Visible = false
		shieldBg.Parent = billboard

		local shieldFill = Instance.new("Frame")
		shieldFill.Name = "ShieldFill"
		shieldFill.Size = UDim2.fromScale(1, 1)
		shieldFill.BackgroundColor3 = cachedShieldColor
		shieldFill.BorderSizePixel = 0
		shieldFill.Parent = shieldBg

		local hpBg = Instance.new("Frame")
		hpBg.Name = "HpBg"
		hpBg.Size = UDim2.new(1, 0, 0, 6)
		hpBg.Position = UDim2.fromOffset(0, 16)
		hpBg.BackgroundColor3 = Theme.Colors.Background
		hpBg.BorderSizePixel = 0
		hpBg.Parent = billboard

		local hpFill = Instance.new("Frame")
		hpFill.Name = "HpFill"
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = Theme.Colors.Success
		hpFill.BorderSizePixel = 0
		hpFill.Parent = hpBg

		enemyPool[i] = {
			part = part,
			accentPart = accentPart,
			shieldShell = shieldShell,
			telegraphRing = telegraphRing,
			billboard = billboard,
			hpFill = hpFill,
			shieldBg = shieldBg,
			shieldFill = shieldFill,
			debuffLabel = debuffLabel,
			lastDebuffMask = -1,
			lastShapeBadges = true,
			lastArchetype = nil,
			lastIsBoss = false,
			lastIsElite = false,
			lastShieldVisible = false,
			lastTelegraphActive = false,
			lastTelegraphProgress = 0,
			active = false,
		}
	end
end

local function createShotAndRingPools(parent: Instance): ()
	shotPool = {}
	nextShotSlot = 1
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

	ringPool = {}
	nextRingSlot = 1
	for i = 1, RING_POOL_SIZE do
		local part = makeVisualPart(
			string.format("AoeRing_%02d", i),
			Vector3.new(0.12, 4, 4),
			Enum.Material.Neon
		)
		part.Shape = Enum.PartType.Cylinder
		part.Transparency = 0.55
		part.Parent = parent

		ringPool[i] = {
			part = part,
			startedAt = 0,
			duration = RING_DURATION_SECONDS,
			maxDiameter = 8,
			center = Vector3.zero,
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

	local avatarBody =
		makeVisualPart("CommanderAvatarMarker", Vector3.new(1.1, 2.2, 1.1), Enum.Material.Neon)
	avatarBody.Color = Theme.Colors.Accent
	avatarBody.Parent = parent
	avatarMarkerBody = avatarBody

	local avatarRing =
		makeVisualPart("CommanderAvatarRing", Vector3.new(0.14, 2.4, 2.4), Enum.Material.Neon)
	avatarRing.Shape = Enum.PartType.Cylinder
	avatarRing.Color = Theme.Colors.Accent
	avatarRing.Transparency = 0.35
	avatarRing.Parent = parent
	avatarMarkerRing = avatarRing

	tileDisruptParts = {}
	tileDisruptMode = {}
	local disruptDiam = TrackGeometry.TILE_SIZE + 0.12
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local dRing = makeVisualPart(
			string.format("TileDisruptRing_%02d", tileIdx),
			Vector3.new(0.12, disruptDiam, disruptDiam),
			Enum.Material.Neon
		)
		dRing.Shape = Enum.PartType.Cylinder
		dRing.Color = EnemyVisualConfig.TELEGRAPH_COLOR
		dRing.Transparency = 0.35
		dRing.Parent = parent
		tileDisruptParts[tileIdx] = dRing
		tileDisruptMode[tileIdx] = 0
	end
end

local function refreshCombatPalette(settings: PlayerSettings.PlayerSettingsData): ()
	if lastColorblindMode == settings.colorblindMode then
		return
	end
	lastColorblindMode = settings.colorblindMode

	local pal = PlayerSettings.getCombatStatusColors(settings.colorblindMode)
	cachedHpColor = toColor3(pal.hp)
	cachedShieldColor = toColor3(pal.shield)
	cachedBossColor = toColor3(pal.boss)
	cachedDebuffTextColor = toColor3(pal.debuffText)
	cachedDamageColors["Physical" :: DamageType] = toColor3(pal.physical)
	cachedDamageColors["EMP" :: DamageType] = toColor3(pal.emp)
	cachedDamageColors["Elemental" :: DamageType] = toColor3(pal.elemental)

	for i = 1, #enemyPool do
		local slot = enemyPool[i]
		slot.hpFill.BackgroundColor3 = cachedHpColor
		slot.shieldFill.BackgroundColor3 = cachedShieldColor
		slot.shieldShell.Color = cachedShieldColor
		slot.debuffLabel.TextColor3 = cachedDebuffTextColor
		slot.lastArchetype = nil
	end
end

local function clearUnitSlotRig(slot: UnitSlotVisual): ()
	if slot.rigFolder ~= nil then
		slot.rigFolder:Destroy()
		slot.rigFolder = nil
	end
	slot.renderedUnitId = nil
	slot.renderedCount = 0
end

local function refreshBoardAndIndicators(): ()
	if not visualsActive or visualsRoot == nil then
		return
	end

	local state: MatchView = MatchStateController.matchStateAtom()
	local selectedTile = MatchStateController.selectedTileAtom()
	local draggingFrom = MatchStateController.draggingFromTileAtom()
	local hoveredTarget = MatchStateController.hoveredDragTargetAtom()
	local settings = SettingsController.settingsAtom()
	refreshCombatPalette(settings)
	local perfMode = settings.stackVisuals == "SingleCompact"
	local origin = activeOrigin
	local layout: MatchTypes.BoardLayoutId = if state.boardLayout == "SoloSingleGrid"
		then "SoloSingleGrid"
		else "CoopSplitLane"

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local slot = unitSlots[tileIdx]
		if slot ~= nil then
			local tile = state.tiles[tileIdx]
			if tile ~= nil and tile.count > 0 then
				local unitId: UnitId = tile.unitId
				local def = GameConfig.getUnitDef(unitId)
				local pos = TrackGeometry.getTilePosition("Active", tileIdx, layout)
				local tileWorldPos = origin + Vector3.new(pos.x, pos.y + 0.2, pos.z)
				local isDragging = draggingFrom == tileIdx

				if
					slot.renderedUnitId ~= unitId
					or slot.renderedCount ~= tile.count
					or slot.renderedPerfMode ~= perfMode
					or slot.renderedDragging ~= isDragging
				then
					clearUnitSlotRig(slot)
					slot.rigFolder = UnitVisualRegistry.buildTileUnits(
						unitId,
						tile.count,
						tileWorldPos,
						perfMode,
						isDragging,
						visualsRoot
					)
					slot.renderedUnitId = unitId
					slot.renderedCount = tile.count
					slot.renderedPerfMode = perfMode
					slot.renderedDragging = isDragging
				end

				slot.anchor.CFrame = CFrame.new(tileWorldPos)
				local badgeText =
					PlayerSettings.formatUnitBadge(settings, unitId, def.rarity, tile.count)
				if badgeText ~= nil then
					slot.label.Text = badgeText
					slot.label.TextColor3 =
						toColor3(PlayerSettings.getRarityColor(def.rarity, settings.colorblindMode))
					slot.billboard.Enabled = true
				else
					slot.billboard.Enabled = false
				end

				if def.energyCost > 0 then
					slot.energyBg.Visible = true
					slot.energyFill.Size =
						UDim2.fromScale(math.clamp(tile.leadEnergyRatio, 0, 1), 1)
				else
					slot.energyBg.Visible = false
				end

				slot.visible = true
			elseif slot.visible then
				clearUnitSlotRig(slot)
				slot.anchor.CFrame = HIDDEN_CFRAME
				slot.billboard.Enabled = false
				slot.visible = false
			end
		end
	end

	local selPart = selectionHighlight
	local ringPart = rangeRingPart
	local highlightIdx = if draggingFrom ~= nil then draggingFrom else selectedTile
	if selPart ~= nil then
		if highlightIdx ~= nil then
			local pos = TrackGeometry.getTilePosition("Active", highlightIdx, layout)
			selPart.CFrame = CFrame.new(origin + Vector3.new(pos.x, pos.y + 0.24, pos.z))
		else
			selPart.CFrame = HIDDEN_CFRAME
		end
	end

	if ringPart ~= nil then
		local showRing =
			PlayerSettings.shouldShowRangeRing(settings, selectedTile ~= nil, draggingFrom ~= nil)
		local rangeTileIdx = if draggingFrom ~= nil then draggingFrom else selectedTile
		local tile = if rangeTileIdx ~= nil then state.tiles[rangeTileIdx] else nil
		if showRing and rangeTileIdx ~= nil and tile ~= nil then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			local pos = TrackGeometry.getTilePosition("Active", rangeTileIdx, layout)
			local rangeBonus = if state.avatarTileIndex == rangeTileIdx
				then GameConfig.getClassDef(state.avatarClassId).rangeBonus
				else 0
			local diameter = (def.range + rangeBonus) * 2
			ringPart.Size = Vector3.new(0.12, diameter, diameter)
			ringPart.CFrame = CFrame.new(origin + Vector3.new(pos.x, pos.y + 0.26, pos.z))
				* CFrame.Angles(0, 0, math.pi * 0.5)
		else
			ringPart.CFrame = HIDDEN_CFRAME
		end
	end

	local dragPart = dragTargetHighlight
	if dragPart ~= nil then
		if draggingFrom ~= nil and hoveredTarget ~= nil and hoveredTarget ~= draggingFrom then
			local pos = TrackGeometry.getTilePosition("Active", hoveredTarget, layout)
			dragPart.CFrame = CFrame.new(origin + Vector3.new(pos.x, pos.y + 0.28, pos.z))
		else
			dragPart.CFrame = HIDDEN_CFRAME
		end
	end

	local avBody = avatarMarkerBody
	local avRing = avatarMarkerRing
	if avBody ~= nil and avRing ~= nil then
		local avIdx = state.avatarTileIndex
		if avIdx >= 1 and avIdx <= GameConfig.GRID_SIZE then
			local avPos = TrackGeometry.getTilePosition("Active", avIdx, layout)
			local classDef = GameConfig.getClassDef(state.avatarClassId)
			local classColor = toColor3(classDef.accentColor)
			avBody.Color = classColor
			avRing.Color = classColor
			avBody.CFrame =
				CFrame.new(origin + Vector3.new(avPos.x + 1.35, avPos.y + 1.3, avPos.z + 1.35))
			avRing.CFrame = CFrame.new(
				origin + Vector3.new(avPos.x + 1.35, avPos.y + 0.28, avPos.z + 1.35)
			) * CFrame.Angles(0, 0, math.pi * 0.5)
		else
			avBody.CFrame = HIDDEN_CFRAME
			avRing.CFrame = HIDDEN_CFRAME
		end
	end
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local bit = bit32.lshift(1, tileIdx - 1)
		local mode = 0
		if bit32.band(state.telegraphedTilesMask, bit) ~= 0 then
			mode = 3
		elseif bit32.band(state.silencedTilesMask, bit) ~= 0 then
			mode = 2
		elseif bit32.band(state.slowedTilesMask, bit) ~= 0 then
			mode = 1
		end
		if tileDisruptMode[tileIdx] ~= mode then
			tileDisruptMode[tileIdx] = mode
			local dPart: Part? = tileDisruptParts[tileIdx]
			if dPart ~= nil then
				if mode == 0 then
					dPart.CFrame = HIDDEN_CFRAME
				else
					local pos = TrackGeometry.getTilePosition("Active", tileIdx, layout)
					dPart.Color = if mode == 3
						then EnemyVisualConfig.TELEGRAPH_COLOR
						elseif mode == 2 then EnemyVisualConfig.SILENCE_COLOR
						else EnemyVisualConfig.SLOW_COLOR
					dPart.Transparency = if mode == 3 then 0.2 else 0.4
					dPart.CFrame = CFrame.new(origin + Vector3.new(pos.x, pos.y + 0.22, pos.z))
						* CFrame.Angles(0, 0, math.pi * 0.5)
				end
			end
		end
	end
end

local function spawnAoeRing(
	center: Vector3,
	radius: number,
	color: Color3,
	durationOverride: number?
): ()
	if #ringPool == 0 then
		return
	end
	local slot = ringPool[nextRingSlot]
	nextRingSlot = (nextRingSlot % #ringPool) + 1
	slot.startedAt = os.clock()
	slot.duration = if durationOverride ~= nil then durationOverride else RING_DURATION_SECONDS
	slot.maxDiameter = math.max(2.5, radius * 2)
	slot.center = center
	slot.part.Color = color
	slot.part.Transparency = 0.45
	slot.part.Size = Vector3.new(0.14, 1.5, 1.5)
	slot.part.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi * 0.5)
	slot.active = true
end

local function spawnShotBeam(shot: ClientShotEvent): ()
	if not visualsActive or #shotPool == 0 then
		return
	end
	local settings = SettingsController.settingsAtom()
	local vfxDensity = settings.vfxDensity
	if vfxDensity == "Minimal" and not shot.isSkill then
		return
	end
	if vfxDensity == "Reduced" and not shot.isSkill and not shot.isCrit then
		basicShotCounter += 1
		if basicShotCounter % 2 == 0 then
			return
		end
	end

	local enemy = MatchStateController.getEnemyById(shot.enemyId)
	if enemy == nil then
		return
	end

	local origin = activeOrigin
	local now = os.clock()
	local state = MatchStateController.matchStateAtom()
	local layout: MatchTypes.BoardLayoutId = if state.boardLayout == "SoloSingleGrid"
		then "SoloSingleGrid"
		else "CoopSplitLane"
	local tilePos = TrackGeometry.getTilePosition("Active", shot.tileIndex, layout)
	local extrap = if state.status == "Active"
		then math.min(now - enemy.receivedAt, MAX_EXTRAPOLATION_SECONDS)
		else 0
	local sx, sz = TrackGeometry.sampleTrackXZYaw(enemy.distance + extrap * enemy.speed, layout)

	local fromVec = origin + Vector3.new(tilePos.x, tilePos.y + 1.8, tilePos.z)
	local toVec = origin + Vector3.new(sx, TrackGeometry.TRACK_Y + 1.2, sz)
	local delta = toVec - fromVec
	local dist = delta.Magnitude
	if dist < 0.05 then
		return
	end

	local slot = shotPool[nextShotSlot]
	nextShotSlot = (nextShotSlot % #shotPool) + 1

	local beamColor = cachedDamageColors[shot.damageType] or Theme.Colors.Warning
	local thickness = if shot.isSkill
		then 0.46
		elseif shot.shape == "Line" then 0.34
		elseif shot.isCrit then 0.32
		else 0.18
	slot.part.Color = beamColor
	slot.part.Size = Vector3.new(thickness, thickness, dist)
	slot.part.CFrame = CFrame.lookAt(fromVec:Lerp(toVec, 0.5), toVec)
	slot.expiresAt = now
		+ (if shot.isSkill then SHOT_DURATION_SECONDS * 1.6 else SHOT_DURATION_SECONDS)
	slot.active = true

	if shot.radius > 0 and (shot.isSkill or vfxDensity == "Full") then
		local tile = state.tiles[shot.tileIndex]
		local zoneDuration = if shot.isSkill and tile ~= nil
			then GameConfig.getUnitDef(tile.unitId).skillZoneDuration
			else nil
		local ringDuration = if zoneDuration ~= nil then zoneDuration else RING_DURATION_SECONDS
		spawnAoeRing(
			origin + Vector3.new(sx, TrackGeometry.TRACK_Y + 0.35, sz),
			shot.radius,
			beamColor,
			ringDuration
		)
	elseif shot.isSkill then
		-- Tech Skill burst indicator even for Single / Line / Chain / MultiTarget skills
		spawnAoeRing(
			origin + Vector3.new(sx, TrackGeometry.TRACK_Y + 0.4, sz),
			2.6,
			beamColor,
			RING_DURATION_SECONDS
		)
	end

	if shot.goldProc > 0 and vfxDensity ~= "Minimal" then
		spawnAoeRing(
			origin + Vector3.new(sx, TrackGeometry.TRACK_Y + 0.5, sz),
			2.0,
			GOLD_PROC_COLOR
		)
	end
end

local function onRenderStepped(_dt: number): ()
	if not visualsActive then
		return
	end

	local now = os.clock()
	local state = MatchStateController.matchStateAtom()
	local settings = SettingsController.settingsAtom()
	local isActive = state.status == "Active"
	local enemies = MatchStateController.getEnemies()
	local enemyCount = math.min(#enemies, #enemyPool)
	local origin = activeOrigin
	local shapeBadges = settings.shapeBadges
	local rawLayout = MatchStateController.matchStateAtom().boardLayout
	local layout: MatchTypes.BoardLayoutId = if rawLayout == "SoloSingleGrid"
		then "SoloSingleGrid"
		else "CoopSplitLane"

	for i = 1, enemyCount do
		local enemy = enemies[i]
		local slot = enemyPool[i]
		local extrap = if isActive
			then math.min(now - enemy.receivedAt, MAX_EXTRAPOLATION_SECONDS)
			else 0
		local speedFactor = if bit32.band(enemy.debuffMask, IMMOBILIZE_MASK) ~= 0
			then 0
			elseif
				bit32.band(enemy.debuffMask, MatchTypes.DebuffFlags.CHILL) ~= 0
			then CHILL_EXTRAP_SPEED_FACTOR
			else 1.0
		local sx, sz, syaw = TrackGeometry.sampleTrackXZYaw(
			enemy.distance + extrap * enemy.speed * speedFactor,
			layout
		)

		local preset = EnemyVisualConfig.getPreset(enemy.archetype)
		if
			slot.lastArchetype ~= enemy.archetype
			or slot.lastIsBoss ~= enemy.isBoss
			or slot.lastIsElite ~= enemy.isElite
		then
			slot.lastArchetype = enemy.archetype
			slot.lastIsBoss = enemy.isBoss
			slot.lastIsElite = enemy.isElite

			local bodySize = if enemy.isBoss
				then preset.bossSize
				elseif enemy.isElite then preset.eliteSize
				else preset.normalSize
			slot.part.Shape = preset.partShape
			slot.part.Size = bodySize
			slot.part.Color = if enemy.isBoss then cachedBossColor else preset.bodyColor
			slot.accentPart.Size = if enemy.isBoss
				then preset.bossAccentSize
				elseif enemy.isElite then preset.eliteAccentSize
				else preset.normalAccentSize
			slot.accentPart.Color = if enemy.isElite and not enemy.isBoss
				then EnemyVisualConfig.ELITE_TRIM_COLOR
				else preset.accentColor
			slot.shieldShell.Size = if enemy.isBoss
				then preset.bossShieldSize
				elseif enemy.isElite then preset.eliteShieldSize
				else preset.normalShieldSize
			slot.billboard.StudsOffset = Vector3.new(0, bodySize.Y * 0.65 + 0.75, 0)
		end

		local centerOffsetY = if enemy.isBoss
			then preset.bossCenterOffsetY
			elseif enemy.isElite then preset.eliteCenterOffsetY
			else preset.normalCenterOffsetY
		local accentRelCf = if enemy.isBoss
			then preset.bossAccentCFrame
			elseif enemy.isElite then preset.eliteAccentCFrame
			else preset.normalAccentCFrame
		local bodyCf = CFrame.new(
			origin.X + sx,
			origin.Y + TrackGeometry.TRACK_Y + centerOffsetY,
			origin.Z + sz
		) * CFrame.Angles(0, syaw, 0)
		slot.part.CFrame = bodyCf
		slot.accentPart.CFrame = bodyCf * accentRelCf

		local hasShield = enemy.maxShield > 0 and enemy.shield > 0
		if hasShield then
			slot.shieldShell.CFrame = bodyCf
			slot.lastShieldVisible = true
		elseif slot.lastShieldVisible then
			slot.shieldShell.CFrame = HIDDEN_CFRAME
			slot.lastShieldVisible = false
		end

		if enemy.telegraphProgress > 0 then
			if slot.lastTelegraphProgress ~= enemy.telegraphProgress then
				slot.lastTelegraphProgress = enemy.telegraphProgress
				local diam = 2.6 + enemy.telegraphProgress * 3.8
				slot.telegraphRing.Size = Vector3.new(0.14, diam, diam)
				slot.telegraphRing.Transparency = 0.25 + (1 - enemy.telegraphProgress) * 0.45
			end
			slot.telegraphRing.CFrame = CFrame.new(
				origin.X + sx,
				origin.Y + TrackGeometry.TRACK_Y + 0.18,
				origin.Z + sz
			) * TELEGRAPH_RING_ROT
			slot.lastTelegraphActive = true
		elseif slot.lastTelegraphActive then
			slot.telegraphRing.CFrame = HIDDEN_CFRAME
			slot.lastTelegraphActive = false
			slot.lastTelegraphProgress = 0
		end

		local ratio = if enemy.maxHp > 0 then math.clamp(enemy.hp / enemy.maxHp, 0, 1) else 0
		slot.hpFill.Size = UDim2.fromScale(ratio, 1)

		if hasShield then
			slot.shieldBg.Visible = true
			slot.shieldFill.Size =
				UDim2.fromScale(math.clamp(enemy.shield / enemy.maxShield, 0, 1), 1)
		else
			slot.shieldBg.Visible = false
		end

		if slot.lastDebuffMask ~= enemy.debuffMask or slot.lastShapeBadges ~= shapeBadges then
			slot.lastDebuffMask = enemy.debuffMask
			slot.lastShapeBadges = shapeBadges
			slot.debuffLabel.Text = PlayerSettings.formatDebuffBadges(enemy.debuffMask, shapeBadges)
		end

		local showBar = PlayerSettings.shouldShowEnemyHpBar(
			settings,
			enemy.hp,
			enemy.maxHp,
			enemy.isBoss,
			enemy.shield,
			enemy.maxShield
		)
		slot.billboard.Enabled = showBar
			or (enemy.debuffMask ~= 0 and settings.enemyHealthBars ~= "Off")
		slot.active = true
	end

	for i = enemyCount + 1, #enemyPool do
		local slot = enemyPool[i]
		if slot.active then
			slot.part.CFrame = HIDDEN_CFRAME
			slot.accentPart.CFrame = HIDDEN_CFRAME
			if slot.lastShieldVisible then
				slot.shieldShell.CFrame = HIDDEN_CFRAME
				slot.lastShieldVisible = false
			end
			if slot.lastTelegraphActive then
				slot.telegraphRing.CFrame = HIDDEN_CFRAME
				slot.lastTelegraphActive = false
				slot.lastTelegraphProgress = 0
			end
			slot.billboard.Enabled = false
			slot.active = false
		end
	end

	for i = 1, #shotPool do
		local shotSlot = shotPool[i]
		if shotSlot.active and now >= shotSlot.expiresAt then
			shotSlot.part.CFrame = HIDDEN_CFRAME
			shotSlot.active = false
		end
	end

	for i = 1, #ringPool do
		local rSlot = ringPool[i]
		if rSlot.active then
			local alpha = (now - rSlot.startedAt) / rSlot.duration
			if alpha >= 1 then
				rSlot.part.CFrame = HIDDEN_CFRAME
				rSlot.active = false
			else
				local diam = 1.2 + (rSlot.maxDiameter - 1.2) * alpha
				rSlot.part.Size = Vector3.new(0.14, diam, diam)
				rSlot.part.Transparency = 0.4 + 0.58 * alpha
			end
		end
	end
end

local function enterMatchVisuals(origin: Vector3): ()
	matchTrove:Clean()
	activeOrigin = origin

	local existing = Workspace:FindFirstChild(VISUAL_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = VISUAL_FOLDER_NAME
	folder.Parent = Workspace
	matchTrove:Add(folder)
	visualsRoot = folder

	createUnitSlots(folder)
	createEnemyPool(folder)
	createShotAndRingPools(folder)
	createIndicators(folder)

	visualsActive = true
	refreshBoardAndIndicators()

	matchTrove:Connect(
		RunService.RenderStepped,
		PerfMonitor.wrapDt("BoardVisualController.Render", onRenderStepped)
	)
end

local function exitMatchVisuals(): ()
	visualsActive = false
	visualsRoot = nil
	lastColorblindMode = nil
	unitSlots = {}
	enemyPool = {}
	shotPool = {}
	ringPool = {}
	tileDisruptParts = {}
	tileDisruptMode = {}
	basicShotCounter = 0
	selectionHighlight = nil
	dragTargetHighlight = nil
	rangeRingPart = nil
	avatarMarkerBody = nil
	avatarMarkerRing = nil
	matchTrove:Clean()
end

function BoardVisualController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("BoardVisualController")
end

function BoardVisualController.Start(): ()
	if started then
		return
	end
	started = true

	controllerTrove:Add(
		Charm.subscribe(MatchStateController.matchStateAtom, refreshBoardAndIndicators)
	)
	controllerTrove:Add(
		Charm.subscribe(MatchStateController.selectedTileAtom, refreshBoardAndIndicators)
	)
	controllerTrove:Add(
		Charm.subscribe(MatchStateController.draggingFromTileAtom, refreshBoardAndIndicators)
	)
	controllerTrove:Add(
		Charm.subscribe(MatchStateController.hoveredDragTargetAtom, refreshBoardAndIndicators)
	)
	controllerTrove:Add(Charm.subscribe(SettingsController.settingsAtom, refreshBoardAndIndicators))

	controllerTrove:Add(
		MatchStateController.onShotBatch:Connect(function(shots: { ClientShotEvent })
			for i = 1, #shots do
				spawnShotBeam(shots[i])
			end
		end)
	)

	local function syncSession(): ()
		local session = SessionController.sessionAtom()
		if session.mode == "Match" then
			enterMatchVisuals(session.arenaOrigin)
		else
			exitMatchVisuals()
		end
	end

	controllerTrove:Add(Charm.subscribe(SessionController.sessionAtom, syncSession))
	syncSession()
end

function BoardVisualController.getVisualSummary(): { [string]: any }
	local renderedCount = 0
	for _, slot in pairs(unitSlots) do
		if slot.visible then
			renderedCount += 1
		end
	end
	return {
		active = visualsActive,
		renderedUnitTiles = renderedCount,
		performanceMode = SettingsController.settingsAtom().stackVisuals == "SingleCompact",
	}
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("BoardVisualController", BoardVisualController)
end

return BoardVisualController
