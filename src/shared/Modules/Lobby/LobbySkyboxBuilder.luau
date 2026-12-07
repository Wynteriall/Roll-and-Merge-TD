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

local function buildCelestials(root: Folder): ()
	local skyCfg = LobbyLayoutConfig.SKYBOX
	local celestials = Instance.new("Folder")
	celestials.Name = "Celestials"
	celestials.Parent = root

	local sunPos = LobbyBuildKit.toVector3(skyCfg.sunsetSun.pos)
	local sunDiam = skyCfg.sunsetSun.radius * 2
	local sunColor = LobbyBuildKit.hexColor3(skyCfg.sunsetSun.colorHex)

	LobbyBuildKit.makeSphere(
		"SunsetSun",
		sunDiam,
		CFrame.new(sunPos),
		sunColor,
		Enum.Material.Neon,
		false,
		celestials
	)
	LobbyBuildKit.makeSphere(
		"SunsetSunCorona",
		sunDiam * 1.32,
		CFrame.new(sunPos),
		LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.sky.horizon),
		Enum.Material.Neon,
		false,
		celestials,
		0.84
	)

	local moonPos = LobbyBuildKit.toVector3(skyCfg.brightMoon.pos)
	local moonDiam = skyCfg.brightMoon.radius * 2
	local moonColor = LobbyBuildKit.hexColor3(skyCfg.brightMoon.colorHex)

	LobbyBuildKit.makeSphere(
		"BrightMoon",
		moonDiam,
		CFrame.new(moonPos),
		moonColor,
		Enum.Material.Neon,
		false,
		celestials
	)
	LobbyBuildKit.makeSphere(
		"BrightMoonHalo",
		moonDiam * 1.35,
		CFrame.new(moonPos),
		moonColor,
		Enum.Material.Neon,
		false,
		celestials,
		0.88
	)
end

local function buildCloudSea(root: Folder): { CloudDrifter }
	local skyPal = LobbyLayoutConfig.PALETTE.sky
	local cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "CloudSea"
	cloudFolder.Parent = root

	local cloudTopColor = LobbyBuildKit.hexColor3(skyPal.cloudTop)
	local cloudHighlightColor = LobbyBuildKit.hexColor3("#FED7AA")
	local cloudUnderColor = LobbyBuildKit.hexColor3(skyPal.cloudUnderside)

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
		local topY = shelf.y + shelf.h * 0.25
		local underY = shelf.y - shelf.h * 0.3

		local topPart = LobbyBuildKit.makePart(
			string.format("CloudTop_%02d", idx),
			Vector3.new(shelf.w, shelf.h * 0.45, shelf.d),
			CFrame.new(shelf.x, topY, shelf.z),
			if idx % 3 == 0 then cloudHighlightColor else cloudTopColor,
			Enum.Material.SmoothPlastic,
			false,
			cloudFolder
		)
		table.insert(drifters, {
			part = topPart,
			baseX = shelf.x,
			baseY = topY,
			baseZ = shelf.z,
			phase = phase,
			speedMul = shelf.speed,
		})

		local underPart = LobbyBuildKit.makePart(
			string.format("CloudUnder_%02d", idx),
			Vector3.new(shelf.w * 0.92, shelf.h * 0.65, shelf.d * 0.92),
			CFrame.new(shelf.x, underY, shelf.z),
			cloudUnderColor,
			Enum.Material.SmoothPlastic,
			false,
			cloudFolder
		)
		table.insert(drifters, {
			part = underPart,
			baseX = shelf.x,
			baseY = underY,
			baseZ = shelf.z,
			phase = phase,
			speedMul = shelf.speed,
		})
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
	local cloudDrifters = buildCloudSea(root)

	return {
		root = root,
		cloudDrifters = cloudDrifters,
	}
end

return table.freeze(LobbySkyboxBuilder)
