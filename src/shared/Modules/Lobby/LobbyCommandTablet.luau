--!strict
-- Ticket 03: Production centerpiece Command Tablet (Y = +4 Center Command Dais)
-- and uncluttered HQ Spawn Arrival Pad (Y = +8 South Arrival & Photo Deck).

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyBuildKit = require("./LobbyBuildKit")

type ModuleSpec = LobbyLayoutConfig.ModuleSpec

local LobbyCommandTablet = {}

function LobbyCommandTablet.buildHqSpawn(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)

	-- Low flush arrival pad keeping South Arrival Photo Deck open and uncluttered
	local padH = 0.25
	LobbyBuildKit.makePart(
		"ArrivalPad",
		Vector3.new(mod.size.x, padH, mod.size.z),
		baseCf * CFrame.new(0, padH * 0.5, 0),
		midColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)

	-- Recessed circular drop-zone ring (decor, zero collision obstruction)
	LobbyBuildKit.makeCylinder(
		"DropRingOuter",
		0.14,
		11.4,
		baseCf * CFrame.new(0, padH + 0.05, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.makeCylinder(
		"DropRingCenter",
		0.18,
		9.6,
		baseCf * CFrame.new(0, padH + 0.06, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeCylinder(
		"DropRingInnerGlow",
		0.2,
		3.6,
		baseCf * CFrame.new(0, padH + 0.07, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)

	-- Four low tactical corner brackets framing the spawn pad cleanly
	local halfX = mod.size.x * 0.5 - 1.2
	local halfZ = mod.size.z * 0.5 - 1.2
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			LobbyBuildKit.makePart(
				string.format("CornerBracketX_%d_%d", sx, sz),
				Vector3.new(2.8, 0.3, 0.55),
				baseCf * CFrame.new(sx * (halfX - 1.1), padH + 0.15, sz * halfZ),
				trimColor,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
			LobbyBuildKit.makePart(
				string.format("CornerBracketZ_%d_%d", sx, sz),
				Vector3.new(0.55, 0.3, 2.8),
				baseCf * CFrame.new(sx * halfX, padH + 0.15, sz * (halfZ - 1.1)),
				trimColor,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
	end
end

function LobbyCommandTablet.buildCommandTablet(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local deckBase = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckBase)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local rivalAmber = LobbyBuildKit.hexColor3("#FB923C")

	-- 1. Walkable stepped base plinth
	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	LobbyBuildKit.makePart(
		"PlinthStep",
		Vector3.new(22, 0.75, 13.5),
		baseCf * CFrame.new(0, padH + 0.375, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)

	-- Solid central collision volume around the war-desk pedestal
	LobbyBuildKit.makeColliderBox(
		"TabletCollider",
		Vector3.new(19.5, 4.4, 11.2),
		baseCf * CFrame.new(0, padH + 2.95, 0),
		parent
	)

	-- Pedestal support columns & armored core housing
	LobbyBuildKit.makePart(
		"PedestalCore",
		Vector3.new(15.5, 2.5, 8.2),
		baseCf * CFrame.new(0, padH + 2.0, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	for _, sx in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if sx < 0 then "PedestalLegL" else "PedestalLegR",
			Vector3.new(2.2, 2.8, 9.6),
			baseCf * CFrame.new(sx * 7.8, padH + 2.1, 0),
			deckBase,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			if sx < 0 then "PedestalGlowL" else "PedestalGlowR",
			Vector3.new(0.28, 2.2, 9.8),
			baseCf * CFrame.new(sx * 8.95, padH + 2.1, 0),
			accentColor,
			parent
		)
	end

	-- 2. Oversized angled tactical war-desk tilted 18 deg toward South (+Z, HQ Spawn)
	local deskCf = baseCf * CFrame.new(0, padH + 4.15, 0) * CFrame.Angles(math.rad(18), 0, 0)
	local deskW = 20.5
	local deskD = 11.6

	LobbyBuildKit.makePart(
		"TabletChassis",
		Vector3.new(deskW, 1.05, deskD),
		deskCf,
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"TabletScreenGlass",
		Vector3.new(deskW - 1.8, 0.24, deskD - 1.8),
		deskCf * CFrame.new(0, 0.56, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Bounded tactical header readout directly on the angled screen surface (Top face)
	local screenSurface = LobbyBuildKit.makePart(
		"TabletReadoutSurface",
		Vector3.new(deskW - 2.6, 0.08, deskD - 2.6),
		deskCf * CFrame.new(0, 0.69, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		screenSurface,
		Enum.NormalId.Top,
		"COMMAND TABLET",
		{ "SPECTATE LIVE MATCHES", "CREATE & JOIN CUSTOM LOBBIES" },
		accentColor,
		55,
		0.15
	)

	-- Glowing #00E5FF screen perimeter bevel strips
	for _, sz in ipairs({ -1, 1 }) do
		LobbyBuildKit.makeNeonStrip(
			if sz < 0 then "BevelN" else "BevelS",
			Vector3.new(deskW - 0.8, 0.22, 0.32),
			deskCf * CFrame.new(0, 0.62, sz * (deskD * 0.5 - 0.55)),
			accentColor,
			parent
		)
	end
	for _, sx in ipairs({ -1, 1 }) do
		LobbyBuildKit.makeNeonStrip(
			if sx < 0 then "BevelW" else "BevelE",
			Vector3.new(0.32, 0.22, deskD - 0.8),
			deskCf * CFrame.new(sx * (deskW * 0.5 - 0.55), 0.62, 0),
			accentColor,
			parent
		)
	end

	-- 4 armored corner bumper guards on the tablet frame
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			LobbyBuildKit.makePart(
				string.format("DeskCorner_%d_%d", sx, sz),
				Vector3.new(1.5, 1.35, 1.5),
				deskCf * CFrame.new(sx * (deskW * 0.5 - 0.35), 0.05, sz * (deskD * 0.5 - 0.35)),
				midColor,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
	end

	-- 3. Floating Holographic Wireframe Mini-Arena (oval track + dual 6x3 grid silhouettes)
	local holoY = padH + 6.85
	local holoCf = baseCf * CFrame.new(0, holoY, -0.3)

	-- 4 subtle corner holo projector beams (4 semi-transparent parts total)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			LobbyBuildKit.makeNeonStrip(
				string.format("HoloProjector_%d_%d", sx, sz),
				Vector3.new(0.18, 2.3, 0.18),
				baseCf
					* CFrame.new(sx * 6.4, padH + 5.6, sz * 3.2 - 0.2)
					* CFrame.Angles(sz * math.rad(-14), 0, sx * math.rad(14)),
				accentColor,
				parent,
				0.68
			)
		end
	end

	-- Wireframe oval enemy track (4 straight sides + 4 corner bevels)
	local trackW = 13.8
	local trackD = 7.2
	LobbyBuildKit.makeNeonStrip(
		"HoloTrackN",
		Vector3.new(trackW - 3.2, 0.14, 0.18),
		holoCf * CFrame.new(0, 0, -trackD * 0.5),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"HoloTrackS",
		Vector3.new(trackW - 3.2, 0.14, 0.18),
		holoCf * CFrame.new(0, 0, trackD * 0.5),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"HoloTrackW",
		Vector3.new(0.18, 0.14, trackD - 3.0),
		holoCf * CFrame.new(-trackW * 0.5, 0, 0),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"HoloTrackE",
		Vector3.new(0.18, 0.14, trackD - 3.0),
		holoCf * CFrame.new(trackW * 0.5, 0, 0),
		accentColor,
		parent
	)

	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			LobbyBuildKit.makeNeonStrip(
				string.format("HoloTrackCorner_%d_%d", sx, sz),
				Vector3.new(2.25, 0.14, 0.18),
				holoCf
					* CFrame.new(sx * (trackW * 0.5 - 0.8), 0, sz * (trackD * 0.5 - 0.75))
					* CFrame.Angles(0, sx * sz * math.rad(-42), 0),
				accentColor,
				parent
			)
		end
	end

	-- Dual 6x3 board grid silhouettes (Left Player Cyan + Right Ally/Rival Amber)
	local boards = {
		{ tag = "BoardLeft", xOff = -3.1, color = accentColor },
		{ tag = "BoardRight", xOff = 3.1, color = rivalAmber },
	}
	for _, b in ipairs(boards) do
		LobbyBuildKit.makePart(
			b.tag .. "_Plate",
			Vector3.new(4.8, 0.12, 3.0),
			holoCf * CFrame.new(b.xOff, 0.15, 0),
			b.color,
			Enum.Material.Neon,
			false,
			parent,
			0.72
		)
		-- Crisp wireframe grid edge + divider bars
		LobbyBuildKit.makeNeonStrip(
			b.tag .. "_MidRow",
			Vector3.new(4.8, 0.08, 0.1),
			holoCf * CFrame.new(b.xOff, 0.24, 0),
			b.color,
			parent
		)
		for _, colX in ipairs({ -1.6, 0, 1.6 }) do
			LobbyBuildKit.makeNeonStrip(
				string.format("%s_Col_%.0f", b.tag, colX * 10),
				Vector3.new(0.08, 0.08, 3.0),
				holoCf * CFrame.new(b.xOff + colX, 0.24, 0),
				b.color,
				parent
			)
		end
		-- 2 miniature glowing holo unit silhouettes per board
		for _, ux in ipairs({ -1.2, 1.1 }) do
			LobbyBuildKit.makeNeonStrip(
				string.format("%s_Unit_%.0f", b.tag, ux * 10),
				Vector3.new(0.55, 1.05, 0.55),
				holoCf * CFrame.new(b.xOff + ux, 0.78, ux * 0.45),
				b.color,
				parent
			)
		end
	end

	LobbyBuildKit.buildStationPrompt(
		"command_tablet",
		baseCf * CFrame.new(0, padH + 3.6, 6.4),
		parent
	)

	-- Bounded overhead COMMAND TABLET 3D sign
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

return table.freeze(LobbyCommandTablet)
