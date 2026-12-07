--!strict
-- Ticket 06: Production East Combat & Patrol Wing (Y = 0):
-- PvP Arena (NE Pier holo-duel ring, 4 corner pylons, 2 opposing fighter statues, VS emblem, 2 duel pads)
-- AFK Patrol (East cloud-edge firing balcony, deployed Units aiming at holo-bugs, stacked Gold Vault).

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyBuildKit = require("./LobbyBuildKit")

type ModuleSpec = LobbyLayoutConfig.ModuleSpec

local LobbyEastCombat = {}

function LobbyEastCombat.buildPvpArena(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local challengerBlue = LobbyBuildKit.hexColor3("#38BDF8")
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. Raised walkable 3D holo-duel ring (local Z = -1.6)
	local ringCf = baseCf * CFrame.new(0, padH, -1.6)
	local ringW = 18.0
	local ringD = 10.6
	local ringH = 1.1

	LobbyBuildKit.makePart(
		"DuelRingStage",
		Vector3.new(ringW, ringH, ringD),
		ringCf * CFrame.new(0, ringH * 0.5, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)

	-- Glowing perimeter neon border & glowing center divider
	LobbyBuildKit.makeNeonStrip(
		"RingBorderN",
		Vector3.new(ringW, 0.18, 0.3),
		ringCf * CFrame.new(0, ringH + 0.09, -ringD * 0.5 + 0.2),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"RingBorderS",
		Vector3.new(ringW, 0.18, 0.3),
		ringCf * CFrame.new(0, ringH + 0.09, ringD * 0.5 - 0.2),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"RingBorderW",
		Vector3.new(0.3, 0.18, ringD),
		ringCf * CFrame.new(-ringW * 0.5 + 0.2, ringH + 0.09, 0),
		challengerBlue,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"RingBorderE",
		Vector3.new(0.3, 0.18, ringD),
		ringCf * CFrame.new(ringW * 0.5 - 0.2, ringH + 0.09, 0),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"CenterDivider",
		Vector3.new(0.35, 0.16, ringD - 0.8),
		ringCf * CFrame.new(0, ringH + 0.08, 0),
		accentColor,
		parent
	)

	-- 2. Four corner armored pylons with glowing neon tips & faint holo corner beams (4 semi-transparent)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local cornerColor = if sx < 0 then challengerBlue else accentColor
			local px = sx * (ringW * 0.5 - 0.6)
			local pz = sz * (ringD * 0.5 - 0.6)
			LobbyBuildKit.makePart(
				string.format("CornerPylon_%d_%d", sx, sz),
				Vector3.new(1.2, 5.8, 1.2),
				ringCf * CFrame.new(px, ringH + 2.9, pz),
				trimColor,
				Enum.Material.SmoothPlastic,
				true,
				parent
			)
			LobbyBuildKit.makeNeonStrip(
				string.format("CornerTip_%d_%d", sx, sz),
				Vector3.new(1.35, 1.1, 1.35),
				ringCf * CFrame.new(px, ringH + 6.2, pz),
				cornerColor,
				parent
			)
		end
	end

	-- 2 translucent holo rope beams along north/south sides (2 semi-transparent parts total)
	for _, sz in ipairs({ -1, 1 }) do
		LobbyBuildKit.makeNeonStrip(
			if sz < 0 then "HoloBarrierN" else "HoloBarrierS",
			Vector3.new(ringW - 2.0, 0.22, 0.14),
			ringCf * CFrame.new(0, ringH + 4.4, sz * (ringD * 0.5 - 0.6)),
			accentColor,
			parent,
			0.55
		)
	end

	-- 3. Two opposing blocky fighter statues facing each other across the divider
	LobbyBuildKit.buildBlockyFigure(
		"FighterBlue",
		ringCf * CFrame.new(-4.8, ringH, 0) * CFrame.Angles(0, math.rad(90), 0),
		challengerBlue,
		LobbyBuildKit.hexColor3("#00E5FF"),
		1.05,
		"duel",
		parent
	)
	LobbyBuildKit.buildBlockyFigure(
		"FighterRed",
		ringCf * CFrame.new(4.8, ringH, 0) * CFrame.Angles(0, math.rad(-90), 0),
		accentColor,
		LobbyBuildKit.hexColor3("#FDE047"),
		1.05,
		"duel",
		parent
	)

	-- 4. Floating VS emblem centered above duel ring (diamond neon frame + bounded double-sided VS)
	local vsCf = ringCf * CFrame.new(0, ringH + 5.8, 0)
	LobbyBuildKit.makeNeonStrip(
		"VsDiamondFrame",
		Vector3.new(3.2, 3.2, 0.28),
		vsCf * CFrame.Angles(0, 0, math.rad(45)),
		accentColor,
		parent
	)
	local vsCore = LobbyBuildKit.makePart(
		"VsCorePlate",
		Vector3.new(3.1, 2.3, 0.45),
		vsCf,
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		vsCore,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"VS",
		nil,
		accentColor,
		55
	)
	LobbyBuildKit.attachBoundedTextGui(
		vsCore,
		LobbyBuildKit.FACE_AWAY_FROM_PLAYER,
		"VS",
		nil,
		accentColor,
		55
	)

	-- 5. Two front quick-duel queue pads facing the Command Dais (local Z = +6.4)
	local duelPads = {
		{
			tag = "QueuePad_1",
			padId = "pvp_duel_1",
			x = -5.5,
			color = challengerBlue,
			hex = "#38BDF8",
		},
		{
			tag = "QueuePad_2",
			padId = "pvp_duel_2",
			x = 5.5,
			color = accentColor,
			hex = mod.accentHex,
		},
	}
	for _, dp in ipairs(duelPads) do
		local ring = LobbyBuildKit.makeCylinder(
			dp.tag .. "_Ring",
			0.22,
			4.0,
			baseCf * CFrame.new(dp.x, padH + 0.11, 6.4),
			dp.color,
			Enum.Material.Neon,
			false,
			parent
		)
		LobbyBuildKit.tagLaunchPadVisual(ring, dp.padId, dp.hex)
		LobbyBuildKit.makeCylinder(
			dp.tag .. "_Core",
			0.26,
			3.1,
			baseCf * CFrame.new(dp.x, padH + 0.13, 6.4),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.buildLaunchPadTrigger(
			dp.padId,
			Vector3.new(4.8, 5.5, 4.8),
			baseCf * CFrame.new(dp.x, padH + 2.75, 6.4),
			parent
		)
	end

	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

local function buildHoloBugDrone(name: string, bugCf: CFrame, parent: Folder): ()
	local bugShell = LobbyBuildKit.hexColor3("#A855F7")
	local bugEmber = LobbyBuildKit.hexColor3("#FF453A")

	-- Compact insectoid alien holo-drone (5 parts, 2 semi-transparent wings)
	LobbyBuildKit.makePart(
		name .. "_Body",
		Vector3.new(1.5, 1.1, 2.4),
		bugCf,
		bugShell,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		name .. "_EyeCore",
		Vector3.new(1.0, 0.45, 0.5),
		bugCf * CFrame.new(0, 0.1, 1.15),
		bugEmber,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		name .. "_Abdomen",
		Vector3.new(1.1, 0.85, 1.2),
		bugCf * CFrame.new(0, -0.1, -1.55),
		bugEmber,
		parent
	)
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			name .. (if side < 0 then "_WingL" else "_WingR"),
			Vector3.new(2.2, 0.14, 1.0),
			bugCf * CFrame.new(side * 1.6, 0.55, -0.1) * CFrame.Angles(0, 0, side * math.rad(22)),
			bugEmber,
			Enum.Material.Neon,
			false,
			parent,
			0.65
		)
	end
end

function LobbyEastCombat.buildAfkPatrol(mod: ModuleSpec, parent: Folder): ()
	-- Local +Z faces West (inward toward Dais for Gold Vault); local -Z faces East (cloud edge!)
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local cyanLaser = LobbyBuildKit.hexColor3("#38BDF8")
	local goldBright = LobbyBuildKit.hexColor3("#FDE047")

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. Cantilevered East cloud-edge firing balcony & reinforced guardrail parapet (Z = -12.4)
	LobbyBuildKit.makePart(
		"FiringBalconyDeck",
		Vector3.new(22.0, 0.45, 10.0),
		baseCf * CFrame.new(0, padH + 0.225, -7.2),
		darkSlate,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makePart(
		"CloudParapetGuard",
		Vector3.new(22.4, 3.2, 0.85),
		baseCf * CFrame.new(0, padH + 1.6, -12.2),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"ParapetTopGlow",
		Vector3.new(22.0, 0.22, 0.35),
		baseCf * CFrame.new(0, padH + 3.32, -12.2),
		accentColor,
		parent
	)

	-- 2. Three deployed blocky Units aiming outward over the East railing (-Z) at holo-bugs
	local patrolX = { -7.0, 0, 7.0 }
	local bugHeights = { 6.2, 7.8, 5.8 }
	for idx, ux in ipairs(patrolX) do
		local turretPadCf = baseCf * CFrame.new(ux, padH + 0.45, -8.5)
		LobbyBuildKit.makeCylinder(
			string.format("PatrolPad_%d", idx),
			0.2,
			3.8,
			turretPadCf * CFrame.new(0, 0.1, 0),
			accentColor,
			Enum.Material.Neon,
			false,
			parent
		)
		-- Unit faces local -Z (180 deg) outward over the clouds
		LobbyBuildKit.buildBlockyFigure(
			string.format("PatrolUnit_%d", idx),
			turretPadCf * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, math.rad(180), 0),
			midColor,
			cyanLaser,
			0.95,
			if idx == 2 then "sniper" else "rifle",
			parent
		)

		-- Hovering holographic alien bug-drone beyond East railing (facing back toward carrier +Z)
		local bugPos = Vector3.new(ux * 1.15, padH + bugHeights[idx], -18.5 - (idx % 2) * 2.2)
		buildHoloBugDrone(string.format("HoloBug_%d", idx), baseCf * CFrame.new(bugPos), parent)

		-- Crisp laser tracer streak from unit toward bug (opaque thin neon rod, 0 overdraw)
		local muzzleLocal = Vector3.new(ux - 0.8, padH + 3.5, -10.8)
		local delta = bugPos - muzzleLocal
		local len = delta.Magnitude * 0.65
		local midPt = muzzleLocal + delta * 0.45
		local worldMuzzle = (baseCf * CFrame.new(midPt)).Position
		local worldBug = (baseCf * CFrame.new(bugPos)).Position
		LobbyBuildKit.makeNeonStrip(
			string.format("PatrolTracer_%d", idx),
			Vector3.new(0.16, 0.16, len),
			CFrame.lookAt(worldMuzzle, worldBug),
			cyanLaser,
			parent
		)
	end

	-- 3. Stacked 3D Gold Vault on the inner-deck side (local Z = +6.2, accessible from Command Dais)
	local vaultCf = baseCf * CFrame.new(0, padH, 6.2)
	LobbyBuildKit.makePart(
		"GoldVaultBase",
		Vector3.new(13.5, 1.2, 6.8),
		vaultCf * CFrame.new(0, 0.6, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeColliderBox(
		"GoldVaultCollider",
		Vector3.new(12.2, 5.2, 5.8),
		vaultCf * CFrame.new(0, 3.2, 0),
		parent
	)
	-- Armored vault pillars & roof canopy
	for _, sx in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if sx < 0 then "VaultPillarL" else "VaultPillarR",
			Vector3.new(1.4, 5.4, 5.6),
			vaultCf * CFrame.new(sx * 5.8, 3.8, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end
	LobbyBuildKit.makePart(
		"VaultCanopy",
		Vector3.new(13.6, 1.0, 6.2),
		vaultCf * CFrame.new(0, 6.8, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"VaultCanopyTrim",
		Vector3.new(13.0, 0.25, 0.35),
		vaultCf * CFrame.new(0, 6.8, 3.15),
		accentColor,
		parent
	)

	-- Stacked gleaming gold ingot/crate pyramid inside vault
	local stackRows = {
		{ y = 1.85, count = 3, spacing = 2.8, size = Vector3.new(2.3, 1.3, 2.2) },
		{ y = 3.15, count = 2, spacing = 2.8, size = Vector3.new(2.2, 1.2, 2.0) },
		{ y = 4.35, count = 1, spacing = 0, size = Vector3.new(2.1, 1.15, 1.9) },
	}
	for rowIdx, row in ipairs(stackRows) do
		local startX = -((row.count - 1) * row.spacing) * 0.5
		for col = 1, row.count do
			local ix = startX + (col - 1) * row.spacing
			LobbyBuildKit.makePart(
				string.format("GoldCrate_%d_%d", rowIdx, col),
				row.size,
				vaultCf * CFrame.new(ix, row.y, 0),
				if rowIdx == 3 then goldBright else accentColor,
				if rowIdx == 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
	end

	-- Bounded front vault plaque facing Command Dais
	local vaultPlaque = LobbyBuildKit.makePart(
		"GoldVaultPlaque",
		Vector3.new(7.4, 1.1, 0.28),
		vaultCf * CFrame.new(0, 0.65, 3.48),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		vaultPlaque,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"AFK GOLD VAULT",
		nil,
		accentColor,
		50
	)

	LobbyBuildKit.buildStationPrompt("afk_patrol", baseCf * CFrame.new(0, padH + 3.2, 9.6), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

return table.freeze(LobbyEastCombat)
