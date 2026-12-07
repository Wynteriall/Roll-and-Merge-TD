--!strict
-- Ticket 07: Production South Terraces & NW Sunset Pier modules (Y = 0):
-- Shop (open Syndicate supply drop-crate counter + featured item hologram),
-- Battlepass (stepped 3D milestone track rising to grand-reward pedestal, ~70s off Spawn),
-- Clan Hall (SW guild pavilion with tall holographic Clan Banner, Expedition table & Clan Shop),
-- Leaderboards (NW Sunset Pier curved translucent holo-glass panels + Top-3 3D Avatar Podiums).

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyStationCatalog = require("../LobbyStationCatalog")
local LobbyBuildKit = require("./LobbyBuildKit")

type ModuleSpec = LobbyLayoutConfig.ModuleSpec

local LobbyTerracesAndPier = {}

function LobbyTerracesAndPier.buildShop(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local goldHighlight = LobbyBuildKit.hexColor3("#FDE047")

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. Open armored Syndicate supply drop-crate counter
	local crateCf = baseCf * CFrame.new(0, padH, -1.2)
	LobbyBuildKit.makeColliderBox(
		"ShopCounterCollider",
		Vector3.new(15.2, 4.2, 8.2),
		crateCf * CFrame.new(0, 2.1, 0),
		parent
	)

	-- Main armored drop-crate lower hull & front counter
	LobbyBuildKit.makePart(
		"CrateBaseHull",
		Vector3.new(14.8, 3.4, 7.6),
		crateCf * CFrame.new(0, 1.7, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"CounterTop",
		Vector3.new(15.6, 0.55, 2.6),
		crateCf * CFrame.new(0, 3.65, 3.1),
		midColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"CounterFrontGlow",
		Vector3.new(14.6, 0.28, 0.35),
		crateCf * CFrame.new(0, 3.3, 4.35),
		accentColor,
		parent
	)

	-- Rear cargo wall & open hinged top lid tilted back 36 deg
	LobbyBuildKit.makePart(
		"CrateRearWall",
		Vector3.new(14.4, 4.2, 1.2),
		crateCf * CFrame.new(0, 5.2, -3.2),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"CrateOpenLid",
		Vector3.new(15.4, 0.9, 7.4),
		crateCf * CFrame.new(0, 7.8, -1.2) * CFrame.Angles(math.rad(-28), 0, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"LidUndersideGlow",
		Vector3.new(13.8, 0.24, 0.45),
		crateCf * CFrame.new(0, 6.2, 1.6) * CFrame.Angles(math.rad(-28), 0, 0),
		accentColor,
		parent
	)

	-- Twin hydraulic lid struts + side supply canisters
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if side < 0 then "HydraulicStrutL" else "HydraulicStrutR",
			Vector3.new(0.45, 4.8, 0.45),
			crateCf * CFrame.new(side * 6.4, 5.4, -0.6) * CFrame.Angles(math.rad(16), 0, 0),
			midColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeCylinder(
			if side < 0 then "SupplyCanisterL" else "SupplyCanisterR",
			3.2,
			2.2,
			baseCf * CFrame.new(side * 8.8, padH + 1.6, 1.2),
			darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			if side < 0 then "CanisterBandL" else "CanisterBandR",
			Vector3.new(2.35, 0.35, 2.35),
			baseCf * CFrame.new(side * 8.8, padH + 2.2, 1.2),
			accentColor,
			parent
		)
	end

	-- 2. Floating featured item hologram above central display plinth (2 semi-transparent parts)
	LobbyBuildKit.makeCylinder(
		"FeaturedPlinth",
		0.45,
		3.8,
		crateCf * CFrame.new(0, 3.65, 0.2),
		accentColor,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"FeaturedItemCore",
		Vector3.new(2.1, 2.1, 2.1),
		crateCf * CFrame.new(0, 5.8, 0.2) * CFrame.Angles(math.rad(35), math.rad(45), 0),
		goldHighlight,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"FeaturedItemAura",
		Vector3.new(3.0, 3.0, 3.0),
		crateCf * CFrame.new(0, 5.8, 0.2) * CFrame.Angles(math.rad(-25), math.rad(25), 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent,
		0.72
	)

	-- Front Syndicate Shop readout plaque
	local shopPlaque = LobbyBuildKit.makePart(
		"ShopCounterPlaque",
		Vector3.new(8.2, 1.6, 0.25),
		crateCf * CFrame.new(0, 1.8, 3.9),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		shopPlaque,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"FEATURED SUPPLY",
		{ "DAILY CRATES & BUNDLES" },
		accentColor,
		50
	)

	LobbyBuildKit.buildStationPrompt("shop", baseCf * CFrame.new(0, padH + 3.2, 4.8), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyTerracesAndPier.buildBattlepass(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local goldBright = LobbyBuildKit.hexColor3("#FDE047")

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. 5-step ascending 3D milestone progression track (local X = -9.6 -> +3.2)
	for stepIdx = 1, 5 do
		local sx = -10.0 + (stepIdx - 1) * 3.5
		local sh = 0.8 + stepIdx * 0.72
		local sz = -1.2 + math.sin((stepIdx - 1) * 0.55) * 1.4

		LobbyBuildKit.makePart(
			string.format("MilestoneStep_%d", stepIdx),
			Vector3.new(3.0, sh, 4.6),
			baseCf * CFrame.new(sx, padH + sh * 0.5, sz),
			if stepIdx % 2 == 0 then trimColor else darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("MilestoneTrim_%d", stepIdx),
			Vector3.new(2.8, 0.2, 0.35),
			baseCf * CFrame.new(sx, padH + sh + 0.1, sz + 2.2),
			accentColor,
			parent
		)
		-- Miniature floating reward node above each milestone step
		LobbyBuildKit.makePart(
			string.format("MilestoneNode_%d", stepIdx),
			Vector3.new(1.0, 1.0, 1.0),
			baseCf
				* CFrame.new(sx, padH + sh + 1.2, sz)
				* CFrame.Angles(math.rad(45), math.rad(45), 0),
			if stepIdx == 5 then goldBright else accentColor,
			Enum.Material.Neon,
			false,
			parent
		)
	end

	-- 2. Spotlighted Grand-Reward Showcase Pedestal at apex (local X = +8.2)
	local apexCf = baseCf * CFrame.new(8.2, padH, -1.2)
	LobbyBuildKit.makeCylinder(
		"GrandPedestalBase",
		4.6,
		7.6,
		apexCf * CFrame.new(0, 2.3, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeCylinder(
		"GrandPedestalRing",
		0.35,
		8.0,
		apexCf * CFrame.new(0, 4.65, 0),
		goldBright,
		Enum.Material.Neon,
		false,
		parent
	)

	-- Vertical translucent spotlight column (1 semi-transparent part)
	LobbyBuildKit.makeCylinder(
		"GrandSpotlightBeam",
		8.4,
		5.4,
		apexCf * CFrame.new(0, 8.9, 0),
		accentColor,
		Enum.Material.Neon,
		false,
		parent,
		0.78
	)

	-- Grand-Reward Champion Statue / Trophy centerpiece
	LobbyBuildKit.buildBlockyFigure(
		"GrandRewardChampion",
		apexCf * CFrame.new(0, 4.85, 0),
		goldBright,
		accentColor,
		1.15,
		"hero",
		parent
	)
	-- Crown accent atop grand reward champion
	LobbyBuildKit.makeNeonStrip(
		"GrandRewardCrown",
		Vector3.new(1.5, 0.45, 1.5),
		apexCf * CFrame.new(0, 10.9, 0),
		goldBright,
		parent
	)

	-- Rear backdrop fins framing the progression track
	LobbyBuildKit.makePart(
		"TrackBackdrop",
		Vector3.new(22.0, 6.2, 0.8),
		baseCf * CFrame.new(-1.0, padH + 3.1, -6.4),
		midColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"TrackBackdropGlow",
		Vector3.new(21.2, 0.32, 0.35),
		baseCf * CFrame.new(-1.0, padH + 5.8, -5.9),
		accentColor,
		parent
	)

	-- Bounded TIER 50 GRAND REWARD plaque on the grand pedestal
	local grandPlaque = LobbyBuildKit.makePart(
		"GrandRewardPlaque",
		Vector3.new(6.0, 1.4, 0.25),
		apexCf * CFrame.new(0, 2.2, 3.95),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		grandPlaque,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"TIER 50 REWARD",
		{ "CHAMPION SHOWCASE" },
		goldBright,
		50
	)

	LobbyBuildKit.buildStationPrompt("battlepass", baseCf * CFrame.new(0, padH + 3.2, 5.2), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyTerracesAndPier.buildClanHall(mod: ModuleSpec, parent: Folder): ()
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.5)

	-- 1. Guild pavilion 4 corner armored columns + open-sky overhead cross-beams
	local colX = 11.8
	local colZ = 7.8
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			LobbyBuildKit.makePart(
				string.format("PavilionCol_%d_%d", sx, sz),
				Vector3.new(2.0, 13.5, 2.0),
				baseCf * CFrame.new(sx * colX, padH + 6.75, sz * colZ),
				trimColor,
				Enum.Material.SmoothPlastic,
				true,
				parent
			)
			LobbyBuildKit.makeNeonStrip(
				string.format("PavilionColGlow_%d_%d", sx, sz),
				Vector3.new(0.32, 12.0, 0.32),
				baseCf * CFrame.new(sx * (colX - 0.95), padH + 6.75, sz * (colZ - 0.95)),
				accentColor,
				parent
			)
		end
	end
	-- Open-sky header beams connecting the 4 columns
	for _, sz in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if sz < 0 then "PavilionBeamN" else "PavilionBeamS",
			Vector3.new(colX * 2 + 2.4, 1.3, 1.8),
			baseCf * CFrame.new(0, padH + 13.8, sz * colZ),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end
	for _, sx in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if sx < 0 then "PavilionBeamW" else "PavilionBeamE",
			Vector3.new(1.8, 1.3, colZ * 2 + 2.0),
			baseCf * CFrame.new(sx * colX, padH + 13.8, 0),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	-- 2. Tall holographic Clan Banner flagpole totem at rear-center (local Z = -6.2, height ~17)
	local totemCf = baseCf * CFrame.new(0, padH, -6.2)
	LobbyBuildKit.makeCylinder(
		"BannerBase",
		1.4,
		4.2,
		totemCf * CFrame.new(0, 0.7, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makePart(
		"BannerMast",
		Vector3.new(0.9, 16.5, 0.9),
		totemCf * CFrame.new(0, 8.6, 0),
		midColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makePart(
		"BannerCrossbar",
		Vector3.new(6.8, 0.65, 0.75),
		totemCf * CFrame.new(0, 15.6, 0.55),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	-- Translucent holographic guild banner cloth (1 semi-transparent part)
	LobbyBuildKit.makePart(
		"HoloClanBanner",
		Vector3.new(5.6, 9.6, 0.18),
		totemCf * CFrame.new(0, 10.6, 0.75),
		accentColor,
		Enum.Material.Neon,
		false,
		parent,
		0.42
	)
	LobbyBuildKit.makeNeonStrip(
		"BannerEmblem",
		Vector3.new(2.4, 2.4, 0.28),
		totemCf * CFrame.new(0, 11.4, 0.86) * CFrame.Angles(0, 0, math.rad(45)),
		LobbyBuildKit.hexColor3("#FDE047"),
		parent
	)

	-- 3. Central Clan Expedition war-table (local Z = +1.8)
	local tableCf = baseCf * CFrame.new(-1.5, padH, 1.8)
	LobbyBuildKit.makePart(
		"ExpeditionTableBase",
		Vector3.new(8.4, 2.8, 5.2),
		tableCf * CFrame.new(0, 1.4, 0),
		darkSlate,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"ExpeditionMapSurface",
		Vector3.new(7.4, 0.18, 4.2),
		tableCf * CFrame.new(0, 2.9, 0),
		accentColor,
		parent,
		0.35
	)
	-- Miniature campaign route nodes atop war-table
	for idx, nx in ipairs({ -2.4, 0, 2.4 }) do
		LobbyBuildKit.makeNeonStrip(
			string.format("ExpeditionNode_%d", idx),
			Vector3.new(0.65, 0.9 + (idx % 2) * 0.5, 0.65),
			tableCf * CFrame.new(nx, 3.45, (idx - 2) * 0.75),
			if idx == 2 then LobbyBuildKit.hexColor3("#FDE047") else accentColor,
			parent
		)
	end

	-- 4. Clan Shop terminal kiosk (local X = +8.5, Z = -0.8)
	local kioskCf = baseCf * CFrame.new(8.2, padH, -0.8) * CFrame.Angles(0, math.rad(-25), 0)
	LobbyBuildKit.makePart(
		"ClanShopKiosk",
		Vector3.new(3.8, 5.6, 2.0),
		kioskCf * CFrame.new(0, 2.8, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)
	local kioskScreen = LobbyBuildKit.makePart(
		"ClanShopScreen",
		Vector3.new(3.2, 2.4, 0.25),
		kioskCf * CFrame.new(0, 3.7, 1.05),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.attachBoundedTextGui(
		kioskScreen,
		LobbyBuildKit.FACE_TOWARD_PLAYER,
		"CLAN SHOP",
		{ "GUILD PERKS & CRATES" },
		accentColor,
		45
	)

	LobbyBuildKit.buildStationPrompt("clan_hall", baseCf * CFrame.new(0, padH + 3.2, 6.8), parent)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

function LobbyTerracesAndPier.buildLeaderboards(mod: ModuleSpec, parent: Folder): ()
	-- Placed on NW Sunset Pier: local +Z faces SE toward Dais; local -Z backs onto the NW Sunset Sun!
	local baseCf = LobbyBuildKit.getModuleCFrame(mod)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local silverColor = LobbyBuildKit.hexColor3("#E2E8F0")
	local bronzeColor = LobbyBuildKit.hexColor3("#FB923C")

	local _, padH = LobbyBuildKit.buildBasePad(mod, baseCf, parent, 0.45)

	-- 1. Three curved translucent holo-glass leaderboard panels letting the Sunset Sun shine through
	-- Only 3 semi-transparent glass panes total!
	local panelConfigs = {
		{ x = -8.4, z = -3.8, yawDeg = 18 },
		{ x = 0, z = -5.1, yawDeg = 0 },
		{ x = 8.4, z = -3.8, yawDeg = -18 },
	}
	local sampleRanks = {
		{ "#1  APEX_COMMANDER", "#2  NOVA_STRIKER", "#3  VANGUARD_X" },
		{ "#1  IRON_DUELIST", "#2  CYBER_BLADE", "#3  TITAN_ZERO" },
		{ "#1  SKY_WARDENS", "#2  EMBER_FLEET", "#3  STAR_LEGION" },
	}

	for idx, cfg in ipairs(panelConfigs) do
		local boardTitle = LobbyStationCatalog.LEADERBOARD_BOARDS[idx]
		local pCf = baseCf
			* CFrame.new(cfg.x, padH + 5.8, cfg.z)
			* CFrame.Angles(0, math.rad(cfg.yawDeg), 0)

		-- Translucent holo-glass panel (Transparency = 0.72 so Sunset Sun glows cleanly through)
		local glass = LobbyBuildKit.makePart(
			string.format("HoloGlassPanel_%d", idx),
			Vector3.new(7.4, 8.2, 0.28),
			pCf,
			accentColor,
			Enum.Material.SmoothPlastic,
			false,
			parent,
			0.72
		)
		LobbyBuildKit.attachBoundedTextGui(
			glass,
			LobbyBuildKit.FACE_TOWARD_PLAYER,
			boardTitle,
			sampleRanks[idx],
			accentColor,
			60,
			0.45
		)

		-- Slim top & bottom architectural rails + neon edge trim
		LobbyBuildKit.makePart(
			string.format("GlassRailTop_%d", idx),
			Vector3.new(7.8, 0.55, 0.55),
			pCf * CFrame.new(0, 4.3, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			string.format("GlassRailBot_%d", idx),
			Vector3.new(7.8, 0.75, 0.75),
			pCf * CFrame.new(0, -4.35, 0),
			trimColor,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("GlassGlowTop_%d", idx),
			Vector3.new(7.4, 0.18, 0.62),
			pCf * CFrame.new(0, 4.62, 0),
			accentColor,
			parent
		)
	end

	-- 2. Top-3 3D Avatar Podiums (#1 Gold Center, #2 Silver Left, #3 Bronze Right)
	local podiumSpecs = {
		{ rank = "#2", x = -5.6, height = 2.6, color = silverColor, scale = 0.96 },
		{ rank = "#1", x = 0, height = 3.8, color = accentColor, scale = 1.12 },
		{ rank = "#3", x = 5.6, height = 1.9, color = bronzeColor, scale = 0.92 },
	}
	for idx, pod in ipairs(podiumSpecs) do
		local podCf = baseCf * CFrame.new(pod.x, padH, 2.2)

		LobbyBuildKit.makePart(
			string.format("PodiumBlock_%d", idx),
			Vector3.new(4.4, pod.height, 4.2),
			podCf * CFrame.new(0, pod.height * 0.5, 0),
			darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			string.format("PodiumTrim_%d", idx),
			Vector3.new(4.55, 0.24, 4.35),
			podCf * CFrame.new(0, pod.height + 0.12, 0),
			pod.color,
			parent
		)

		-- Top-3 Avatar Statue silhouetted against the Sunset Sun
		LobbyBuildKit.buildBlockyFigure(
			string.format("TopAvatar_%d", idx),
			podCf * CFrame.new(0, pod.height + 0.24, 0),
			pod.color,
			accentColor,
			pod.scale,
			"hero",
			parent
		)

		-- Bounded front rank plaque (#1 / #2 / #3)
		local rankPlate = LobbyBuildKit.makePart(
			string.format("RankPlaque_%d", idx),
			Vector3.new(2.8, 1.25, 0.24),
			podCf * CFrame.new(0, math.min(pod.height * 0.55, 1.8), 2.2),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.attachBoundedTextGui(
			rankPlate,
			LobbyBuildKit.FACE_TOWARD_PLAYER,
			pod.rank,
			nil,
			pod.color,
			50
		)
	end

	LobbyBuildKit.buildStationPrompt(
		"leaderboards",
		baseCf * CFrame.new(0, padH + 3.2, 6.0),
		parent
	)
	LobbyBuildKit.buildOverheadSign(mod, baseCf, parent)
end

return table.freeze(LobbyTerracesAndPier)
