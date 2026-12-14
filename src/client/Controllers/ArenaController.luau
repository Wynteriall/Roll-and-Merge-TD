--!strict
-- Generates the stylized Sky-Carrier 3D combat deck, armored oval track,
-- active/dormant 6x3 tactical grids, corner energy pylons, and fixed tactical camera.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local PerfUtil = require("@game/ReplicatedStorage/Shared/Devkit/PerfUtil")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local LobbyWorldBuilder = require("@game/ReplicatedStorage/Shared/Modules/LobbyWorldBuilder")
local TrackGeometry = require("@game/ReplicatedStorage/Shared/Modules/TrackGeometry")

local SessionController = require("./SessionController")

local ARENA_FOLDER_NAME = "RollAndMergeArena"
local ACTIVE_TILE_TAG = "ActiveGridTile"
local TRACK_SEGMENT_SAMPLES = 72
local MATCH_CC_NAME = "MatchArenaColorCorrection"

-- Stylized Sky-Carrier Twilight Palette (aligned with docs/design/visuals/art-direction.md)
local PALETTE = table.freeze({
	hullDark = Color3.fromRGB(24, 31, 44),
	deckBase = Color3.fromRGB(38, 48, 66),
	deckRecess = Color3.fromRGB(28, 36, 51),
	armorTrim = Color3.fromRGB(62, 76, 98),
	trackSurface = Color3.fromRGB(34, 41, 56),
	trackCurb = Color3.fromRGB(48, 60, 80),
	activeTileA = Color3.fromRGB(30, 44, 64),
	activeTileB = Color3.fromRGB(36, 52, 75),
	dormantTileA = Color3.fromRGB(23, 28, 39),
	dormantTileB = Color3.fromRGB(27, 33, 45),
	cyanGlow = Color3.fromRGB(72, 216, 255),
	cyanMuted = Color3.fromRGB(42, 118, 152),
	amberGlow = Color3.fromRGB(255, 179, 71),
	hazardAmber = Color3.fromRGB(232, 158, 44),
	cloudWarm = Color3.fromRGB(118, 108, 146),
	cloudDeep = Color3.fromRGB(64, 68, 102),
})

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
	canQuery: boolean,
	material: Enum.Material?,
	transparency: number?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = canQuery
	part.CastShadow = false
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	if transparency ~= nil then
		part.Transparency = transparency
	end
	return part
end

local function makeWedge(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanTouch = false
	wedge.CanQuery = false
	wedge.CastShadow = false
	wedge.Material = material or Enum.Material.Metal
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	return wedge
end

local function applyMatchLighting(): ()
	LobbyWorldBuilder.applyTwilightLighting(Lighting)

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom ~= nil then
		bloom.Enabled = true
		bloom.Intensity = 0.52
		bloom.Size = 22
		bloom.Threshold = 1.12
	end

	local existingCc = Lighting:FindFirstChild(MATCH_CC_NAME)
	if existingCc ~= nil then
		existingCc:Destroy()
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = MATCH_CC_NAME
	cc.Brightness = 0.02
	cc.Contrast = 0.08
	cc.Saturation = 0.1
	cc.TintColor = Color3.fromRGB(244, 248, 255)
	cc.Parent = Lighting
	matchTrove:Add(cc)
end

local function buildCarrierDeckShell(arenaOrigin: Vector3, parent: Folder): ()
	local hullFolder = Instance.new("Folder")
	hullFolder.Name = "CarrierHull"
	hullFolder.Parent = parent

	-- Main armored deck platform (top sits flush at Y = 0.25)
	local deckWidth = 50
	local deckDepth = 52
	makeStaticPart(
		"MainDeck",
		Vector3.new(deckWidth, 1.8, deckDepth),
		CFrame.new(arenaOrigin + Vector3.new(0, -0.65, 0)),
		PALETTE.deckBase,
		false,
		Enum.Material.Metal
	).Parent =
		hullFolder

	-- Heavy armored under-hull keel for strong 3D volume from oblique camera
	makeStaticPart(
		"HullKeel",
		Vector3.new(deckWidth - 4, 4.4, deckDepth - 4),
		CFrame.new(arenaOrigin + Vector3.new(0, -3.7, 0)),
		PALETTE.hullDark,
		false,
		Enum.Material.DiamondPlate
	).Parent =
		hullFolder

	-- Raised outer armor rim trim along the four deck edges
	local rimSpecs = {
		{
			name = "RimNorth",
			size = Vector3.new(deckWidth + 1.4, 0.55, 1.2),
			offset = Vector3.new(0, 0.22, -deckDepth * 0.5 - 0.3),
		},
		{
			name = "RimSouth",
			size = Vector3.new(deckWidth + 1.4, 0.55, 1.2),
			offset = Vector3.new(0, 0.22, deckDepth * 0.5 + 0.3),
		},
		{
			name = "RimWest",
			size = Vector3.new(1.2, 0.55, deckDepth + 1.4),
			offset = Vector3.new(-deckWidth * 0.5 - 0.3, 0.22, 0),
		},
		{
			name = "RimEast",
			size = Vector3.new(1.2, 0.55, deckDepth + 1.4),
			offset = Vector3.new(deckWidth * 0.5 + 0.3, 0.22, 0),
		},
	}
	for _, spec in ipairs(rimSpecs) do
		makeStaticPart(
			spec.name,
			spec.size,
			CFrame.new(arenaOrigin + spec.offset),
			PALETTE.armorTrim,
			false,
			Enum.Material.Metal
		).Parent =
			hullFolder
	end

	-- Recessed inner tactical pit plate beneath the 6x3 grids
	makeStaticPart(
		"CenterTacticalPit",
		Vector3.new(30.4, 0.24, 31.4),
		CFrame.new(arenaOrigin + Vector3.new(0, 0.2, 0)),
		PALETTE.deckRecess,
		false,
		Enum.Material.DiamondPlate
	).Parent =
		hullFolder

	-- Cantilevered carrier wing struts & thruster nacelles on West/East flanks
	for _, sideX in ipairs({ -1, 1 }) do
		for _, wingZ in ipairs({ -12.5, 12.5 }) do
			local tag = (if sideX < 0 then "W" else "E") .. (if wingZ < 0 then "N" else "S")
			makeStaticPart(
				"WingStrut_" .. tag,
				Vector3.new(9.5, 1.1, 6.2),
				CFrame.new(arenaOrigin + Vector3.new(sideX * (deckWidth * 0.5 + 4.4), -0.9, wingZ)),
				PALETTE.armorTrim,
				false,
				Enum.Material.Metal
			).Parent =
				hullFolder

			makeStaticPart(
				"WingTipLight_" .. tag,
				Vector3.new(0.45, 0.35, 4.4),
				CFrame.new(arenaOrigin + Vector3.new(sideX * (deckWidth * 0.5 + 9.2), -0.75, wingZ)),
				PALETTE.amberGlow,
				false,
				Enum.Material.Neon
			).Parent =
				hullFolder

			makeStaticPart(
				"ThrusterPod_" .. tag,
				Vector3.new(4.2, 2.4, 4.2),
				CFrame.new(arenaOrigin + Vector3.new(sideX * (deckWidth * 0.5 + 2.8), -2.6, wingZ)),
				PALETTE.hullDark,
				false,
				Enum.Material.DiamondPlate
			).Parent =
				hullFolder
		end

		-- Angled deck blast shields along outer side deck
		makeWedge(
			"BlastShield_" .. (if sideX < 0 then "W" else "E"),
			Vector3.new(10.5, 2.2, 1.8),
			CFrame.new(arenaOrigin + Vector3.new(sideX * (deckWidth * 0.5 - 0.5), 1.35, 0))
				* CFrame.Angles(0, if sideX < 0 then math.pi * 0.5 else -math.pi * 0.5, 0),
			PALETTE.armorTrim,
			Enum.Material.Metal
		).Parent =
			hullFolder
	end

	-- Fore/Aft flight deck extensions with hazard trim & landing bracket pads
	for _, sideZ in ipairs({ -1, 1 }) do
		local tag = if sideZ < 0 then "North" else "South"
		local padZ = sideZ * (deckDepth * 0.5 + 4.6)

		makeStaticPart(
			"LandingDeck_" .. tag,
			Vector3.new(24, 1.4, 9.2),
			CFrame.new(arenaOrigin + Vector3.new(0, -0.55, padZ)),
			PALETTE.deckBase,
			false,
			Enum.Material.Concrete
		).Parent =
			hullFolder

		makeStaticPart(
			"HazardStrip_" .. tag,
			Vector3.new(22.4, 0.12, 0.7),
			CFrame.new(arenaOrigin + Vector3.new(0, 0.21, sideZ * (deckDepth * 0.5 + 0.8))),
			PALETTE.hazardAmber,
			false,
			Enum.Material.SmoothPlastic
		).Parent =
			hullFolder

		-- Subtle landing pad center cross bars
		makeStaticPart(
			"PadMarkH_" .. tag,
			Vector3.new(7.0, 0.08, 0.45),
			CFrame.new(arenaOrigin + Vector3.new(0, 0.19, padZ + sideZ * 0.6)),
			PALETTE.armorTrim,
			false,
			Enum.Material.SmoothPlastic
		).Parent =
			hullFolder

		makeStaticPart(
			"PadMarkV_" .. tag,
			Vector3.new(0.45, 0.08, 4.6),
			CFrame.new(arenaOrigin + Vector3.new(0, 0.19, padZ + sideZ * 0.6)),
			PALETTE.armorTrim,
			false,
			Enum.Material.SmoothPlastic
		).Parent =
			hullFolder
	end

	-- Twilight cloud sea slabs below the floating carrier for altitude depth
	local cloudsFolder = Instance.new("Folder")
	cloudsFolder.Name = "TwilightCloudSea"
	cloudsFolder.Parent = hullFolder

	local cloudSpecs = {
		{ x = -48, y = -18, z = -34, sx = 46, sy = 4.5, sz = 32, warm = true },
		{ x = 52, y = -16, z = -26, sx = 48, sy = 4.2, sz = 36, warm = true },
		{ x = -54, y = -21, z = 24, sx = 44, sy = 5.0, sz = 34, warm = false },
		{ x = 48, y = -20, z = 30, sx = 46, sy = 4.6, sz = 32, warm = false },
		{ x = 0, y = -24, z = -54, sx = 72, sy = 5.5, sz = 36, warm = true },
		{ x = 0, y = -26, z = 54, sx = 68, sy = 5.5, sz = 34, warm = false },
	}
	for idx, c in ipairs(cloudSpecs) do
		makeStaticPart(
			string.format("CloudBank_%02d", idx),
			Vector3.new(c.sx, c.sy, c.sz),
			CFrame.new(arenaOrigin + Vector3.new(c.x, c.y, c.z)),
			if c.warm then PALETTE.cloudWarm else PALETTE.cloudDeep,
			false,
			Enum.Material.SmoothPlastic,
			0.35
		).Parent =
			cloudsFolder
	end
end

local function buildCornerPylons(arenaOrigin: Vector3, parent: Folder): ()
	local pylonsFolder = Instance.new("Folder")
	pylonsFolder.Name = "CornerEnergyPylons"
	pylonsFolder.Parent = parent

	local cornerCoords = {
		{ name = "PylonNW", x = -21.6, z = -21.8 },
		{ name = "PylonNE", x = 21.6, z = -21.8 },
		{ name = "PylonSW", x = -21.6, z = 21.8 },
		{ name = "PylonSE", x = 21.6, z = 21.8 },
	}

	for _, corner in ipairs(cornerCoords) do
		local pFolder = Instance.new("Folder")
		pFolder.Name = corner.name
		pFolder.Parent = pylonsFolder

		local basePos = arenaOrigin + Vector3.new(corner.x, 0.25, corner.z)

		-- Armored stepped plinth
		makeStaticPart(
			"PlinthLower",
			Vector3.new(4.2, 0.9, 4.2),
			CFrame.new(basePos + Vector3.new(0, 0.45, 0)),
			PALETTE.hullDark,
			false,
			Enum.Material.DiamondPlate
		).Parent =
			pFolder

		makeStaticPart(
			"PlinthUpper",
			Vector3.new(3.2, 0.65, 3.2),
			CFrame.new(basePos + Vector3.new(0, 1.22, 0)),
			PALETTE.armorTrim,
			false,
			Enum.Material.Metal
		).Parent =
			pFolder

		-- Glowing amber energy core column
		local corePart = makeStaticPart(
			"EnergyCore",
			Vector3.new(1.55, 3.3, 1.55),
			CFrame.new(basePos + Vector3.new(0, 3.15, 0)),
			PALETTE.amberGlow,
			false,
			Enum.Material.Neon
		)
		corePart.Parent = pFolder

		local coreLight = Instance.new("PointLight")
		coreLight.Color = PALETTE.amberGlow
		coreLight.Brightness = 1.4
		coreLight.Range = 20
		coreLight.Shadows = false
		coreLight.Parent = corePart

		-- 4 vertical steel cage struts framing the glowing core
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				makeStaticPart(
					"CageStrut",
					Vector3.new(0.45, 3.55, 0.45),
					CFrame.new(basePos + Vector3.new(sx * 1.15, 3.2, sz * 1.15)),
					PALETTE.armorTrim,
					false,
					Enum.Material.Metal
				).Parent =
					pFolder
			end
		end

		-- Upper armored crown + beacon spire
		makeStaticPart(
			"Crown",
			Vector3.new(3.0, 0.65, 3.0),
			CFrame.new(basePos + Vector3.new(0, 5.15, 0)),
			PALETTE.armorTrim,
			false,
			Enum.Material.Metal
		).Parent =
			pFolder

		makeStaticPart(
			"BeaconTip",
			Vector3.new(0.55, 0.75, 0.55),
			CFrame.new(basePos + Vector3.new(0, 5.82, 0)),
			PALETTE.amberGlow,
			false,
			Enum.Material.Neon
		).Parent =
			pFolder
	end
end

local function buildArmoredOvalTrack(arenaOrigin: Vector3, parent: Folder): ()
	local trackFolder = Instance.new("Folder")
	trackFolder.Name = "OvalTrack"
	trackFolder.Parent = parent

	local loopLen = TrackGeometry.getLoopLength()
	local segStep = loopLen / TRACK_SEGMENT_SAMPLES
	local halfTrack = TrackGeometry.TRACK_WIDTH * 0.5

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

		-- Armored concrete/metal roadway slab
		makeStaticPart(
			string.format("TrackSeg_%02d", i + 1),
			Vector3.new(TrackGeometry.TRACK_WIDTH, 0.2, segLen),
			cf,
			PALETTE.trackSurface,
			false,
			Enum.Material.Concrete
		).Parent =
			trackFolder

		-- Inner curb wall (+X in lookAt frame points right -> inward for clockwise loop)
		local innerCurbCf = cf * CFrame.new(halfTrack + 0.22, 0.22, 0)
		makeStaticPart(
			string.format("InnerCurb_%02d", i + 1),
			Vector3.new(0.46, 0.44, segLen + 0.12),
			innerCurbCf,
			PALETTE.trackCurb,
			false,
			Enum.Material.Metal
		).Parent =
			trackFolder

		-- Outer curb wall (-X in lookAt frame points left -> outward for clockwise loop)
		local outerCurbCf = cf * CFrame.new(-(halfTrack + 0.24), 0.26, 0)
		makeStaticPart(
			string.format("OuterCurb_%02d", i + 1),
			Vector3.new(0.5, 0.52, segLen + 0.15),
			outerCurbCf,
			PALETTE.trackCurb,
			false,
			Enum.Material.Metal
		).Parent =
			trackFolder

		-- Segmented glowing cyan outer energy rail
		if (i % 2) == 0 then
			local railCf = cf * CFrame.new(-(halfTrack + 0.24), 0.68, 0)
			makeStaticPart(
				string.format("CyanRail_%02d", i + 1),
				Vector3.new(0.18, 0.16, segLen * 0.85),
				railCf,
				PALETTE.cyanGlow,
				false,
				Enum.Material.Neon
			).Parent =
				trackFolder
		end

		-- Periodic steel stanchion post along outer rail
		if (i % 4) == 0 then
			local postCf = cf * CFrame.new(-(halfTrack + 0.26), 0.52, 0)
			makeStaticPart(
				string.format("RailPost_%02d", i + 1),
				Vector3.new(0.32, 0.72, 0.32),
				postCf,
				PALETTE.armorTrim,
				false,
				Enum.Material.Metal
			).Parent =
				trackFolder
		end

		-- Warm amber directional chevrons inlaid on road surface showing enemy flow
		if (i % 9) == 3 then
			local chevLeft = cf * CFrame.new(-0.48, 0.12, 0.12) * CFrame.Angles(0, math.rad(-32), 0)
			local chevRight = cf * CFrame.new(0.48, 0.12, 0.12) * CFrame.Angles(0, math.rad(32), 0)
			makeStaticPart(
				string.format("ChevronL_%02d", i + 1),
				Vector3.new(0.26, 0.05, 1.35),
				chevLeft,
				PALETTE.amberGlow,
				false,
				Enum.Material.Neon
			).Parent =
				trackFolder
			makeStaticPart(
				string.format("ChevronR_%02d", i + 1),
				Vector3.new(0.26, 0.05, 1.35),
				chevRight,
				PALETTE.amberGlow,
				false,
				Enum.Material.Neon
			).Parent =
				trackFolder
		end
	end
end

local function buildGridFrame(
	name: string,
	centerPos: Vector3,
	width: number,
	depth: number,
	color: Color3,
	material: Enum.Material,
	parent: Folder
): ()
	local frameFolder = Instance.new("Folder")
	frameFolder.Name = name
	frameFolder.Parent = parent

	local thickness = 0.24
	local height = 0.14
	local halfW = width * 0.5 + thickness * 0.5
	local halfD = depth * 0.5 + thickness * 0.5

	makeStaticPart(
		"FrameNorth",
		Vector3.new(width + thickness * 2, height, thickness),
		CFrame.new(centerPos + Vector3.new(0, 0, -halfD)),
		color,
		false,
		material
	).Parent =
		frameFolder
	makeStaticPart(
		"FrameSouth",
		Vector3.new(width + thickness * 2, height, thickness),
		CFrame.new(centerPos + Vector3.new(0, 0, halfD)),
		color,
		false,
		material
	).Parent =
		frameFolder
	makeStaticPart(
		"FrameWest",
		Vector3.new(thickness, height, depth),
		CFrame.new(centerPos + Vector3.new(-halfW, 0, 0)),
		color,
		false,
		material
	).Parent =
		frameFolder
	makeStaticPart(
		"FrameEast",
		Vector3.new(thickness, height, depth),
		CFrame.new(centerPos + Vector3.new(halfW, 0, 0)),
		color,
		false,
		material
	).Parent =
		frameFolder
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

	buildCarrierDeckShell(arenaOrigin, folder)
	buildCornerPylons(arenaOrigin, folder)
	buildArmoredOvalTrack(arenaOrigin, folder)

	-- Glowing tactical midline divider between Active and Dormant 6x3 grids
	local dividerWidth = GameConfig.GRID_COLS * TrackGeometry.TILE_STEP
	makeStaticPart(
		"MidlineDivider",
		Vector3.new(dividerWidth + 0.6, 0.2, 0.5),
		CFrame.new(arenaOrigin + Vector3.new(0, 0.36, 0)),
		PALETTE.armorTrim,
		false,
		Enum.Material.Metal
	).Parent =
		folder

	makeStaticPart(
		"MidlineGlow",
		Vector3.new(dividerWidth, 0.08, 0.14),
		CFrame.new(arenaOrigin + Vector3.new(0, 0.47, 0)),
		PALETTE.cyanGlow,
		false,
		Enum.Material.Neon
	).Parent =
		folder

	local gridWidth = GameConfig.GRID_COLS * TrackGeometry.TILE_STEP - TrackGeometry.TILE_GAP + 0.45
	local gridDepth = GameConfig.GRID_ROWS * TrackGeometry.TILE_STEP - TrackGeometry.TILE_GAP + 0.45
	local gridCenterZ = TrackGeometry.GRID_ROW_START_Z
		+ ((GameConfig.GRID_ROWS - 1) * TrackGeometry.TILE_STEP) * 0.5

	-- Active Solo 6x3 grid (raycastable, CollectionService tagged)
	local activeFolder = Instance.new("Folder")
	activeFolder.Name = "ActiveGrid"
	activeFolder.Parent = folder

	buildGridFrame(
		"ActiveGridGlowFrame",
		arenaOrigin + Vector3.new(0, TrackGeometry.GRID_Y + 0.16, gridCenterZ),
		gridWidth,
		gridDepth,
		PALETTE.cyanGlow,
		Enum.Material.Neon,
		activeFolder
	)

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local pos = TrackGeometry.getTilePosition("Active", tileIdx)
		local isCheckerAlt = ((pos.col + pos.row) % 2) == 0
		local tileColor = if isCheckerAlt then PALETTE.activeTileA else PALETTE.activeTileB
		local tilePart = makeStaticPart(
			string.format("ActiveTile_%02d", tileIdx),
			Vector3.new(TrackGeometry.TILE_SIZE, 0.4, TrackGeometry.TILE_SIZE),
			CFrame.new(arenaOrigin + Vector3.new(pos.x, pos.y, pos.z)),
			tileColor,
			true,
			Enum.Material.Metal
		)
		PerfUtil.setAttributeIfChanged(tilePart, "TileIndex", tileIdx)
		PerfUtil.setAttributeIfChanged(tilePart, "IsInteractable", true)
		CollectionService:AddTag(tilePart, ACTIVE_TILE_TAG)

		local outline = Instance.new("SelectionBox")
		outline.Name = "TileBorder"
		outline.Adornee = tilePart
		outline.LineThickness = 0.035
		outline.Color3 = PALETTE.cyanGlow
		outline.Transparency = 0.25
		outline.SurfaceTransparency = 1
		outline.Parent = tilePart

		tilePart.Parent = activeFolder
	end

	-- Dormant opposing 6x3 grid (co-op layout placeholder)
	local dormantFolder = Instance.new("Folder")
	dormantFolder.Name = "DormantGrid"
	dormantFolder.Parent = folder

	buildGridFrame(
		"DormantGridFrame",
		arenaOrigin + Vector3.new(0, TrackGeometry.GRID_Y + 0.08, -gridCenterZ),
		gridWidth,
		gridDepth,
		PALETTE.cyanMuted,
		Enum.Material.Metal,
		dormantFolder
	)

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local pos = TrackGeometry.getTilePosition("Dormant", tileIdx)
		local isCheckerAlt = ((pos.col + pos.row) % 2) == 0
		local tileColor = if isCheckerAlt then PALETTE.dormantTileA else PALETTE.dormantTileB
		local tilePart = makeStaticPart(
			string.format("DormantTile_%02d", tileIdx),
			Vector3.new(TrackGeometry.TILE_SIZE, 0.3, TrackGeometry.TILE_SIZE),
			CFrame.new(arenaOrigin + Vector3.new(pos.x, pos.y - 0.05, pos.z)),
			tileColor,
			false,
			Enum.Material.Metal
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

	applyMatchLighting()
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
	LobbyWorldBuilder.applyTwilightLighting(Lighting)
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
