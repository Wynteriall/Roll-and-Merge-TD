--!strict
-- Ticket 08 (Client): Production forced-perspective Thanos-style (Sanctuary II) Mothership,
-- Sunset Sun & Bright Moon celestials, and layered blocky sunset-lit Cloud Sea with drift metadata.
-- All parts are client-local, anchored, CanCollide/CastShadow/CanQuery/CanTouch = false.

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyBuildKit = require("./LobbyBuildKit")

export type CloudDrifter = {
	part: Part,
	baseX: number,
	baseY: number,
	baseZ: number,
	phase: number,
	speedMul: number,
}

export type ClientVisualsResult = {
	root: Folder,
	cloudDrifters: { CloudDrifter },
}

local LobbySkyboxBuilder = {}

local function buildProductionMothership(root: Folder): ()
	local skyCfg = LobbyLayoutConfig.SKYBOX
	local msPal = LobbyLayoutConfig.PALETTE.mothership

	local hullColor = LobbyBuildKit.hexColor3(msPal.hullPrimary)
	local ribColor = LobbyBuildKit.hexColor3(msPal.armorRibs)
	local emberColor = LobbyBuildKit.hexColor3(msPal.emberAccent)
	local ventColor = LobbyBuildKit.hexColor3(msPal.secondaryVent)

	local msFolder = Instance.new("Folder")
	msFolder.Name = "Mothership"
	msFolder.Parent = root

	local msCf = CFrame.new(LobbyBuildKit.toVector3(skyCfg.mothership.pos))
		* CFrame.Angles(math.rad(skyCfg.mothership.pitchDeg), 0, 0)

	-- 1. Central Dreadnought Keel, Faceted Bow Prow & Tiered Dorsal Command Spire (12 parts)
	LobbyBuildKit.makePart(
		"CentralKeel",
		Vector3.new(54, 20, 88),
		msCf,
		hullColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	LobbyBuildKit.makePart(
		"KeelArmorTop",
		Vector3.new(44, 6, 72),
		msCf * CFrame.new(0, 12, -4),
		ribColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	LobbyBuildKit.makePart(
		"KeelUndersideBelly",
		Vector3.new(38, 8, 62),
		msCf * CFrame.new(0, -12, 4),
		ribColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	LobbyBuildKit.makePart(
		"ForwardProwCenter",
		Vector3.new(28, 14, 34),
		msCf * CFrame.new(0, -2, 54),
		ribColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)

	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "W" else "E"
		LobbyBuildKit.makeWedge(
			"ForwardProwCheek_" .. tag,
			Vector3.new(12, 13, 30),
			msCf * CFrame.new(side * 19, -2, 48) * CFrame.Angles(0, side * math.rad(-14), 0),
			hullColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
	end

	LobbyBuildKit.makePart(
		"DorsalSpireBase",
		Vector3.new(30, 14, 42),
		msCf * CFrame.new(0, 19, -6),
		hullColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	LobbyBuildKit.makePart(
		"DorsalSpireTower",
		Vector3.new(20, 16, 26),
		msCf * CFrame.new(0, 32, -8),
		ribColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "W" else "E"
		LobbyBuildKit.makePart(
			"SpireCrownFin_" .. tag,
			Vector3.new(3.2, 14, 18),
			msCf * CFrame.new(side * 12, 34, -10) * CFrame.Angles(0, 0, side * math.rad(-10)),
			hullColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
	end
	LobbyBuildKit.makeNeonStrip(
		"SpireVisorUpper",
		Vector3.new(16, 2.4, 2.2),
		msCf * CFrame.new(0, 35, 5.5),
		emberColor,
		msFolder
	)
	LobbyBuildKit.makeNeonStrip(
		"SpireVisorLower",
		Vector3.new(22, 2.0, 2.2),
		msCf * CFrame.new(0, 22, 15.5),
		emberColor,
		msFolder
	)

	-- 2. Swept 260-stud Sanctuary-II Dual Wings, Armor Ribs, Blade Spurs & Under-Pods (12 parts)
	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "W" else "E"
		LobbyBuildKit.makePart(
			"WingInner_" .. tag,
			Vector3.new(66, 12, 46),
			msCf
				* CFrame.new(side * 56, 0, -4)
				* CFrame.Angles(0, side * math.rad(12), side * math.rad(-4)),
			hullColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
		LobbyBuildKit.makePart(
			"WingArmorRib_" .. tag,
			Vector3.new(62, 4.5, 16),
			msCf
				* CFrame.new(side * 56, 7.5, -6)
				* CFrame.Angles(0, side * math.rad(12), side * math.rad(-4)),
			ribColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
		LobbyBuildKit.makePart(
			"WingMid_" .. tag,
			Vector3.new(52, 8.5, 30),
			msCf
				* CFrame.new(side * 98, -3, 11)
				* CFrame.Angles(0, side * math.rad(20), side * math.rad(-7)),
			ribColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
		LobbyBuildKit.makePart(
			"WingOuter_" .. tag,
			Vector3.new(34, 6.0, 18),
			msCf
				* CFrame.new(side * 124, -6, 24)
				* CFrame.Angles(0, side * math.rad(26), side * math.rad(-10)),
			hullColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
		LobbyBuildKit.makeWedge(
			"WingSpur_" .. tag,
			Vector3.new(10, 5.0, 24),
			msCf * CFrame.new(side * 116, -5, 34) * CFrame.Angles(0, side * math.rad(18), 0),
			ribColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
		LobbyBuildKit.makePart(
			"UnderPod_" .. tag,
			Vector3.new(18, 7.0, 26),
			msCf * CFrame.new(side * 46, -9, 6) * CFrame.Angles(0, side * math.rad(10), 0),
			ribColor,
			Enum.Material.SmoothPlastic,
			false,
			msFolder
		)
	end

	-- 3. Molten Crimson-Ember Window Banks & Warm Ember Secondary Vents (10 parts)
	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "W" else "E"
		LobbyBuildKit.makeNeonStrip(
			"WindowBankInner_" .. tag,
			Vector3.new(52, 2.2, 2.2),
			msCf
				* CFrame.new(side * 56, 1.2, 19.5)
				* CFrame.Angles(0, side * math.rad(12), side * math.rad(-4)),
			emberColor,
			msFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"WindowBankMid_" .. tag,
			Vector3.new(36, 1.9, 2.0),
			msCf
				* CFrame.new(side * 96, -2.6, 26.5)
				* CFrame.Angles(0, side * math.rad(20), side * math.rad(-7)),
			emberColor,
			msFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"KeelFlankWindow_" .. tag,
			Vector3.new(2.0, 2.4, 38),
			msCf * CFrame.new(side * 27.5, 2.0, 12),
			emberColor,
			msFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"VentGlowOuter_" .. tag,
			Vector3.new(20, 1.8, 2.0),
			msCf
				* CFrame.new(side * 120, -6.2, 33.5)
				* CFrame.Angles(0, side * math.rad(26), side * math.rad(-10)),
			ventColor,
			msFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"RearEngineGlow_" .. tag,
			Vector3.new(16, 4.5, 2.2),
			msCf * CFrame.new(side * 16, 0, -44.5),
			ventColor,
			msFolder
		)
	end

	-- 4. Underside Reactor Core & Dual-Layer Breach Beam aligned to North Breach Pier (5 parts)
	-- Total Mothership part count = 12 + 12 + 10 + 5 = 39 anchored parts (within 30-45 budget)
	LobbyBuildKit.makeCylinder(
		"ReactorHousingRing",
		4.5,
		34,
		msCf * CFrame.new(0, -14, 8),
		hullColor,
		Enum.Material.SmoothPlastic,
		false,
		msFolder
	)
	LobbyBuildKit.makeCylinder(
		"ReactorOuterRing",
		3.6,
		27,
		msCf * CFrame.new(0, -15.5, 8),
		ventColor,
		Enum.Material.Neon,
		false,
		msFolder
	)
	LobbyBuildKit.makeCylinder(
		"ReactorCore",
		4.0,
		19,
		msCf * CFrame.new(0, -16.2, 8),
		emberColor,
		Enum.Material.Neon,
		false,
		msFolder
	)

	-- Breach beam aimed cleanly from Mothership ReactorCore down to North Breach Pier arch emitter (0, 25.5, -70)
	local beamTop = (msCf * CFrame.new(0, -17, 8)).Position
	local beamBot = Vector3.new(0, 25.5, -70)
	local beamVec = beamTop - beamBot
	local beamLen = beamVec.Magnitude
	local beamMid = (beamTop + beamBot) * 0.5
	local beamCf = CFrame.lookAt(beamMid, beamTop) * CFrame.Angles(math.rad(90), 0, 0)

	LobbyBuildKit.makeCylinder(
		"BreachBeamCore",
		beamLen,
		2.2,
		beamCf,
		emberColor,
		Enum.Material.Neon,
		false,
		msFolder,
		0.4
	)
	LobbyBuildKit.makeCylinder(
		"BreachBeamSheath",
		beamLen,
		5.4,
		beamCf,
		emberColor,
		Enum.Material.Neon,
		false,
		msFolder,
		0.75
	)
end

-- Stud-sized, depth-tested artwork stays circular and disappears behind scenery.
local function canvas(
	parent: Folder,
	name: string,
	position: Vector3,
	w: number,
	h: number
): BillboardGui
	local anchor = LobbyBuildKit.makePart(
		name,
		Vector3.one,
		CFrame.new(position),
		Color3.new(),
		Enum.Material.SmoothPlastic,
		false,
		parent,
		1
	)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.Parent = anchor
	return gui
end

local function disc(
	gui: BillboardGui,
	x: number,
	y: number,
	size: number,
	color: Color3,
	fade: number
): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(size, size)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = fade
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = gui
	return frame
end

local function cloudImage(gui: BillboardGui): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.Image = "rbxasset://textures/particles/smoke_main.dds"
	image.ImageTransparency = 0.21
	image.Parent = gui
	return image
end

local function shade(layer: GuiObject, top: Color3, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Parent = layer
end

-- The built-in flare texture has a black matte in world UI. Blend feathered
-- circles from the outside in so the halo works against both clouds and stars.
local function halo(gui: BillboardGui, diameter: number, tint: Color3)
	for i = 16, 1, -1 do
		local t = i / 16
		disc(gui, 0.5, 0.5, diameter + (1 - diameter) * t * t, tint, 0.91 + 0.085 * t)
	end
end

local function buildCelestials(root: Folder)
	local cfg = LobbyLayoutConfig.SKYBOX
	local sun, moon = cfg.sunsetSun, cfg.brightMoon
	local warm = LobbyBuildKit.hexColor3(sun.colorHex)
	local cool = LobbyBuildKit.hexColor3(moon.colorHex)
	local solar =
		canvas(root, "SunsetSun", LobbyBuildKit.toVector3(sun.pos), sun.radius * 8, sun.radius * 8)
	halo(solar, 0.25, Color3.fromRGB(255, 134, 54))
	disc(solar, 0.5, 0.5, 0.26, warm, 0.62)
	shade(disc(solar, 0.5, 0.5, 0.25, Color3.new(1, 1, 1), 0), warm, Color3.fromRGB(255, 168, 94))
	local lunar = canvas(
		root,
		"BrightMoon",
		LobbyBuildKit.toVector3(moon.pos),
		moon.radius * 6,
		moon.radius * 6
	)
	halo(lunar, 1 / 3, Color3.fromRGB(103, 177, 255))
	disc(lunar, 0.5, 0.5, 0.334, cool, 0)
	shade(
		disc(lunar, 0.506, 0.496, 0.314, Color3.new(1, 1, 1), 0),
		cool,
		Color3.fromRGB(116, 143, 226)
	)
	-- Paired offset ellipses catch light on the lower lip of each crater.
	for _, crater in ipairs({
		{ 0.43, 0.44, 0.072 },
		{ 0.48, 0.41, 0.023 },
		{ 0.59, 0.53, 0.052 },
		{ 0.55, 0.57, 0.018 },
		{ 0.45, 0.58, 0.043 },
		{ 0.54, 0.39, 0.029 },
		{ 0.39, 0.5, 0.019 },
	}) do
		local x, y, r = crater[1], crater[2], crater[3]
		disc(lunar, x, y + r * 0.11, r, cool, 0.55)
		disc(lunar, x, y, r, Color3.fromRGB(77, 96, 177), 0.68)
	end
end

local function buildHorizon(root: Folder)
	local skyline = Instance.new("Folder")
	skyline.Name = "Horizon"
	skyline.Parent = root
	local hull = Color3.fromRGB(88, 82, 134)
	local trim = Color3.fromRGB(159, 144, 185)
	local cyan = Color3.fromRGB(98, 227, 255)
	local function block(
		name: string,
		cf: CFrame,
		w: number,
		h: number,
		d: number,
		color: Color3,
		lit: boolean?
	)
		LobbyBuildKit.makePart(
			name,
			Vector3.new(w, h, d),
			cf,
			color,
			if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			false,
			skyline
		)
	end

	-- Leave the north approach clear. Different elevations break up the horizon.
	for i, pos in ipairs({
		Vector3.new(-321, 49, -118),
		Vector3.new(305, 32, -139),
		Vector3.new(-235, 25, 244),
		Vector3.new(125, 59, 316),
	}) do
		local cf = CFrame.new(pos) * CFrame.Angles(0, i * 1.3, 0)
		local w = 32 + i * 6
		block("Island", cf, w, 12, 36, hull)
		block("Shelf", cf * CFrame.new(0, 6, 0), w + 3, 3, 39, trim)
		for j = -1, 1 do
			local h = 11 + ((i + j * 3) % 5) * 6
			block("Spire", cf * CFrame.new(j * 10, 7 + h / 2, 0), 7, h, 8, hull)
			block("Beacon", cf * CFrame.new(j * 10, 7 + h, 0), 7.2, 1, 8.2, cyan, true)
			block(
				"Rock",
				cf * CFrame.new(j * 10, -5 - h / 3, 0) * CFrame.Angles(0, 0, -j * 0.32),
				14,
				h * 0.8,
				19,
				hull
			)
		end
	end

	for i, pos in ipairs({ Vector3.new(-277, 92, -236), Vector3.new(283, 76, 174) }) do
		local cf = CFrame.new(pos) * CFrame.Angles(0, i * 0.55, 0)
		block("Carrier", cf, 70, 7, 22, hull)
		block("FlightDeck", cf * CFrame.new(0, 4, 0), 81, 2, 24, trim)
		block("Bridge", cf * CFrame.new(18, 9, 0), 14, 9, 11, hull)
		block("Hangar", cf * CFrame.new(0, -1, 0), 56, 1.4, 22.4, cyan, true)
		for _, side in ipairs({ -1, 1 }) do
			block("Engine", cf * CFrame.new(side * 23, -5, 0), 7, 5, 12, hull)
			block("Exhaust", cf * CFrame.new(side * 23, -8, 0), 5, 1, 9, cyan, true)
		end
	end
	for i, pos in ipairs({
		Vector3.new(235, 86, -253),
		Vector3.new(264, 99, -241),
		Vector3.new(280, 78, -214),
		Vector3.new(-117, 103, 285),
		Vector3.new(-143, 92, 298),
	}) do
		local cf = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))
			* CFrame.Angles(0, 0, math.sin(i) * 0.27)
		for _, side in ipairs({ -1, 1 }) do
			block(
				"Fin",
				cf * CFrame.new(side * 6, 1, 0) * CFrame.Angles(0, 0, side * 0.35),
				12,
				2,
				5,
				hull
			)
		end
		block("Scout", cf, 6, 5, 9, hull)
		block("Eye", cf * CFrame.new(0, 0, -4.6), 4, 1, 1, Color3.fromRGB(255, 98, 112), true)
	end
end

local function buildCloudSea(root: Folder): { CloudDrifter }
	local skyPal = LobbyLayoutConfig.PALETTE.sky
	local cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "CloudSea"
	cloudFolder.Parent = root

	local cloudTopColor = LobbyBuildKit.hexColor3(skyPal.cloudTop)
	local cloudHighlightColor = LobbyBuildKit.hexColor3("#FED7AA")
	local cloudUnderColor = LobbyBuildKit.hexColor3(skyPal.cloudUnderside)

	-- Soft banks behind the skyline, overlapping at varied heights all around HQ.
	for i = 1, 24 do
		local angle = i * math.pi / 12
		local pos =
			Vector3.new(math.sin(angle) * 430, -4 + math.sin(i * 2.4) * 26, math.cos(angle) * 430)
		local bank = canvas(cloudFolder, "Cirrus", pos, 290, 72 + (i % 4) * 26)
		local cloud = cloudImage(bank)
		shade(cloud, if pos.X < 0 then cloudHighlightColor else cloudTopColor, cloudUnderColor)
	end

	local cloudShelves = {
		{ x = -260, y = -46, z = -230, w = 135, h = 10, d = 92, speed = 0.85 },
		{ x = -110, y = -49, z = -240, w = 145, h = 12, d = 96, speed = 1.0 },
		{ x = 55, y = -47, z = -220, w = 140, h = 10, d = 90, speed = 0.9 },
		{ x = 215, y = -51, z = -200, w = 130, h = 12, d = 88, speed = 1.1 },
		{ x = -230, y = -45, z = -105, w = 130, h = 10, d = 102, speed = 1.15 },
		{ x = -65, y = -53, z = -110, w = 155, h = 12, d = 112, speed = 0.8 },
		{ x = 100, y = -49, z = -95, w = 145, h = 10, d = 102, speed = 1.05 },
		{ x = 250, y = -46, z = -70, w = 125, h = 10, d = 96, speed = 0.95 },
		{ x = -240, y = -48, z = 35, w = 135, h = 12, d = 108, speed = 0.9 },
		{ x = -70, y = -55, z = 25, w = 150, h = 12, d = 116, speed = 1.1 },
		{ x = 95, y = -51, z = 40, w = 142, h = 12, d = 106, speed = 0.85 },
		{ x = 245, y = -47, z = 60, w = 128, h = 10, d = 98, speed = 1.2 },
		{ x = -185, y = -50, z = 155, w = 138, h = 12, d = 96, speed = 1.0 },
		{ x = -15, y = -48, z = 170, w = 162, h = 10, d = 104, speed = 0.95 },
		{ x = 160, y = -52, z = 160, w = 140, h = 12, d = 98, speed = 1.05 },
		{ x = -150, y = -43, z = -45, w = 85, h = 7, d = 62, speed = 1.3 },
		{ x = 155, y = -44, z = -15, w = 90, h = 7, d = 66, speed = 1.25 },
		{ x = 0, y = -58, z = -30, w = 170, h = 10, d = 120, speed = 0.7 },
	}

	local drifters: { CloudDrifter } = {}

	for idx, shelf in ipairs(cloudShelves) do
		local phase = idx * 0.75
		-- Mesh offsets keep a whole bank together when its shared pivot wraps.
		local function puff(
			offset: Vector3,
			width: number,
			height: number,
			depth: number,
			tint: Color3
		)
			local part = LobbyBuildKit.makePart(
				string.format("Cloud_%02d", idx),
				Vector3.new(width * shelf.w, height * shelf.h, depth * shelf.d),
				CFrame.new(shelf.x, shelf.y, shelf.z),
				tint,
				Enum.Material.SmoothPlastic,
				false,
				cloudFolder
			)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Offset = offset
			mesh.Parent = part
			table.insert(drifters, {
				part = part,
				baseX = shelf.x,
				baseY = shelf.y,
				baseZ = shelf.z,
				phase = phase,
				speedMul = shelf.speed,
			})
		end
		local rim = if idx % 3 == 0 then cloudHighlightColor else cloudTopColor
		puff(Vector3.new(0, -4, 0), 1.29, 1.8, 1.3, cloudUnderColor:Lerp(cloudTopColor, 0.55))
		puff(Vector3.new(-0.29 * shelf.w, 3, 5), 0.72, 1.83, 0.97, rim)
		puff(Vector3.new(0, 6, -11), 0.68, 2.0 + math.sin(phase) * 0.55, 0.88, cloudTopColor)
		puff(Vector3.new(0.32 * shelf.w, 2, 9), 0.63, 1.65, 0.9, rim)
	end

	return drifters
end

function LobbySkyboxBuilder.buildClientVisuals(
	workspaceRef: Workspace,
	folderName: string,
	trove: any?
): ClientVisualsResult
	local existing = workspaceRef:FindFirstChild(folderName)
	if existing ~= nil then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = folderName
	root.Parent = workspaceRef
	if trove ~= nil then
		trove:Add(root)
	end

	buildProductionMothership(root)
	buildCelestials(root)
	buildHorizon(root)
	local cloudDrifters = buildCloudSea(root)

	return {
		root = root,
		cloudDrifters = cloudDrifters,
	}
end

return table.freeze(LobbySkyboxBuilder)
