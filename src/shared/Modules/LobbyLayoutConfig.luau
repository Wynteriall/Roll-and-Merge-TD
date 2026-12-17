--!strict
-- Pure-Luau layout & palette manifest for the Symmetrical 3-Tier Floating Sky-Carrier HQ.
-- Zero Roblox runtime dependencies so offline Lune unit tests can require and validate it directly.

export type Vec3 = {
	x: number,
	y: number,
	z: number,
}

export type Rgb = {
	r: number,
	g: number,
	b: number,
}

export type TierId = "base" | "mid" | "top"

export type DeckSlabSpec = {
	id: string,
	tier: TierId,
	pos: Vec3,
	size: Vec3,
	colorHex: string,
}

export type StairSpec = {
	id: string,
	fromTier: TierId,
	toTier: TierId,
	pos: Vec3,
	width: number,
	run: number,
	dir: Vec3, -- Unit horizontal direction from top toward bottom
	steps: number,
}

export type RailingSpec = {
	id: string,
	tier: TierId,
	startPos: Vec3,
	endPos: Vec3,
	height: number,
}

export type ThrusterSpec = {
	id: string,
	pos: Vec3,
	radius: number,
	height: number,
}

export type ModuleCategory =
	"spawn"
	| "hub"
	| "launch"
	| "loadout"
	| "combat"
	| "social"
	| "rewards"

export type ModuleSpec = {
	id: string,
	signText: string,
	zone: string,
	category: ModuleCategory,
	tier: TierId,
	pos: Vec3,
	size: Vec3,
	rotDeg: number,
	accentHex: string,
}

export type MothershipSpec = {
	pos: Vec3,
	wingspan: number,
	pitchDeg: number,
}

export type CelestialSpec = {
	pos: Vec3,
	radius: number,
	colorHex: string,
}

export type SkyboxSpec = {
	mothership: MothershipSpec,
	sunsetSun: CelestialSpec,
	brightMoon: CelestialSpec,
	starCount: number,
	cloudMinY: number,
	cloudMaxY: number,
}

export type LightingSpec = {
	prioritizeLightingQuality: boolean,
	clockTime: number,
	geographicLatitude: number,
	brightness: number,
	exposureCompensation: number,
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereHaze: number,
	atmosphereGlare: number,
	atmosphereColorHex: string,
	atmosphereDecayHex: string,
	outdoorAmbientHex: string,
	ambientHex: string,
	colorShiftTopHex: string,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
}

export type BenchmarkStationConfig = {
	id: string,
	title: string,
	position: Vec3,
	lookTarget: Vec3,
	sweepDeg: number,
}

local function v3(x: number, y: number, z: number): Vec3
	return table.freeze({ x = x, y = y, z = z })
end

local function makeDeckSlab(
	id: string,
	tier: TierId,
	pos: Vec3,
	size: Vec3,
	colorHex: string
): DeckSlabSpec
	return table.freeze({
		id = id,
		tier = tier,
		pos = pos,
		size = size,
		colorHex = colorHex,
	})
end

local function makeStair(
	id: string,
	fromTier: TierId,
	toTier: TierId,
	pos: Vec3,
	width: number,
	run: number,
	dir: Vec3,
	steps: number
): StairSpec
	return table.freeze({
		id = id,
		fromTier = fromTier,
		toTier = toTier,
		pos = pos,
		width = width,
		run = run,
		dir = dir,
		steps = steps,
	})
end

local function makeRailing(
	id: string,
	tier: TierId,
	startPos: Vec3,
	endPos: Vec3,
	height: number
): RailingSpec
	return table.freeze({
		id = id,
		tier = tier,
		startPos = startPos,
		endPos = endPos,
		height = height,
	})
end

local function makeModule(
	id: string,
	signText: string,
	zone: string,
	category: ModuleCategory,
	tier: TierId,
	pos: Vec3,
	size: Vec3,
	rotDeg: number,
	accentHex: string
): ModuleSpec
	return table.freeze({
		id = id,
		signText = signText,
		zone = zone,
		category = category,
		tier = tier,
		pos = pos,
		size = size,
		rotDeg = rotDeg,
		accentHex = accentHex,
	})
end

local LobbyLayoutConfig = {}

LobbyLayoutConfig.SERVER_FOLDER_NAME = "SkyCarrierLobby"
LobbyLayoutConfig.CLIENT_FOLDER_NAME = "SkyCarrierClientVisuals"
LobbyLayoutConfig.MODULES_FOLDER_NAME = "Modules"

LobbyLayoutConfig.FOOTPRINT = table.freeze({
	width = 192,
	depth = 184,
	minX = -96,
	maxX = 96,
	minZ = -92,
	maxZ = 92,
})

LobbyLayoutConfig.TIERS = table.freeze({
	base = 0,
	mid = 4,
	top = 8,
})

LobbyLayoutConfig.PALETTE = table.freeze({
	hq = table.freeze({
		deckBase = "#CBD5E1",
		deckMid = "#94A3B8",
		hullTrim = "#3B485E",
		primaryAccent = "#06B6D4",
		stepMarker = "#FFA64D",
		thrusterGlow = "#38BDF8",
		signBackground = "#1E293B",
		signText = "#F8FAFC",
	}),
	mothership = table.freeze({
		hullPrimary = "#141620",
		armorRibs = "#242838",
		emberAccent = "#FF453A",
		secondaryVent = "#FF8A3D",
	}),
	sky = table.freeze({
		sunsetSun = "#FFF4BE",
		brightMoon = "#DAF6FF",
		cloudTop = "#E8C4DD",
		cloudUnderside = "#786798",
	}),
})

-- The arena keeps the original server preset. Only the lobby client uses dusk.
LobbyLayoutConfig.DUSK = table.freeze({
	prioritizeLightingQuality = true,
	clockTime = 18.45,
	geographicLatitude = 18,
	brightness = 2.2,
	exposureCompensation = 0.08,
	atmosphereDensity = 0.21,
	atmosphereOffset = 0.12,
	atmosphereHaze = 1.65,
	atmosphereGlare = 0,
	atmosphereColorHex = "#FFB59D",
	atmosphereDecayHex = "#644C9F",
	outdoorAmbientHex = "#7883B1",
	ambientHex = "#625579",
	colorShiftTopHex = "#FFC695",
	bloomIntensity = 0.13,
	bloomSize = 20,
	bloomThreshold = 1.45,
}) :: LightingSpec

LobbyLayoutConfig.LIGHTING = table.freeze({
	prioritizeLightingQuality = true,
	clockTime = 17.6,
	geographicLatitude = 18,
	brightness = 2.0,
	exposureCompensation = 0.05,
	atmosphereDensity = 0.18,
	atmosphereOffset = 0.15,
	atmosphereHaze = 1.4,
	atmosphereGlare = 0.25,
	atmosphereColorHex = "#F99660",
	atmosphereDecayHex = "#1C1E3E",
	outdoorAmbientHex = "#1C2648",
	ambientHex = "#241E38",
	colorShiftTopHex = "#FFE08A",
	bloomIntensity = 0.52,
	bloomSize = 22,
	bloomThreshold = 1.12,
}) :: LightingSpec

-- Separate the three elevations by value as well as hue under the cool twilight fill.
local floor = table.freeze({
	field = "#808B98",
	landing = "#BCA995",
	arrival = "#D6D8D2",
	perimeter = "#737E87",
	tread = "#9B9D9F",
	wearSeed = 71349,
	scuff = "#423F3D",
})
LobbyLayoutConfig.FLOOR = floor

-- Abut same-height slabs edge to edge so their concrete and wear masks never overlap.
local deckSlabs: { DeckSlabSpec } = {
	-- Tier 1 (Y = 0)
	makeDeckSlab("CoreMainDeck", "base", v3(0, -2, 8), v3(188, 4, 76), floor.field),
	makeDeckSlab("NorthLaunchApron", "base", v3(0, -2, -57), v3(124, 4, 54), floor.field),
	makeDeckSlab("NorthProwCap", "base", v3(0, -2, -88), v3(28, 4, 8), floor.perimeter),
	makeDeckSlab("NwSunsetPier", "base", v3(-79, -2, -48), v3(34, 4, 36), floor.perimeter),
	makeDeckSlab("NePvpPier", "base", v3(79, -2, -48), v3(34, 4, 36), floor.perimeter),
	makeDeckSlab("SwClanTerrace", "base", v3(-66, -2, 65), v3(56, 4, 38), floor.perimeter),
	makeDeckSlab("SeBattlepassTerrace", "base", v3(66, -2, 65), v3(56, 4, 38), floor.perimeter),
	-- Tier 2 (Y = +4). One solid landing from the dais to the stern, beneath both stair flanks.
	makeDeckSlab("CenterCommandDais", "mid", v3(0, 2, 4), v3(62, 4, 50), floor.landing),
	makeDeckSlab("SouthArrivalPromenade", "mid", v3(0, 2, 60.5), v3(76, 4, 63), floor.landing),
	makeDeckSlab("NorthBreachPier", "mid", v3(0, 2, -71), v3(42, 4, 34), floor.landing),
	-- Tier 3 (Y = +8)
	makeDeckSlab("SouthArrivalDeck", "top", v3(0, 6, 73), v3(76, 4, 38), floor.arrival),
}
LobbyLayoutConfig.DECK_SLABS = table.freeze(deckSlabs)

-- Symmetrical walkable stepped staircases (0.5 stud step rise)
local stairsList: { StairSpec } = {
	makeStair("GrandCentralStairs", "top", "mid", v3(0, 6, 48), 24, 12, v3(0, 0, -1), 8),
	makeStair("SwTerraceStairs", "top", "base", v3(-44, 4, 78), 10, 12, v3(-1, 0, 0), 16),
	makeStair("SeTerraceStairs", "top", "base", v3(44, 4, 78), 10, 12, v3(1, 0, 0), 16),
	makeStair("DaisNorthStairs", "mid", "base", v3(0, 2, -25), 24, 8, v3(0, 0, -1), 8),
	makeStair("DaisWestStairs", "mid", "base", v3(-35, 2, 4), 16, 8, v3(-1, 0, 0), 8),
	makeStair("DaisEastStairs", "mid", "base", v3(35, 2, 4), 16, 8, v3(1, 0, 0), 8),
	makeStair("BreachPierSouthStairs", "mid", "base", v3(0, 2, -50), 24, 8, v3(0, 0, 1), 8),
}
LobbyLayoutConfig.STAIRS = table.freeze(stairsList)

-- 4 symmetrical corner underside hover-thrusters
LobbyLayoutConfig.HOVER_THRUSTERS = table.freeze({
	table.freeze({ id = "Thruster_NW", pos = v3(-74, -10, -48), radius = 10, height = 10 }),
	table.freeze({ id = "Thruster_NE", pos = v3(74, -10, -48), radius = 10, height = 10 }),
	table.freeze({ id = "Thruster_SW", pos = v3(-70, -10, 64), radius = 10, height = 10 }),
	table.freeze({ id = "Thruster_SE", pos = v3(70, -10, 64), radius = 10, height = 10 }),
}) :: { ThrusterSpec }

-- Symmetrical perimeter safety railings leaving stair openings clear
local railingsList: { RailingSpec } = {
	-- Tier 3 South Arrival Deck outer edges
	makeRailing("Rail_T3_South", "top", v3(-37.5, 8, 91.5), v3(37.5, 8, 91.5), 3.5),
	makeRailing("Rail_T3_WestNorth", "top", v3(-37.5, 8, 54.5), v3(-37.5, 8, 72.5), 3.5),
	makeRailing("Rail_T3_EastNorth", "top", v3(37.5, 8, 54.5), v3(37.5, 8, 72.5), 3.5),
	makeRailing("Rail_T3_WestSouth", "top", v3(-37.5, 8, 83.5), v3(-37.5, 8, 91.5), 3.5),
	makeRailing("Rail_T3_EastSouth", "top", v3(37.5, 8, 83.5), v3(37.5, 8, 91.5), 3.5),
	makeRailing("Rail_T3_NorthLeft", "top", v3(-37.5, 8, 54.5), v3(-12.5, 8, 54.5), 3.5),
	makeRailing("Rail_T3_NorthRight", "top", v3(12.5, 8, 54.5), v3(37.5, 8, 54.5), 3.5),

	-- Tier 2 North Breach Pier outer sides & north prow
	makeRailing("Rail_T2_BreachNorth", "mid", v3(-20.5, 4, -87.5), v3(20.5, 4, -87.5), 3.5),
	makeRailing("Rail_T2_BreachWest", "mid", v3(-20.5, 4, -87.5), v3(-20.5, 4, -54.5), 3.5),
	makeRailing("Rail_T2_BreachEast", "mid", v3(20.5, 4, -87.5), v3(20.5, 4, -54.5), 3.5),

	-- Tier 1 West & East main wing cloud edges
	makeRailing("Rail_T1_WestMain", "base", v3(-93.5, 0, -29.5), v3(-93.5, 0, 83.5), 3.5),
	makeRailing("Rail_T1_EastMain", "base", v3(93.5, 0, -29.5), v3(93.5, 0, 83.5), 3.5),

	-- Tier 1 NW & NE Cantilevered Pier rims
	makeRailing("Rail_T1_NwOuter", "base", v3(-95.5, 0, -65.5), v3(-95.5, 0, -30.5), 3.5),
	makeRailing("Rail_T1_NeOuter", "base", v3(95.5, 0, -65.5), v3(95.5, 0, -30.5), 3.5),
	makeRailing("Rail_T1_NwNorth", "base", v3(-95.5, 0, -65.5), v3(-62.5, 0, -65.5), 3.5),
	makeRailing("Rail_T1_NeNorth", "base", v3(62.5, 0, -65.5), v3(95.5, 0, -65.5), 3.5),

	-- Tier 1 North Launch Apron rims
	makeRailing("Rail_T1_NorthWest", "base", v3(-61.5, 0, -83.5), v3(-21.5, 0, -83.5), 3.5),
	makeRailing("Rail_T1_NorthEast", "base", v3(21.5, 0, -83.5), v3(61.5, 0, -83.5), 3.5),

	-- Tier 1 SW & SE Outer Terrace south edges
	makeRailing("Rail_T1_SwSouth", "base", v3(-93.5, 0, 83.5), v3(-38.5, 0, 83.5), 3.5),
	makeRailing("Rail_T1_SeSouth", "base", v3(38.5, 0, 83.5), v3(93.5, 0, 83.5), 3.5),
}
LobbyLayoutConfig.RAILINGS = table.freeze(railingsList)

-- All 15 locked Lobby modules matching .scratch/lobby-sky-carrier/spec.md
local modulesList: { ModuleSpec } = {
	makeModule(
		"hq_spawn",
		"HQ SPAWN",
		"Tier 3 South Photo Deck",
		"spawn",
		"top",
		v3(0, 8, 76),
		v3(20, 1, 14),
		0,
		"#06B6D4"
	),
	makeModule(
		"command_tablet",
		"COMMAND TABLET",
		"Tier 2 Center Dais",
		"hub",
		"mid",
		v3(0, 4, 4),
		v3(28, 6, 18),
		0,
		"#00E5FF"
	),
	makeModule(
		"mothership_breach",
		"MOTHERSHIP BREACH",
		"Tier 2 North Prow",
		"launch",
		"mid",
		v3(0, 4, -70),
		v3(26, 25, 18),
		0,
		"#FF453A"
	),
	makeModule(
		"coop_2p",
		"2P CO-OP",
		"Tier 1 North Launch",
		"launch",
		"base",
		v3(-38, 0, -66),
		v3(32, 7, 18),
		-15,
		"#38BDF8"
	),
	makeModule(
		"coop_4p",
		"4P CO-OP",
		"Tier 1 North Launch",
		"launch",
		"base",
		v3(38, 0, -66),
		v3(34, 7, 18),
		15,
		"#FB923C"
	),
	makeModule(
		"server_buffs",
		"SERVER BUFFS",
		"Tier 1 North Launch",
		"hub",
		"base",
		v3(20, 0, -46),
		v3(7, 15, 7),
		0,
		"#34D399"
	),
	makeModule(
		"leaderboards",
		"LEADERBOARDS",
		"Tier 1 NW Pier",
		"social",
		"base",
		v3(-72, 0, -46),
		v3(28, 14, 16),
		-45,
		"#FDE047"
	),
	makeModule(
		"pvp_arena",
		"PVP ARENA",
		"Tier 1 NE Pier",
		"combat",
		"base",
		v3(72, 0, -46),
		v3(26, 10, 18),
		45,
		"#F43F5E"
	),
	makeModule(
		"units",
		"UNITS",
		"Tier 1 West Loadout",
		"loadout",
		"base",
		v3(-78, 0, -12),
		v3(22, 12, 16),
		-90,
		"#3B82F6"
	),
	makeModule(
		"classes",
		"CLASSES",
		"Tier 1 West Loadout",
		"loadout",
		"base",
		v3(-80, 0, 12),
		v3(22, 13, 16),
		-90,
		"#2DD4BF"
	),
	makeModule(
		"charms",
		"CHARMS",
		"Tier 1 West Loadout",
		"loadout",
		"base",
		v3(-78, 0, 36),
		v3(22, 12, 16),
		-90,
		"#22C55E"
	),
	makeModule(
		"afk_patrol",
		"AFK PATROL",
		"Tier 1 East Patrol",
		"combat",
		"base",
		v3(80, 0, -6),
		v3(24, 8, 26),
		90,
		"#FACC15"
	),
	makeModule(
		"shop",
		"SHOP",
		"Tier 1 SE Supply",
		"rewards",
		"base",
		v3(78, 0, 26),
		v3(22, 11, 16),
		90,
		"#EC4899"
	),
	makeModule(
		"battlepass",
		"BATTLEPASS",
		"Tier 1 SE Rewards",
		"rewards",
		"base",
		v3(64, 0, 58),
		v3(28, 14, 18),
		145,
		"#F59E0B"
	),
	makeModule(
		"clan_hall",
		"CLAN HALL",
		"Tier 1 SW Clan Zone",
		"social",
		"base",
		v3(-64, 0, 58),
		v3(30, 18, 22),
		-145,
		"#8B5CF6"
	),
}
LobbyLayoutConfig.MODULES = table.freeze(modulesList)

LobbyLayoutConfig.SKYBOX = table.freeze({
	mothership = table.freeze({
		pos = v3(0, 112, -182),
		wingspan = 260,
		pitchDeg = 12,
	}),
	sunsetSun = table.freeze({
		pos = v3(-195, 56, -305),
		radius = 27,
		colorHex = LobbyLayoutConfig.PALETTE.sky.sunsetSun,
	}),
	brightMoon = table.freeze({
		pos = v3(211, 190, -302),
		radius = 21,
		colorHex = LobbyLayoutConfig.PALETTE.sky.brightMoon,
	}),
	starCount = 5000,
	cloudMinY = -64,
	cloudMaxY = -40,
}) :: SkyboxSpec

LobbyLayoutConfig.BENCHMARK_STATIONS = table.freeze({
	table.freeze({
		id = "spawn_photo",
		title = "South Arrival Photo Deck",
		position = v3(0, 16, 88),
		lookTarget = v3(0, 24, -60),
		sweepDeg = 0,
	}),
	table.freeze({
		id = "hero",
		title = "Sky-Carrier Hero 3/4",
		position = v3(115, 58, 108),
		lookTarget = v3(0, 12, -20),
		sweepDeg = 18,
	}),
	table.freeze({
		id = "command_tablet",
		title = "Center Command Tablet Dais",
		position = v3(0, 12, 28),
		lookTarget = v3(0, 8, 4),
		sweepDeg = 15,
	}),
	table.freeze({
		id = "north_launch",
		title = "North Launch Apron & Breach",
		position = v3(0, 16, -22),
		lookTarget = v3(0, 14, -72),
		sweepDeg = 20,
	}),
	table.freeze({
		id = "nw_pier",
		title = "NW Sunset Leaderboards Pier",
		position = v3(-44, 14, -20),
		lookTarget = v3(-72, 6, -46),
		sweepDeg = 15,
	}),
	table.freeze({
		id = "west_loadout",
		title = "West Loadout Wing",
		position = v3(-44, 14, 12),
		lookTarget = v3(-79, 6, 12),
		sweepDeg = 20,
	}),
	table.freeze({
		id = "east_patrol",
		title = "East PvP & AFK Patrol Wing",
		position = v3(44, 14, -18),
		lookTarget = v3(78, 6, -24),
		sweepDeg = 20,
	}),
	table.freeze({
		id = "se_rewards",
		title = "SE Shop & Battlepass Terrace",
		position = v3(34, 14, 34),
		lookTarget = v3(68, 7, 46),
		sweepDeg = 15,
	}),
	table.freeze({
		id = "clan_hall",
		title = "SW Clan Hall Terrace",
		position = v3(-34, 14, 34),
		lookTarget = v3(-64, 8, 58),
		sweepDeg = 15,
	}),
}) :: { BenchmarkStationConfig }

local moduleById: { [string]: ModuleSpec } = {}
for _, mod in ipairs(LobbyLayoutConfig.MODULES) do
	moduleById[mod.id] = mod
end

function LobbyLayoutConfig.getModuleById(id: string): ModuleSpec?
	return moduleById[id]
end

function LobbyLayoutConfig.hexToRgb(hex: string): Rgb
	local cleaned = string.gsub(hex, "^#", "")
	local r = tonumber(string.sub(cleaned, 1, 2), 16) or 255
	local g = tonumber(string.sub(cleaned, 3, 4), 16) or 255
	local b = tonumber(string.sub(cleaned, 5, 6), 16) or 255
	return { r = r, g = g, b = b }
end

function LobbyLayoutConfig.distance2D(a: Vec3, b: Vec3): number
	local dx = a.x - b.x
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

function LobbyLayoutConfig.distance3D(a: Vec3, b: Vec3): number
	local dx = a.x - b.x
	local dy = a.y - b.y
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function obbAxes2D(rotDeg: number): (number, number, number, number)
	local rad = math.rad(rotDeg)
	local c = math.cos(rad)
	local s = math.sin(rad)
	-- Local +X axis = (c, -s), Local +Z axis = (s, c) matching Roblox CFrame.Angles(0, rad, 0)
	return c, -s, s, c
end

local function projectRadius2D(
	axisX: number,
	axisZ: number,
	uxX: number,
	uxZ: number,
	uzX: number,
	uzZ: number,
	halfW: number,
	halfD: number
): number
	return math.abs(axisX * uxX + axisZ * uxZ) * halfW + math.abs(axisX * uzX + axisZ * uzZ) * halfD
end

function LobbyLayoutConfig.modulesOverlap2D(a: ModuleSpec, b: ModuleSpec): boolean
	local auxX, auxZ, auzX, auzZ = obbAxes2D(a.rotDeg)
	local buxX, buxZ, buzX, buzZ = obbAxes2D(b.rotDeg)

	local ahw = a.size.x * 0.5
	local ahd = a.size.z * 0.5
	local bhw = b.size.x * 0.5
	local bhd = b.size.z * 0.5

	local dx = b.pos.x - a.pos.x
	local dz = b.pos.z - a.pos.z

	local axes = {
		{ auxX, auxZ },
		{ auzX, auzZ },
		{ buxX, buxZ },
		{ buzX, buzZ },
	}

	for _, axis in ipairs(axes) do
		local ax = axis[1]
		local az = axis[2]
		local centerDist = math.abs(dx * ax + dz * az)
		local rA = projectRadius2D(ax, az, auxX, auxZ, auzX, auzZ, ahw, ahd)
		local rB = projectRadius2D(ax, az, buxX, buxZ, buzX, buzZ, bhw, bhd)
		if centerDist >= (rA + rB - 1e-4) then
			return false
		end
	end

	return true
end

return table.freeze(LobbyLayoutConfig)
