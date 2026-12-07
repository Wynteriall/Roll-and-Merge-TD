--!strict
-- Pure-Luau Stage 2 station metadata, signage bounds, and skybox/cloud tuning constants.
-- Zero Roblox runtime dependencies so offline Lune unit tests can validate every invariant.

export type StationMetadata = {
	id: string,
	subtitle: string,
	hasOverheadSign: boolean,
	signYOffset: number,
	signWidth: number,
}

export type CharmCoreSpec = {
	name: string,
	hex: string,
}

local function makeStation(
	id: string,
	subtitle: string,
	hasOverheadSign: boolean,
	signYOffset: number,
	signWidth: number
): StationMetadata
	return table.freeze({
		id = id,
		subtitle = subtitle,
		hasOverheadSign = hasOverheadSign,
		signYOffset = signYOffset,
		signWidth = signWidth,
	})
end

local LobbyStationCatalog = {}

LobbyStationCatalog.SIGNAGE_LIMITS = table.freeze({
	maxDistance = 60,
	pixelsPerStud = 24,
})

LobbyStationCatalog.MOTHERSHIP_PART_BUDGET = table.freeze({
	min = 30,
	max = 45,
})

LobbyStationCatalog.CLOUD_DRIFT = table.freeze({
	speedX = 1.6,
	bobAmplitude = 0.65,
	bobSpeed = 0.35,
	wrapHalfSpan = 340,
})

LobbyStationCatalog.COOP_2P_PODS = table.freeze({
	"POD 1",
	"POD 2",
})

LobbyStationCatalog.COOP_4P_SQUADS = table.freeze({
	"SQUAD A",
	"SQUAD B",
})

LobbyStationCatalog.CLASS_PODS = table.freeze({
	"TACTICIAN",
	"BREAKER",
	"BROKER",
})

LobbyStationCatalog.CHARM_CORES = table.freeze({
	table.freeze({ name = "UTILITY", hex = "#06B6D4" }),
	table.freeze({ name = "CORE", hex = "#22C55E" }),
	table.freeze({ name = "CHAMPION", hex = "#FACC15" }),
}) :: { CharmCoreSpec }

LobbyStationCatalog.LEADERBOARD_BOARDS = table.freeze({
	"MOTHERSHIP BREACH",
	"PVP ARENA",
	"CLANS",
})

LobbyStationCatalog.SERVER_BUFF_LINES = table.freeze({
	"+10% GOLD · ACTIVE",
	"+15% XP · 82%",
	"+5% BOSS DMG · LOCKED",
})

LobbyStationCatalog.STATIONS = table.freeze({
	hq_spawn = makeStation("hq_spawn", "ARRIVAL PHOTO DECK", false, 0, 0),
	command_tablet = makeStation("command_tablet", "SPECTATE & CUSTOM LOBBIES", true, 12.2, 16),
	mothership_breach = makeStation("mothership_breach", "CO-OP RAID LAUNCH", true, 21.5, 18),
	coop_2p = makeStation("coop_2p", "2-PLAYER DROP PODS", true, 10.5, 16),
	coop_4p = makeStation("coop_4p", "4-PLAYER SQUAD PODS", true, 10.5, 16),
	server_buffs = makeStation("server_buffs", "BREACH MILESTONES", true, 16.0, 9.5),
	leaderboards = makeStation("leaderboards", "TOP COMMANDERS", true, 14.5, 16),
	pvp_arena = makeStation("pvp_arena", "1V1 HOLO DUELS", true, 12.5, 15),
	units = makeStation("units", "DEFENDERS & CHAMPIONS", true, 12.5, 14),
	classes = makeStation("classes", "AVATAR LOADOUT PODS", true, 13.5, 14),
	charms = makeStation("charms", "CONTAINMENT CORES", true, 12.5, 14),
	afk_patrol = makeStation("afk_patrol", "CLOUD PATROL & VAULT", true, 11.5, 15),
	shop = makeStation("shop", "SYNDICATE SUPPLY DROP", true, 12.0, 14),
	battlepass = makeStation("battlepass", "SEASON MILESTONES", true, 14.5, 16),
	clan_hall = makeStation("clan_hall", "EXPEDITIONS & CLAN SHOP", true, 17.5, 17),
}) :: { [string]: StationMetadata }

function LobbyStationCatalog.getStation(id: string): StationMetadata?
	return LobbyStationCatalog.STATIONS[id]
end

return table.freeze(LobbyStationCatalog)
