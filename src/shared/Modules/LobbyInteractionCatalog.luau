--!strict
-- Pure-Luau Ticket 09 interaction catalog & deterministic state reducer for Sky-Carrier Lobby.
-- Zero Roblox runtime dependencies so offline Lune unit tests validate every contract directly.

export type LaunchPadSpec = {
	padId: string,
	moduleId: string,
	label: string,
	capacity: number,
	accentHex: string,
	modeHint: string,
}

export type StationPromptSpec = {
	stationId: string,
	actionText: string,
	objectText: string,
	panelTitle: string,
	panelSubtitle: string,
	stubActions: { string },
	accentHex: string,
	maxActivationDistance: number,
}

export type HudShortcutSpec = {
	id: string,
	stationId: string,
	label: string,
	fullLabel: string,
	accentHex: string,
}

export type PadReadyStatus = "Idle" | "Ready" | "Queued"

export type LobbyInteractionView = {
	activeStationId: string?,
	activePadId: string?,
	padStatus: PadReadyStatus,
	lastStubMessage: string?,
}

local function makeLaunchPad(
	padId: string,
	moduleId: string,
	label: string,
	capacity: number,
	accentHex: string,
	modeHint: string
): LaunchPadSpec
	return table.freeze({
		padId = padId,
		moduleId = moduleId,
		label = label,
		capacity = capacity,
		accentHex = accentHex,
		modeHint = modeHint,
	})
end

local function makeStationPrompt(
	stationId: string,
	actionText: string,
	objectText: string,
	panelTitle: string,
	panelSubtitle: string,
	stubActions: { string },
	accentHex: string,
	maxActivationDistance: number
): StationPromptSpec
	return table.freeze({
		stationId = stationId,
		actionText = actionText,
		objectText = objectText,
		panelTitle = panelTitle,
		panelSubtitle = panelSubtitle,
		stubActions = table.freeze(stubActions),
		accentHex = accentHex,
		maxActivationDistance = maxActivationDistance,
	})
end

local function makeShortcut(
	id: string,
	stationId: string,
	label: string,
	fullLabel: string,
	accentHex: string
): HudShortcutSpec
	return table.freeze({
		id = id,
		stationId = stationId,
		label = label,
		fullLabel = fullLabel,
		accentHex = accentHex,
	})
end

local LobbyInteractionCatalog = {}

LobbyInteractionCatalog.TAG_LAUNCH_PAD = "LobbyLaunchPad"
LobbyInteractionCatalog.TAG_LAUNCH_PAD_VISUAL = "LobbyLaunchPadVisual"
LobbyInteractionCatalog.TAG_STATION_PROMPT = "LobbyStationPrompt"
LobbyInteractionCatalog.TAG_BINDING = "LobbyInteractionBinding"
LobbyInteractionCatalog.BINDINGS_FOLDER_NAME = "LobbyBindings"
LobbyInteractionCatalog.READY_HIGHLIGHT_HEX = "#F0FDFA"

local launchPadsList: { LaunchPadSpec } = {
	makeLaunchPad(
		"mothership_breach_main",
		"mothership_breach",
		"MOTHERSHIP BREACH",
		1,
		"#FF453A",
		"Solo Raid Launch"
	),
	makeLaunchPad(
		"coop_2p_pod_1",
		"coop_2p",
		"2P CO-OP · POD 1",
		2,
		"#38BDF8",
		"2-Player Drop Pod"
	),
	makeLaunchPad(
		"coop_2p_pod_2",
		"coop_2p",
		"2P CO-OP · POD 2",
		2,
		"#38BDF8",
		"2-Player Drop Pod"
	),
	makeLaunchPad(
		"coop_4p_squad_a",
		"coop_4p",
		"4P CO-OP · SQUAD A",
		4,
		"#FB923C",
		"4-Player Squad Pod"
	),
	makeLaunchPad(
		"coop_4p_squad_b",
		"coop_4p",
		"4P CO-OP · SQUAD B",
		4,
		"#FB923C",
		"4-Player Squad Pod"
	),
	makeLaunchPad(
		"pvp_duel_1",
		"pvp_arena",
		"PVP ARENA · DUEL PAD 1",
		1,
		"#38BDF8",
		"1v1 Holo Duel Challenger"
	),
	makeLaunchPad(
		"pvp_duel_2",
		"pvp_arena",
		"PVP ARENA · DUEL PAD 2",
		1,
		"#F43F5E",
		"1v1 Holo Duel Opponent"
	),
}
LobbyInteractionCatalog.LAUNCH_PADS = table.freeze(launchPadsList)

local launchPadById: { [string]: LaunchPadSpec } = {}
for _, pad in ipairs(launchPadsList) do
	launchPadById[pad.padId] = pad
end

local stationPromptsMap: { [string]: StationPromptSpec } = {
	command_tablet = makeStationPrompt(
		"command_tablet",
		"Open Tablet",
		"Command Tablet",
		"COMMAND TABLET",
		"Spectate live matches or create and join custom lobbies.",
		{ "Browse Live Matches", "Create Custom Lobby", "Join by Code" },
		"#00E5FF",
		14
	),
	units = makeStationPrompt(
		"units",
		"Manage Units",
		"Units Bay",
		"UNITS",
		"Upgrade Defenders and Champions with Lobby Gold and Scrolls.",
		{ "Defenders Roster", "Champions Recipes", "Auto-Upgrade" },
		"#3B82F6",
		14
	),
	classes = makeStationPrompt(
		"classes",
		"Select Class",
		"Avatar Classes",
		"CLASSES",
		"Equip Tactician, Breaker, or Broker avatar loadout.",
		{ "Tactician", "Breaker", "Broker" },
		"#2DD4BF",
		14
	),
	charms = makeStationPrompt(
		"charms",
		"Open Charms",
		"Charm Vault",
		"CHARMS",
		"Roll Utility, Core, and Champion Charm sheets.",
		{ "Utility Charms", "Core Charms", "Champion Charms" },
		"#22C55E",
		14
	),
	afk_patrol = makeStationPrompt(
		"afk_patrol",
		"Claim Vault",
		"AFK Patrol",
		"AFK PATROL",
		"Collect passive Lobby Gold from cloud-edge patrol Units.",
		{ "Claim Gold Vault", "Assign Patrol Units" },
		"#FACC15",
		14
	),
	shop = makeStationPrompt(
		"shop",
		"Open Shop",
		"Syndicate Shop",
		"SHOP",
		"Daily supply crates, bundles, and featured offers.",
		{ "Daily Crates", "Featured Bundles" },
		"#EC4899",
		14
	),
	battlepass = makeStationPrompt(
		"battlepass",
		"View Pass",
		"Battlepass",
		"BATTLEPASS",
		"Track season milestones up to the Tier 50 Champion reward.",
		{ "Claim Milestones", "Season Quests" },
		"#F59E0B",
		14
	),
	clan_hall = makeStationPrompt(
		"clan_hall",
		"Open Clan",
		"Clan Hall",
		"CLAN HALL",
		"Coordinate guild expeditions and browse the Clan Shop.",
		{ "Guild Expeditions", "Clan Shop", "Roster" },
		"#8B5CF6",
		14
	),
	leaderboards = makeStationPrompt(
		"leaderboards",
		"View Ranks",
		"Leaderboards",
		"LEADERBOARDS",
		"Top commanders across Mothership Breach, PvP Arena, and Clans.",
		{ "Mothership Breach", "PvP Arena", "Clans" },
		"#FDE047",
		14
	),
	server_buffs = makeStationPrompt(
		"server_buffs",
		"Inspect Buffs",
		"Server Buffs",
		"SERVER BUFFS",
		"Community Mothership Breach milestones active for this server.",
		{ "+10% Gold Active", "+15% XP (82%)", "+5% Boss DMG" },
		"#34D399",
		14
	),
}
LobbyInteractionCatalog.STATION_PROMPTS = table.freeze(stationPromptsMap)

local shortcutsList: { HudShortcutSpec } = {
	makeShortcut("units", "units", "Units", "Units", "#3B82F6"),
	makeShortcut("classes", "classes", "Classes", "Classes", "#2DD4BF"),
	makeShortcut("charms", "charms", "Charms", "Charms", "#22C55E"),
	makeShortcut("shop", "shop", "Shop", "Shop", "#EC4899"),
	makeShortcut("battlepass", "battlepass", "Pass", "Battlepass", "#F59E0B"),
	makeShortcut("clan_hall", "clan_hall", "Clans", "Clan Hall", "#8B5CF6"),
	makeShortcut("command_tablet", "command_tablet", "Tablet", "Command Tablet", "#00E5FF"),
}
LobbyInteractionCatalog.HUD_SHORTCUTS = table.freeze(shortcutsList)

local shortcutByStationId: { [string]: HudShortcutSpec } = {}
for _, shortcut in ipairs(shortcutsList) do
	shortcutByStationId[shortcut.stationId] = shortcut
end

function LobbyInteractionCatalog.containsPoint(
	frame: CFrame,
	size: Vector3,
	position: Vector3
): boolean
	local rel = frame:PointToObjectSpace(position)
	local half = size * 0.5
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

function LobbyInteractionCatalog.getLaunchPad(padId: string): LaunchPadSpec?
	return launchPadById[padId]
end

function LobbyInteractionCatalog.getStationPrompt(stationId: string): StationPromptSpec?
	return stationPromptsMap[stationId]
end

function LobbyInteractionCatalog.getShortcutByStationId(stationId: string): HudShortcutSpec?
	return shortcutByStationId[stationId]
end

function LobbyInteractionCatalog.createInitialView(): LobbyInteractionView
	return table.freeze({
		activeStationId = nil,
		activePadId = nil,
		padStatus = "Idle" :: PadReadyStatus,
		lastStubMessage = nil,
	})
end

function LobbyInteractionCatalog.openStation(
	view: LobbyInteractionView,
	stationId: string
): LobbyInteractionView
	if stationPromptsMap[stationId] == nil then
		return view
	end
	if view.activeStationId == stationId then
		return view
	end
	return table.freeze({
		activeStationId = stationId,
		activePadId = view.activePadId,
		padStatus = view.padStatus,
		lastStubMessage = nil,
	})
end

function LobbyInteractionCatalog.toggleStation(
	view: LobbyInteractionView,
	stationId: string
): LobbyInteractionView
	if view.activeStationId == stationId then
		return LobbyInteractionCatalog.closeStation(view)
	end
	return LobbyInteractionCatalog.openStation(view, stationId)
end

function LobbyInteractionCatalog.closeStation(view: LobbyInteractionView): LobbyInteractionView
	if view.activeStationId == nil then
		return view
	end
	return table.freeze({
		activeStationId = nil,
		activePadId = view.activePadId,
		padStatus = view.padStatus,
		lastStubMessage = nil,
	})
end

function LobbyInteractionCatalog.enterLaunchPad(
	view: LobbyInteractionView,
	padId: string
): LobbyInteractionView
	local pad = launchPadById[padId]
	if pad == nil then
		return view
	end
	return table.freeze({
		activeStationId = view.activeStationId,
		activePadId = pad.padId,
		padStatus = "Ready" :: PadReadyStatus,
		lastStubMessage = string.format("%s READY (1/%d)", pad.label, pad.capacity),
	})
end

function LobbyInteractionCatalog.leaveLaunchPad(
	view: LobbyInteractionView,
	padId: string
): LobbyInteractionView
	if view.activePadId ~= padId then
		return view
	end
	return table.freeze({
		activeStationId = view.activeStationId,
		activePadId = nil,
		padStatus = "Idle" :: PadReadyStatus,
		lastStubMessage = if view.activeStationId == nil then nil else view.lastStubMessage,
	})
end

function LobbyInteractionCatalog.triggerLaunchStub(view: LobbyInteractionView): LobbyInteractionView
	if view.activePadId == nil then
		return view
	end
	local pad = launchPadById[view.activePadId]
	if pad == nil then
		return view
	end
	return table.freeze({
		activeStationId = view.activeStationId,
		activePadId = view.activePadId,
		padStatus = "Queued" :: PadReadyStatus,
		lastStubMessage = string.format("Matchmaking stub queued: %s", pad.label),
	})
end

function LobbyInteractionCatalog.triggerStationAction(
	view: LobbyInteractionView,
	stationId: string,
	actionLabel: string
): LobbyInteractionView
	local prompt = stationPromptsMap[stationId]
	if prompt == nil then
		return view
	end
	return table.freeze({
		activeStationId = view.activeStationId,
		activePadId = view.activePadId,
		padStatus = view.padStatus,
		lastStubMessage = string.format("%s · %s (stub)", prompt.panelTitle, actionLabel),
	})
end

return table.freeze(LobbyInteractionCatalog)
