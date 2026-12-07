--!strict
-- Builds the Ticket 02 walkable basic-shape greybox Sky-Carrier HQ, Twilight Lighting,
-- client-local Mothership, Sunset Sun, Bright Moon, and layered blocky Cloud Sea
-- directly from the pure-Luau LobbyLayoutConfig manifest.

local LobbyLayoutConfig = require("./LobbyLayoutConfig")

type Vec3 = LobbyLayoutConfig.Vec3
type ModuleSpec = LobbyLayoutConfig.ModuleSpec
type StairSpec = LobbyLayoutConfig.StairSpec
type RailingSpec = LobbyLayoutConfig.RailingSpec
type ThrusterSpec = LobbyLayoutConfig.ThrusterSpec

local SERVER_FOLDER_NAME = "SkyCarrierLobby"
local CLIENT_FOLDER_NAME = "SkyCarrierClientVisuals"

local LobbyGreyboxBuilder = {}

LobbyGreyboxBuilder.SERVER_FOLDER_NAME = SERVER_FOLDER_NAME
LobbyGreyboxBuilder.CLIENT_FOLDER_NAME = CLIENT_FOLDER_NAME

local function hexColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function toVector3(v: Vec3): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function makePart(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	transparency: number?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = canCollide
	if shape ~= nil then
		part.Shape = shape
	end
	if transparency ~= nil then
		part.Transparency = transparency
	end
	if not canCollide then
		-- Strict WorldAuditCore decor hygiene: zero shadows, queries, or touch overhead
		part.CastShadow = false
		part.CanQuery = false
		part.CanTouch = false
	end
	return part
end

local function attachBoundedSignGui(
	signBoard: Part,
	face: Enum.NormalId,
	text: string,
	accentColor: Color3
): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui_" .. face.Name
	gui.Face = face
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.PixelsPerStud = 24
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.ClipsDescendants = true

	local bg = Instance.new("Frame")
	bg.Name = "Background"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "AccentBar"
	bar.Size = UDim2.fromScale(1, 0.18)
	bar.BackgroundColor3 = accentColor
	bar.BorderSizePixel = 0
	bar.Parent = bg

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Size = UDim2.fromScale(0.94, 0.78)
	label.Position = UDim2.fromScale(0.03, 0.2)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = hexColor3(LobbyLayoutConfig.PALETTE.hq.signText)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = bg

	gui.Parent = signBoard
	return gui
end

function LobbyGreyboxBuilder.applyTwilightLighting(lighting: Lighting): ()
	local cfg = LobbyLayoutConfig.LIGHTING
	pcall(function()
		lighting.PrioritizeLightingQuality = cfg.prioritizeLightingQuality
	end)
	lighting.ClockTime = cfg.clockTime
	lighting.GeographicLatitude = cfg.geographicLatitude
	lighting.Brightness = cfg.brightness
	lighting.ExposureCompensation = cfg.exposureCompensation
	lighting.OutdoorAmbient = hexColor3(cfg.outdoorAmbientHex)
	lighting.Ambient = hexColor3(cfg.ambientHex)
	lighting.ColorShift_Top = hexColor3(cfg.colorShiftTopHex)
	lighting.GlobalShadows = true

	local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere == nil then
		local created = Instance.new("Atmosphere")
		created.Parent = lighting
		atmosphere = created
	end
	if atmosphere ~= nil then
		atmosphere.Density = cfg.atmosphereDensity
		atmosphere.Offset = cfg.atmosphereOffset
		atmosphere.Color = Color3.fromRGB(249, 150, 96)
		atmosphere.Decay = Color3.fromRGB(28, 30, 62)
		atmosphere.Glare = cfg.atmosphereGlare
		atmosphere.Haze = cfg.atmosphereHaze
	end

	local bloom = lighting:FindFirstChildOfClass("BloomEffect")
	if bloom == nil then
		local created = Instance.new("BloomEffect")
		created.Parent = lighting
		bloom = created
	end
	if bloom ~= nil then
		bloom.Enabled = true
		bloom.Intensity = cfg.bloomIntensity
		bloom.Size = cfg.bloomSize
		bloom.Threshold = cfg.bloomThreshold
	end

	-- Disable DepthOfField so the Mothership never blurs out at forced perspective
	for _, child in ipairs(lighting:GetChildren()) do
		if child:IsA("DepthOfFieldEffect") then
			child.Enabled = false
		end
	end
end

local function buildStaircase(stair: StairSpec, parent: Folder): ()
	local stairFolder = Instance.new("Folder")
	stairFolder.Name = stair.id
	stairFolder.Parent = parent

	local fromY = LobbyLayoutConfig.TIERS[stair.fromTier]
	local toY = LobbyLayoutConfig.TIERS[stair.toTier]
	local totalRise = fromY - toY
	local stepRise = totalRise / stair.steps
	local stepDepth = stair.run / stair.steps

	local midColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local accentColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)
	local dirVec = toVector3(stair.dir)
	local centerPos = toVector3(stair.pos)
	local isZRun = math.abs(stair.dir.z) > 0.5

	for i = 1, stair.steps do
		local frac = (i - 0.5) / stair.steps
		local offsetAlong = (frac - 0.5) * stair.run
		local topY = fromY - (i - 1) * stepRise
		local stepHeight = topY - toY
		if stepHeight < 0.25 then
			stepHeight = 0.25
		end
		local stepCenter = Vector3.new(
			centerPos.X + dirVec.X * offsetAlong,
			toY + stepHeight * 0.5,
			centerPos.Z + dirVec.Z * offsetAlong
		)
		local size = if isZRun
			then Vector3.new(stair.width, stepHeight, stepDepth + 0.1)
			else Vector3.new(stepDepth + 0.1, stepHeight, stair.width)

		local stepPart = makePart(
			string.format("Step_%02d", i),
			size,
			CFrame.new(stepCenter),
			midColor,
			Enum.Material.SmoothPlastic,
			true
		)
		stepPart.Parent = stairFolder
	end

	-- Slim cyan side trim bars (decor)
	local halfW = stair.width * 0.5 + 0.3
	for _, side in ipairs({ -1, 1 }) do
		local trimSize = if isZRun
			then Vector3.new(0.4, 0.35, stair.run)
			else Vector3.new(stair.run, 0.35, 0.4)
		local trimPos = if isZRun
			then Vector3.new(centerPos.X + side * halfW, (fromY + toY) * 0.5 + 0.3, centerPos.Z)
			else Vector3.new(
				centerPos.X,
				(fromY + toY) * 0.5 + 0.3,
				centerPos.Z + side * halfW
			)
		local pitchRad = math.atan2(totalRise, stair.run)
		local cf = CFrame.new(trimPos)
		if isZRun then
			cf *= CFrame.Angles(stair.dir.z * pitchRad, 0, 0)
		else
			cf *= CFrame.Angles(0, 0, -stair.dir.x * pitchRad)
		end
		local trim = makePart(
			if side < 0 then "TrimLeft" else "TrimRight",
			trimSize,
			cf,
			accentColor,
			Enum.Material.Neon,
			false
		)
		trim.Parent = stairFolder
	end
end

local function buildRailing(rail: RailingSpec, parent: Folder): ()
	local p0 = toVector3(rail.startPos)
	local p1 = toVector3(rail.endPos)
	local delta = p1 - p0
	local length = delta.Magnitude
	if length < 0.5 then
		return
	end

	local mid = (p0 + p1) * 0.5
	local lookCf = CFrame.lookAt(mid, p1)
	local trimColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local accentColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)

	-- Collidable safety barrier rail
	local barrier = makePart(
		rail.id,
		Vector3.new(0.45, rail.height, length),
		lookCf * CFrame.new(0, rail.height * 0.5, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true
	)
	barrier.Parent = parent

	-- Slim cyan neon top cap (decor)
	local topCap = makePart(
		rail.id .. "_Accent",
		Vector3.new(0.28, 0.22, length),
		lookCf * CFrame.new(0, rail.height + 0.11, 0),
		accentColor,
		Enum.Material.Neon,
		false
	)
	topCap.Parent = parent
end

local function buildHoverThruster(thruster: ThrusterSpec, parent: Folder): ()
	local trimColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local glowColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.thrusterGlow)
	local center = toVector3(thruster.pos)

	local pod = makePart(
		thruster.id .. "_Pod",
		Vector3.new(thruster.height, thruster.radius * 2, thruster.radius * 2),
		CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		nil,
		Enum.PartType.Cylinder
	)
	pod.Parent = parent

	local glowRing = makePart(
		thruster.id .. "_Glow",
		Vector3.new(1.2, thruster.radius * 1.65, thruster.radius * 1.65),
		CFrame.new(center.X, center.Y - thruster.height * 0.5 - 0.6, center.Z)
			* CFrame.Angles(0, 0, math.rad(90)),
		glowColor,
		Enum.Material.Neon,
		false,
		nil,
		Enum.PartType.Cylinder
	)
	glowRing.Parent = parent
end

local function buildGreyboxModule(mod: ModuleSpec, parent: Folder): ()
	local modFolder = Instance.new("Folder")
	modFolder.Name = mod.id
	modFolder.Parent = parent

	local baseCf = CFrame.new(mod.pos.x, mod.pos.y, mod.pos.z)
		* CFrame.Angles(0, math.rad(mod.rotDeg), 0)
	local accentColor = hexColor3(mod.accentHex)
	local midColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local trimColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)

	-- Base footprint pad (walkable)
	local padHeight = 0.4
	local pad = makePart(
		"FootprintPad",
		Vector3.new(mod.size.x, padHeight, mod.size.z),
		baseCf * CFrame.new(0, padHeight * 0.5, 0),
		midColor,
		Enum.Material.SmoothPlastic,
		true
	)
	pad.Parent = modFolder

	-- Distinct accent border strip along the front edge (decor)
	local frontTrim = makePart(
		"AccentStrip",
		Vector3.new(mod.size.x, 0.25, 0.9),
		baseCf * CFrame.new(0, padHeight + 0.125, mod.size.z * 0.5 - 0.45),
		accentColor,
		Enum.Material.Neon,
		false
	)
	frontTrim.Parent = modFolder

	-- Basic-shape silhouette blockout (skip blocking mass on HQ Spawn so avatar spawns cleanly)
	if mod.id ~= "hq_spawn" then
		local massH = math.max(2.5, mod.size.y * 0.55)
		local massW = mod.size.x * 0.65
		local massD = mod.size.z * 0.55
		local mass = makePart(
			"GreyboxMass",
			Vector3.new(massW, massH, massD),
			baseCf * CFrame.new(0, padHeight + massH * 0.5, -mod.size.z * 0.1),
			trimColor,
			Enum.Material.SmoothPlastic,
			true
		)
		mass.Parent = modFolder

		local beacon = makePart(
			"AccentBeacon",
			Vector3.new(massW * 0.85, 0.45, massD * 0.85),
			baseCf * CFrame.new(0, padHeight + massH + 0.225, -mod.size.z * 0.1),
			accentColor,
			Enum.Material.Neon,
			false
		)
		beacon.Parent = modFolder
	end

	-- Bounded overhead placeholder sign board (omit on HQ Spawn to keep Arrival Photo Deck uncluttered)
	if mod.id ~= "hq_spawn" then
		local signWidth = math.clamp(mod.size.x * 0.68, 8, 18)
		local signHeight = 3.2
		local signY = math.max(mod.size.y + 2.2, 8.5)
		local signBoard = makePart(
			"SignBoard",
			Vector3.new(signWidth, signHeight, 0.5),
			baseCf * CFrame.new(0, signY, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			false
		)
		signBoard.Parent = modFolder

		attachBoundedSignGui(signBoard, Enum.NormalId.Front, mod.signText, accentColor)
		attachBoundedSignGui(signBoard, Enum.NormalId.Back, mod.signText, accentColor)
	end
end

function LobbyGreyboxBuilder.buildServerWorld(
	workspaceRef: Workspace,
	lighting: Lighting,
	trove: any?
): Folder
	local existing = workspaceRef:FindFirstChild(SERVER_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	-- Remove default Studio Baseplate & legacy root SpawnLocation so the Sky-Carrier floats cleanly
	local baseplate = workspaceRef:FindFirstChild("Baseplate")
	if baseplate ~= nil and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end
	local legacySpawn = workspaceRef:FindFirstChild("SpawnLocation")
	if legacySpawn ~= nil and legacySpawn:IsA("SpawnLocation") then
		legacySpawn:Destroy()
	end

	LobbyGreyboxBuilder.applyTwilightLighting(lighting)

	local root = Instance.new("Folder")
	root.Name = SERVER_FOLDER_NAME
	root.Parent = workspaceRef
	if trove ~= nil then
		trove:Add(root)
	end

	local deckFolder = Instance.new("Folder")
	deckFolder.Name = "DeckTiers"
	deckFolder.Parent = root

	local trimColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local accentColor = hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)

	for _, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
		local deckPart = makePart(
			slab.id,
			toVector3(slab.size),
			CFrame.new(toVector3(slab.pos)),
			hexColor3(slab.colorHex),
			Enum.Material.SmoothPlastic,
			true
		)
		deckPart.Parent = deckFolder

		-- Underside dark hull trim band for visual thickness
		local hullPart = makePart(
			slab.id .. "_Hull",
			Vector3.new(slab.size.x - 1.5, 2.2, slab.size.z - 1.5),
			CFrame.new(slab.pos.x, slab.pos.y - slab.size.y * 0.5 - 1.1, slab.pos.z),
			trimColor,
			Enum.Material.SmoothPlastic,
			false
		)
		hullPart.Parent = deckFolder
	end

	-- Central cyan sightline runway strips (decor) linking Spawn -> Dais -> Breach Pier
	local runwaySegments = {
		{ name = "Runway_T3", pos = Vector3.new(0, 8.05, 65), size = Vector3.new(3.2, 0.1, 20) },
		{
			name = "Runway_T2_South",
			pos = Vector3.new(0, 4.05, 31),
			size = Vector3.new(3.2, 0.1, 22),
		},
		{
			name = "Runway_T1_North",
			pos = Vector3.new(0, 0.05, -37.5),
			size = Vector3.new(3.2, 0.1, 17),
		},
	}
	for _, seg in ipairs(runwaySegments) do
		local strip = makePart(
			seg.name,
			seg.size,
			CFrame.new(seg.pos),
			accentColor,
			Enum.Material.Neon,
			false
		)
		strip.Parent = deckFolder
	end

	-- Walkable stepped staircases
	local stairsFolder = Instance.new("Folder")
	stairsFolder.Name = "Stairs"
	stairsFolder.Parent = root
	for _, stair in ipairs(LobbyLayoutConfig.STAIRS) do
		buildStaircase(stair, stairsFolder)
	end

	-- Perimeter safety railings
	local railingsFolder = Instance.new("Folder")
	railingsFolder.Name = "Railings"
	railingsFolder.Parent = root
	for _, rail in ipairs(LobbyLayoutConfig.RAILINGS) do
		buildRailing(rail, railingsFolder)
	end

	-- 4 symmetrical corner underside hover-thrusters
	local thrustersFolder = Instance.new("Folder")
	thrustersFolder.Name = "HoverThrusters"
	thrustersFolder.Parent = root
	for _, thruster in ipairs(LobbyLayoutConfig.HOVER_THRUSTERS) do
		buildHoverThruster(thruster, thrustersFolder)
	end

	-- South Arrival Photo Deck framing pylons + HQ SpawnLocation facing North (-Z)
	local arrivalFolder = Instance.new("Folder")
	arrivalFolder.Name = "ArrivalFraming"
	arrivalFolder.Parent = root

	for _, side in ipairs({ -1, 1 }) do
		local pylon = makePart(
			if side < 0 then "PhotoPylon_West" else "PhotoPylon_East",
			Vector3.new(3.2, 14, 3.2),
			CFrame.new(side * 24, 15, 76),
			trimColor,
			Enum.Material.SmoothPlastic,
			true
		)
		pylon.Parent = arrivalFolder

		local pylonGlow = makePart(
			if side < 0 then "PhotoPylonGlow_West" else "PhotoPylonGlow_East",
			Vector3.new(0.5, 12, 0.5),
			CFrame.new(side * 22.3, 15, 76),
			accentColor,
			Enum.Material.Neon,
			false
		)
		pylonGlow.Parent = arrivalFolder
	end

	local spawnMod = LobbyLayoutConfig.getModuleById("hq_spawn")
	local spawnPos = if spawnMod ~= nil then toVector3(spawnMod.pos) else Vector3.new(0, 8, 76)
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "HQSpawnLocation"
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = true
	spawnLoc.Neutral = true
	spawnLoc.Enabled = true
	spawnLoc.Duration = 0
	spawnLoc.Transparency = 1
	spawnLoc.Size = Vector3.new(12, 0.5, 10)
	spawnLoc.CFrame = CFrame.lookAt(
		Vector3.new(spawnPos.X, spawnPos.Y + 0.65, spawnPos.Z),
		Vector3.new(spawnPos.X, spawnPos.Y + 0.65, 0)
	)
	for _, child in ipairs(spawnLoc:GetChildren()) do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	spawnLoc.Parent = arrivalFolder

	-- All 15 color-coded greybox module footprints + bounded overhead signs
	local modulesFolder = Instance.new("Folder")
	modulesFolder.Name = "GreyboxModules"
	modulesFolder.Parent = root
	for _, mod in ipairs(LobbyLayoutConfig.MODULES) do
		buildGreyboxModule(mod, modulesFolder)
	end

	return root
end

function LobbyGreyboxBuilder.buildClientVisuals(workspaceRef: Workspace, trove: any?): Folder
	local existing = workspaceRef:FindFirstChild(CLIENT_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = CLIENT_FOLDER_NAME
	root.Parent = workspaceRef
	if trove ~= nil then
		trove:Add(root)
	end

	local skyCfg = LobbyLayoutConfig.SKYBOX
	local msPal = LobbyLayoutConfig.PALETTE.mothership
	local skyPal = LobbyLayoutConfig.PALETTE.sky

	local hullColor = hexColor3(msPal.hullPrimary)
	local ribColor = hexColor3(msPal.armorRibs)
	local emberColor = hexColor3(msPal.emberAccent)
	local ventColor = hexColor3(msPal.secondaryVent)

	-- 1. Client-local forced-perspective Mothership greybox (~16 anchored decor parts)
	local msFolder = Instance.new("Folder")
	msFolder.Name = "Mothership"
	msFolder.Parent = root

	local msCf = CFrame.new(toVector3(skyCfg.mothership.pos))
		* CFrame.Angles(math.rad(skyCfg.mothership.pitchDeg), 0, 0)

	local msParts: {
		{
			name: string,
			size: Vector3,
			offset: CFrame,
			color: Color3,
			mat: Enum.Material,
			shape: Enum.PartType?,
		}
	} =
		{
			-- Central dreadnought keel & dorsal spire
			{
				name = "CentralKeel",
				size = Vector3.new(54, 22, 86),
				offset = CFrame.new(0, 0, 0),
				color = hullColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			{
				name = "DorsalSpire",
				size = Vector3.new(26, 26, 38),
				offset = CFrame.new(0, 22, -6),
				color = ribColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			{
				name = "ForwardProw",
				size = Vector3.new(32, 14, 34),
				offset = CFrame.new(0, -3, 52),
				color = ribColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			-- Swept 260-stud dual Sanctuary-II style wings
			{
				name = "WingInner_W",
				size = Vector3.new(68, 12, 46),
				offset = CFrame.new(-58, 0, -4) * CFrame.Angles(0, math.rad(-12), math.rad(4)),
				color = hullColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			{
				name = "WingInner_E",
				size = Vector3.new(68, 12, 46),
				offset = CFrame.new(58, 0, -4) * CFrame.Angles(0, math.rad(12), math.rad(-4)),
				color = hullColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			{
				name = "WingOuter_W",
				size = Vector3.new(56, 8, 28),
				offset = CFrame.new(-106, -4, 14) * CFrame.Angles(0, math.rad(-22), math.rad(8)),
				color = ribColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			{
				name = "WingOuter_E",
				size = Vector3.new(56, 8, 28),
				offset = CFrame.new(106, -4, 14) * CFrame.Angles(0, math.rad(22), math.rad(-8)),
				color = ribColor,
				mat = Enum.Material.SmoothPlastic,
				shape = nil,
			},
			-- Molten Crimson-Ember window banks & vents
			{
				name = "WindowBank_W",
				size = Vector3.new(54, 2.4, 2.4),
				offset = CFrame.new(-58, 1, 20) * CFrame.Angles(0, math.rad(-12), math.rad(4)),
				color = emberColor,
				mat = Enum.Material.Neon,
				shape = nil,
			},
			{
				name = "WindowBank_E",
				size = Vector3.new(54, 2.4, 2.4),
				offset = CFrame.new(58, 1, 20) * CFrame.Angles(0, math.rad(12), math.rad(-4)),
				color = emberColor,
				mat = Enum.Material.Neon,
				shape = nil,
			},
			{
				name = "SpireVisor",
				size = Vector3.new(18, 3.2, 2.5),
				offset = CFrame.new(0, 26, 14),
				color = emberColor,
				mat = Enum.Material.Neon,
				shape = nil,
			},
			{
				name = "VentGlow_W",
				size = Vector3.new(26, 2, 2.4),
				offset = CFrame.new(-102, -4, 28) * CFrame.Angles(0, math.rad(-22), math.rad(8)),
				color = ventColor,
				mat = Enum.Material.Neon,
				shape = nil,
			},
			{
				name = "VentGlow_E",
				size = Vector3.new(26, 2, 2.4),
				offset = CFrame.new(102, -4, 28) * CFrame.Angles(0, math.rad(22), math.rad(-8)),
				color = ventColor,
				mat = Enum.Material.Neon,
				shape = nil,
			},
			-- Underside reactor breach core
			{
				name = "ReactorCore",
				size = Vector3.new(4, 28, 28),
				offset = CFrame.new(0, -13, 8) * CFrame.Angles(0, 0, math.rad(90)),
				color = emberColor,
				mat = Enum.Material.Neon,
				shape = Enum.PartType.Cylinder,
			},
		}

	for _, spec in ipairs(msParts) do
		local p = makePart(
			spec.name,
			spec.size,
			msCf * spec.offset,
			spec.color,
			spec.mat,
			false,
			nil,
			spec.shape
		)
		p.Parent = msFolder
	end

	-- Faint crimson-ember breach beam linking Mothership core toward North Breach Pier
	local beamTop = (msCf * CFrame.new(0, -14, 8)).Position
	local beamBot = Vector3.new(0, 6, -70)
	local beamVec = beamTop - beamBot
	local beamLen = beamVec.Magnitude
	local beamMid = (beamTop + beamBot) * 0.5
	local beamCf = CFrame.lookAt(beamMid, beamTop) * CFrame.Angles(math.rad(90), 0, 0)
	local breachBeam = makePart(
		"BreachBeam",
		Vector3.new(beamLen, 3.5, 3.5),
		beamCf * CFrame.Angles(0, 0, math.rad(90)),
		emberColor,
		Enum.Material.Neon,
		false,
		0.65,
		Enum.PartType.Cylinder
	)
	breachBeam.Parent = msFolder

	-- 2. Low Sunset Sun (NW horizon) & High Bright Moon (NE upper sky)
	local celestials = Instance.new("Folder")
	celestials.Name = "Celestials"
	celestials.Parent = root

	local sunDiam = skyCfg.sunsetSun.radius * 2
	local sunsetSun = makePart(
		"SunsetSun",
		Vector3.new(sunDiam, sunDiam, sunDiam),
		CFrame.new(toVector3(skyCfg.sunsetSun.pos)),
		hexColor3(skyCfg.sunsetSun.colorHex),
		Enum.Material.Neon,
		false,
		nil,
		Enum.PartType.Ball
	)
	sunsetSun.Parent = celestials

	local moonDiam = skyCfg.brightMoon.radius * 2
	local brightMoon = makePart(
		"BrightMoon",
		Vector3.new(moonDiam, moonDiam, moonDiam),
		CFrame.new(toVector3(skyCfg.brightMoon.pos)),
		hexColor3(skyCfg.brightMoon.colorHex),
		Enum.Material.Neon,
		false,
		nil,
		Enum.PartType.Ball
	)
	brightMoon.Parent = celestials

	-- 3. Layered blocky Cloud Sea below (Y = -44 to -64)
	local cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "CloudSea"
	cloudFolder.Parent = root

	local cloudTopColor = hexColor3(skyPal.cloudTop)
	local cloudUnderColor = hexColor3(skyPal.cloudUnderside)

	local cloudShelves = {
		{ x = -220, y = -46, z = -220, w = 130, h = 10, d = 90 },
		{ x = -70, y = -48, z = -230, w = 140, h = 12, d = 95 },
		{ x = 90, y = -47, z = -210, w = 135, h = 10, d = 90 },
		{ x = 230, y = -50, z = -190, w = 120, h = 12, d = 85 },
		{ x = -210, y = -45, z = -90, w = 125, h = 10, d = 100 },
		{ x = -50, y = -52, z = -100, w = 150, h = 12, d = 110 },
		{ x = 110, y = -49, z = -85, w = 140, h = 10, d = 100 },
		{ x = 240, y = -46, z = -60, w = 120, h = 10, d = 95 },
		{ x = -220, y = -48, z = 40, w = 130, h = 12, d = 105 },
		{ x = -60, y = -54, z = 30, w = 145, h = 12, d = 115 },
		{ x = 95, y = -51, z = 45, w = 140, h = 12, d = 105 },
		{ x = 235, y = -47, z = 65, w = 125, h = 10, d = 95 },
		{ x = -160, y = -50, z = 160, w = 135, h = 12, d = 95 },
		{ x = 0, y = -48, z = 170, w = 160, h = 10, d = 100 },
		{ x = 165, y = -52, z = 160, w = 135, h = 12, d = 95 },
	}

	for idx, shelf in ipairs(cloudShelves) do
		local topPart = makePart(
			string.format("CloudTop_%02d", idx),
			Vector3.new(shelf.w, shelf.h * 0.45, shelf.d),
			CFrame.new(shelf.x, shelf.y + shelf.h * 0.25, shelf.z),
			cloudTopColor,
			Enum.Material.SmoothPlastic,
			false
		)
		topPart.Parent = cloudFolder

		local underPart = makePart(
			string.format("CloudUnder_%02d", idx),
			Vector3.new(shelf.w * 0.92, shelf.h * 0.65, shelf.d * 0.92),
			CFrame.new(shelf.x, shelf.y - shelf.h * 0.3, shelf.z),
			cloudUnderColor,
			Enum.Material.SmoothPlastic,
			false
		)
		underPart.Parent = cloudFolder
	end

	return root
end

return LobbyGreyboxBuilder
