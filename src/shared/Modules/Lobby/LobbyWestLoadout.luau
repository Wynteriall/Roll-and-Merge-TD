--!strict
-- Ticket 05: Production West Loadout Wing (Y = 0, facing East inward toward Command Dais):
-- Units (3 turntable Defender/Champion pedestals + gear wall),
-- Classes (3 vertical Avatar Class holo-pods: Tactician / Breaker / Broker),
-- Charms (hex containment pedestal + vertical energy ring + 3 floating Charm cores).

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyStationCatalog = require("../LobbyStationCatalog")
local LobbyBuildKit = require("./LobbyBuildKit")

type ModuleSpec = LobbyLayoutConfig.ModuleSpec
type PoseStyle = LobbyBuildKit.PoseStyle

local LobbyWestLoadout = {}

function LobbyWestLoadout.buildUnits(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local deckBase = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckBase)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- Rear tactical gear wall (local Z = -5.8) with 3 armored rack bays
	LobbyBuildKit.makePart(
		"GearWallBack",
		Vector3.new(20.0, 9.2, 1.4),
		baseCf * CFrame.new(0, padH + 4.6, -6.2),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"GearWallHeader",
		Vector3.new(19.2, 0.35, 0.4),
		baseCf * CFrame.new(0, padH + 8.8, -5.35),
		accentColor,
		parent
	)

	-- 3 spotlighted circular turntable pedestals + distinct blocky Defender/Champion figures
	local unitConfigs: { { x: number, pose: PoseStyle, primary: Color3, accent: Color3 } } = {
		{
			x = -6.2,
			pose = "rifle",
			primary = deckBase,
			accent = accentColor,
		},
		{
			x = 0,
			pose = "shield",
			primary = LobbyBuildKit.hexColor3("#94A3B8"),
			accent = LobbyBuildKit.hexColor3("#38BDF8"),
		},
		{
			x = 6.2,
			pose = "sniper",
			primary = darkSlate,
			accent = LobbyBuildKit.hexColor3("#FACC15"),
		},
	}

	for idx, cfg in ipairs(unitConfigs) do
		local pedCf = baseCf * CFrame.new(cfg.x, padH, 0.8)

		-- Circular turntable base + glowing rim
		LobbyBuildKit.makeCylinder(
			string.format("TurntableBase_%d", idx),
			0.9,
			4.6,
			pedCf * CFrame.new(0, 0.45, 0),
			darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeCylinder(
			string.format("TurntableRing_%d", idx),
			0.22,
			4.95,
			pedCf * CFrame.new(0, 0.92, 0),
			accentColor,
			Enum.Material.Neon,
			false,
			parent
		)

		-- Blocky Defender / Champion display figure facing +Z (inward toward Dais)
		LobbyBuildKit.buildBlockyFigure(
			string.format("UnitFigure_%d", idx),
			pedCf * CFrame.new(0, 1.0, 0),
			cfg.primary,
			cfg.accent,
			1.05,
			cfg.pose,
			parent
		)

		-- Rear rack niche panel + mounted weapon silhouette on gear wall
		LobbyBuildKit.makePart(
			string.format("GearNiche_%d", idx),
			Vector3.new(4.6, 6.2, 0.45),
			baseCf * CFrame.new(cfg.x, padH + 4.4, -5.35),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("GearRackBar_%d", idx),
			Vector3.new(3.2, 0.35, 0.25),
			baseCf * CFrame.new(cfg.x, padH + 6.4, -5.05),
			cfg.accent,
			parent
		)
	end

	-- Cohesive connecting wing trim strip along South side linking toward Classes
	LobbyBuildKit.makeNeonStrip(
		"WingConnectorSouth",
		Vector3.new(0.45, 0.14, 14.5),
		baseCf * CFrame.new(-mod.size.x * 0.5 - 0.6, padH + 0.08, 0),
		accentColor,
		parent
	)

	LobbyBuildKit.buildStationPrompt("units", baseCf * CFrame.new(0, padH + 3.2, 5.2), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyWestLoadout.buildClasses(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- Overhead glowing scanner arch framing all 3 Avatar Class pods
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if side < 0 then "ArchPillarL" else "ArchPillarR",
			Vector3.new(1.5, 11.0, 2.2),
			baseCf * CFrame.new(side * 9.8, padH + 5.5, -2.0),
			trimColor,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
	end
	LobbyBuildKit.makePart(
		"ArchHeader",
		Vector3.new(21.2, 1.4, 2.6),
		baseCf * CFrame.new(0, padH + 10.8, -2.0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"ArchScannerBar",
		Vector3.new(19.6, 0.32, 0.45),
		baseCf * CFrame.new(0, padH + 10.0, -0.7),
		accentColor,
		parent
	)

	-- 3 vertical holographic Avatar Class pods (Tactician / Breaker / Broker)
	local podSpecs: { { x: number, pose: PoseStyle, tint: Color3 } } = {
		{ x = -6.2, pose = "tactician", tint = LobbyBuildKit.hexColor3("#38BDF8") },
		{ x = 0, pose = "breaker", tint = accentColor },
		{ x = 6.2, pose = "broker", tint = LobbyBuildKit.hexColor3("#FACC15") },
	}

	for idx, spec in ipairs(podSpecs) do
		local className = LobbyStationCatalog.CLASS_PODS[idx]
		local podCf = baseCf * CFrame.new(spec.x, padH, -1.6)

		-- Emitter base + top cap + rear spine
		LobbyBuildKit.makeCylinder(
			string.format("PodBase_%d", idx),
			1.1,
			4.4,
			podCf * CFrame.new(0, 0.55, 0),
			darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeCylinder(
			string.format("PodCap_%d", idx),
			0.75,
			4.4,
			podCf * CFrame.new(0, 8.9, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			string.format("PodSpine_%d", idx),
			Vector3.new(0.85, 8.6, 0.85),
			podCf * CFrame.new(0, 4.8, -2.15),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)

		-- 2 glowing horizontal scanner rings
		for _, ringY in ipairs({ 1.25, 8.35 }) do
			LobbyBuildKit.makeCylinder(
				string.format("PodRing_%d_%.0f", idx, ringY * 10),
				0.22,
				4.5,
				podCf * CFrame.new(0, ringY, 0),
				spec.tint,
				Enum.Material.Neon,
				false,
				parent
			)
		end

		-- Single sleek translucent holo-field cylinder per pod (3 semi-transparent total)
		LobbyBuildKit.makeCylinder(
			string.format("PodHoloField_%d", idx),
			7.0,
			3.9,
			podCf * CFrame.new(0, 4.8, 0),
			spec.tint,
			Enum.Material.Neon,
			false,
			parent,
			0.8
		)

		-- Blocky Class hologram figure inside pod
		LobbyBuildKit.buildBlockyFigure(
			"ClassFigure_" .. className,
			podCf * CFrame.new(0, 1.35, 0),
			spec.tint,
			accentColor,
			0.95,
			spec.pose,
			parent
		)

		-- Bounded front nameplate on emitter base
		local plate = LobbyBuildKit.makePart(
			"ClassPlate_" .. className,
			Vector3.new(3.6, 0.85, 0.25),
			podCf * CFrame.new(0, 0.65, 2.25),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.attachBoundedTextGui(
			plate,
			LobbyBuildKit.FACE_TOWARD_PLAYER,
			className,
			nil,
			spec.tint,
			45
		)
	end

	LobbyBuildKit.buildStationPrompt("classes", baseCf * CFrame.new(0, padH + 3.2, 4.6), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyWestLoadout.buildCharms(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. Hexagonal containment pedestal built from 3 rotated overlapping slabs (0 CSG unions)
	local pedCenter = baseCf * CFrame.new(0, padH, -0.8)
	for i = 0, 2 do
		local rotY = math.rad(i * 60)
		LobbyBuildKit.makePart(
			string.format("HexBase_%d", i + 1),
			Vector3.new(9.6, 1.4, 5.55),
			pedCenter * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, rotY, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			i == 0,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("HexCollar_%d", i + 1),
			Vector3.new(8.2, 0.26, 4.74),
			pedCenter * CFrame.new(0, 1.52, 0) * CFrame.Angles(0, rotY, 0),
			accentColor,
			parent
		)
	end
	LobbyBuildKit.makeColliderBox(
		"HexPedestalCollider",
		Vector3.new(9.2, 2.0, 9.2),
		pedCenter * CFrame.new(0, 1.0, 0),
		parent
	)

	-- 2. Vertical octagonal energy containment ring (8 crisp segmented bars)
	local ringCenter = pedCenter * CFrame.new(0, 6.2, 0)
	local ringRadius = 4.6
	for seg = 0, 7 do
		local theta = math.rad(seg * 45)
		local segCf = ringCenter
			* CFrame.new(math.cos(theta) * ringRadius, math.sin(theta) * ringRadius, 0)
			* CFrame.Angles(0, 0, theta)
		LobbyBuildKit.makePart(
			string.format("ContainmentArm_%d", seg + 1),
			Vector3.new(0.85, 3.85, 1.15),
			segCf,
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("ContainmentGlow_%d", seg + 1),
			Vector3.new(0.32, 3.4, 1.25),
			segCf * CFrame.new(-0.32, 0, 0),
			accentColor,
			parent
		)
	end

	-- 3. Three distinct floating Charm cores (Utility, Core, Champion)
	local coreOffsets = {
		Vector3.new(-2.45, -1.05, 0.35),
		Vector3.new(0, 1.25, 0),
		Vector3.new(2.45, -1.05, 0.35),
	}
	for idx, coreSpec in ipairs(LobbyStationCatalog.CHARM_CORES) do
		local coreColor = LobbyBuildKit.hexColor3(coreSpec.hex)
		local coreCf = ringCenter
			* CFrame.new(coreOffsets[idx])
			* CFrame.Angles(math.rad(45), math.rad(35 * idx), math.rad(45))

		-- Faceted floating core diamond + translucent energy aura shell (3 semi-transparent total)
		LobbyBuildKit.makePart(
			"CharmCore_" .. coreSpec.name,
			Vector3.new(1.55, 1.55, 1.55),
			coreCf,
			coreColor,
			Enum.Material.Neon,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			"CharmAura_" .. coreSpec.name,
			Vector3.new(2.25, 2.25, 2.25),
			coreCf * CFrame.Angles(math.rad(30), math.rad(30), 0),
			coreColor,
			Enum.Material.Neon,
			false,
			parent,
			0.72
		)
	end

	-- Compact front charm legend plaque on hex base
	local legendPlate = LobbyBuildKit.makePart(
		"CharmLegendPlate",
		Vector3.new(6.8, 1.1, 0.25),
		pedCenter * CFrame.new(0, 0.8, 4.9),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		legendPlate,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"UTILITY · CORE · CHAMPION",
		nil,
		accentColor,
		45
	)

	LobbyBuildKit.buildStationPrompt("charms", baseCf * CFrame.new(0, padH + 3.2, 5.4), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

return table.freeze(LobbyWestLoadout)
