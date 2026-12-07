--!strict
-- Ticket 04: Production North Launch Apron modules facing the Mothership:
-- Mothership Breach vertical launch gantry, 2P Co-op (Pod 1 & Pod 2),
-- 4P Co-op (Squad A & Squad B), and Server Buffs milestone hologram pillar.

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyStationCatalog = require("../LobbyStationCatalog")
local LobbyBuildKit = require("./LobbyBuildKit")

type ModuleSpec = LobbyLayoutConfig.ModuleSpec

local LobbyNorthLaunch = {}

function LobbyNorthLaunch.buildMothershipBreach(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local emberVent = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.mothership.secondaryVent)
	local darkRib = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.mothership.armorRibs)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	-- 1. Walkable tiered launch platform
	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.5)

	-- Recessed circular drop-pod launch ring centered under Mothership breach beam
	LobbyBuildKit.makeCylinder(
		"LaunchRingOuter",
		0.35,
		13.8,
		baseCf * CFrame.new(0, padH + 0.175, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	local launchRingGlow = LobbyBuildKit.makeCylinder(
		"LaunchRingGlow",
		0.42,
		12.0,
		baseCf * CFrame.new(0, padH + 0.21, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.tagLaunchPadVisual(launchRingGlow, "mothership_breach_main", mod.accentHex)
	LobbyBuildKit.makeCylinder(
		"LaunchPadCenter",
		0.46,
		10.2,
		baseCf * CFrame.new(0, padH + 0.23, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	local launchCoreRing = LobbyBuildKit.makeCylinder(
		"LaunchCoreRing",
		0.5,
		4.2,
		baseCf * CFrame.new(0, padH + 0.25, 0),
		emberVent,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.tagLaunchPadVisual(
		launchCoreRing,
		"mothership_breach_main",
		LobbyLayoutConfig.PALETTE.mothership.secondaryVent
	)
	LobbyBuildKit.buildLaunchPadTrigger(
		"mothership_breach_main",
		Vector3.new(11.0, 5.5, 11.0),
		baseCf * CFrame.new(0, padH + 2.75, 0),
		parent
	)

	-- 4 radial caution chevrons around the circular drop ring
	for idx = 0, 3 do
		local angle = math.rad(idx * 90 + 45)
		local r = 6.2
		LobbyBuildKit.makeNeonStrip(
			string.format("CautionChevron_%d", idx + 1),
			Vector3.new(2.0, 0.14, 0.45),
			baseCf
				* CFrame.new(math.cos(angle) * r, padH + 0.48, math.sin(angle) * r)
				* CFrame.Angles(0, -angle + math.rad(90), 0),
			emberVent,
			parent
		)
	end

	-- 2. Twin tall armored launch pylons (X = +-10.5, height ~21) + vertical Ember energy conduits
	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "West" else "East"
		local px = side * 10.5

		-- Solid pylon collider & main armored tower
		LobbyBuildKit.makePart(
			"PylonTower_" .. tag,
			Vector3.new(3.8, 20.5, 5.2),
			baseCf * CFrame.new(px, padH + 10.25, -1.0),
			trimColor,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		-- Stepped base buttress & angled outer wedge armor
		LobbyBuildKit.makePart(
			"PylonBase_" .. tag,
			Vector3.new(4.8, 3.6, 7.0),
			baseCf * CFrame.new(px, padH + 1.8, -1.0),
			darkRib,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeWedge(
			"PylonButtress_" .. tag,
			Vector3.new(4.6, 5.2, 2.4),
			baseCf
				* CFrame.new(px + side * 2.1, padH + 6.2, -1.0)
				* CFrame.Angles(0, side * math.rad(-90), 0),
			midColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		-- 3 horizontal armor rib collars along the pylon
		for ribIdx = 1, 3 do
			LobbyBuildKit.makePart(
				string.format("PylonRib_%s_%d", tag, ribIdx),
				Vector3.new(4.3, 0.9, 5.7),
				baseCf * CFrame.new(px, padH + 4.5 + ribIdx * 4.5, -1.0),
				darkRib,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
		-- Vertical molten Crimson-Ember energy conduits on inner & front faces
		LobbyBuildKit.makeNeonStrip(
			"ConduitInner_" .. tag,
			Vector3.new(0.45, 18.2, 1.1),
			baseCf * CFrame.new(px - side * 1.98, padH + 10.5, -1.0),
			accentColor,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			"ConduitFront_" .. tag,
			Vector3.new(0.7, 17.5, 0.35),
			baseCf * CFrame.new(px, padH + 10.5, 1.72),
			emberVent,
			parent
		)
	end

	-- 3. Heavy overhead arch crossbar + breach beam alignment emitter node at Y ~ 22
	LobbyBuildKit.makePart(
		"ArchCrossbar",
		Vector3.new(25.2, 3.0, 5.4),
		baseCf * CFrame.new(0, padH + 21.0, -1.0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"ArchCrownCap",
		Vector3.new(18.0, 1.4, 6.0),
		baseCf * CFrame.new(0, padH + 23.0, -1.0),
		darkRib,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	-- Central breach beam receiver/emitter ring directly aligned with Mothership beam
	LobbyBuildKit.makeCylinder(
		"BeamEmitterOuter",
		1.2,
		6.2,
		baseCf * CFrame.new(0, padH + 21.5, 0),
		darkRib,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeCylinder(
		"BeamEmitterCore",
		1.6,
		4.4,
		baseCf * CFrame.new(0, padH + 21.5, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)
	-- Faint vertical local beam column linking emitter node down to launch ring (1 semi-transparent part)
	LobbyBuildKit.makeCylinder(
		"LocalBreachColumn",
		20.0,
		3.0,
		baseCf * CFrame.new(0, padH + 10.8, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent,
		0.76
	)

	-- Overhead MOTHERSHIP BREACH sign mounted cleanly on the front face of the arch
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent, 21.5, 18, 2.2)
end

local function buildDropPodBay(
	podLabel: string,
	padId: string,
	podCf: CFrame,
	bayWidth: number,
	accentColor: Color3,
	accentHex: string,
	circleOffsets: { Vector3 },
	parent: Folder
): ()
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local tag = string.gsub(podLabel, "%s+", "")

	-- Raised walkable pod deck plate
	LobbyBuildKit.makePart(
		tag .. "_Deck",
		Vector3.new(bayWidth, 0.35, 12.6),
		podCf * CFrame.new(0, 0.175, 0.5),
		darkSlate,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)

	-- Rear angled blast deflector + glowing thruster vent slits
	LobbyBuildKit.makePart(
		tag .. "_DeflectorBase",
		Vector3.new(bayWidth - 0.8, 2.4, 1.4),
		podCf * CFrame.new(0, 1.5, -5.2),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeWedge(
		tag .. "_BlastDeflector",
		Vector3.new(bayWidth - 1.0, 3.6, 2.6),
		podCf * CFrame.new(0, 3.4, -5.0) * CFrame.Angles(0, math.rad(180), 0),
		midColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		tag .. "_VentGlow",
		Vector3.new(bayWidth - 2.6, 0.35, 0.3),
		podCf * CFrame.new(0, 2.5, -4.35),
		accentColor,
		parent
	)

	-- Twin armored side framing ribs & top pod gantry arch
	local halfW = bayWidth * 0.5 - 0.55
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			tag .. (if side < 0 then "_FrameL" else "_FrameR"),
			Vector3.new(1.0, 6.2, 1.6),
			podCf * CFrame.new(side * halfW, 3.25, -2.6),
			trimColor,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			tag .. (if side < 0 then "_GlowL" else "_GlowR"),
			Vector3.new(0.24, 5.2, 0.3),
			podCf * CFrame.new(side * (halfW - 0.52), 3.3, -2.0),
			accentColor,
			parent
		)
	end

	-- Overhead pod badge crossbar
	local badgeBar = LobbyBuildKit.makePart(
		tag .. "_BadgeBar",
		Vector3.new(bayWidth - 0.2, 1.6, 1.1),
		podCf * CFrame.new(0, 6.2, -2.6),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		badgeBar,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		podLabel,
		nil,
		accentColor,
		50
	)

	-- Distinct glowing circular boarding pads
	for idx, offset in ipairs(circleOffsets) do
		local ring = LobbyBuildKit.makeCylinder(
			string.format("%s_PadRing_%d", tag, idx),
			0.2,
			3.3,
			podCf * CFrame.new(offset.X, 0.42, offset.Z),
			accentColor,
			Enum.Material.Neon,
			false,
			parent
		)
		LobbyBuildKit.tagLaunchPadVisual(ring, padId, accentHex)
		LobbyBuildKit.makeCylinder(
			string.format("%s_PadCore_%d", tag, idx),
			0.24,
			2.45,
			podCf * CFrame.new(offset.X, 0.44, offset.Z),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	LobbyBuildKit.buildLaunchPadTrigger(
		padId,
		Vector3.new(bayWidth - 2.6, 5.5, 9.8),
		podCf * CFrame.new(0, 2.75, 1.4),
		parent
	)
end

function LobbyNorthLaunch.buildCoop2P(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	local pod2Offsets = {
		Vector3.new(-2.4, 0, 1.8),
		Vector3.new(2.4, 0, 1.8),
	}
	local podX = { -7.8, 7.8 }
	local podIds = { "coop_2p_pod_1", "coop_2p_pod_2" }
	for idx, label in ipairs(LobbyStationCatalog.COOP_2P_PODS) do
		buildDropPodBay(
			label,
			podIds[idx],
			baseCf * CFrame.new(podX[idx], padH, 0.2),
			13.2,
			accentColor,
			mod.accentHex,
			pod2Offsets,
			parent
		)
	end

	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyNorthLaunch.buildCoop4P(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	local squad4Offsets = {
		Vector3.new(-2.6, 0, -0.3),
		Vector3.new(2.6, 0, -0.3),
		Vector3.new(-2.6, 0, 3.8),
		Vector3.new(2.6, 0, 3.8),
	}
	local squadX = { -8.4, 8.4 }
	local squadIds = { "coop_4p_squad_a", "coop_4p_squad_b" }
	for idx, label in ipairs(LobbyStationCatalog.COOP_4P_SQUADS) do
		buildDropPodBay(
			label,
			squadIds[idx],
			baseCf * CFrame.new(squadX[idx], padH, 0.2),
			14.4,
			accentColor,
			mod.accentHex,
			squad4Offsets,
			parent
		)
	end

	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyNorthLaunch.buildServerBuffs(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- Slim octagonal armored pedestal base (2 rotated blocks = zero CSG unions)
	LobbyBuildKit.makePart(
		"PedestalA",
		Vector3.new(4.8, 2.2, 4.8),
		baseCf * CFrame.new(0, padH + 1.1, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makePart(
		"PedestalB",
		Vector3.new(4.8, 2.1, 4.8),
		baseCf * CFrame.new(0, padH + 1.05, 0) * CFrame.Angles(0, math.rad(45), 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Central emerald energy data column
	LobbyBuildKit.makeCylinder(
		"CoreColumn",
		11.4,
		1.55,
		baseCf * CFrame.new(0, padH + 7.9, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)
	-- 3 floating milestone rings around the shaft
	for idx, ry in ipairs({ 4.2, 8.0, 11.8 }) do
		LobbyBuildKit.makeCylinder(
			string.format("MilestoneRing_%d", idx),
			0.35,
			4.6 - idx * 0.4,
			baseCf * CFrame.new(0, padH + ry, 0),
			accentColor,
			Enum.Material.Neon,
			false,
			parent,
			0.45
		)
	end

	-- Crown cap
	LobbyBuildKit.makeCylinder(
		"CrownCap",
		1.0,
		3.8,
		baseCf * CFrame.new(0, padH + 13.7, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Double-sided bounded status holo-panel displaying active Mothership Breach buffs
	local statusPanel = LobbyBuildKit.makePart(
		"BuffStatusPanel",
		Vector3.new(5.6, 5.2, 0.3),
		baseCf * CFrame.new(0, padH + 7.6, 1.65),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent,
		0.25
	)
	LobbyBuildKit.attachBoundedTextGui(
		statusPanel,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"SERVER BUFFS",
		LobbyStationCatalog.SERVER_BUFF_LINES,
		accentColor,
		55,
		0.15
	)
	LobbyBuildKit.attachBoundedTextGui(
		statusPanel,
		LobbyBuildKit.FACE_AWAY_FROM_PLAYER,
		"SERVER BUFFS",
		LobbyStationCatalog.SERVER_BUFF_LINES,
		accentColor,
		55,
		0.15
	)

	LobbyBuildKit.buildStationPrompt(
		"server_buffs",
		baseCf * CFrame.new(0, padH + 3.2, 3.2),
		parent
	)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

return table.freeze(LobbyNorthLaunch)
