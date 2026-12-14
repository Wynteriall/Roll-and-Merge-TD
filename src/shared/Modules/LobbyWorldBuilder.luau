--!strict
-- Stage 2 Production Sky-Carrier Lobby orchestrator facade (Tickets 03-08).
-- Dispatches all 15 locked LobbyLayoutConfig modules into SkyCarrierLobby/Modules/<id>,
-- builds the polished Sky-Carrier shell, and spawns client-local Mothership/Celestials/Cloud Sea.

local LobbyLayoutConfig = require("./LobbyLayoutConfig")
local LobbyCarrierShell = require("./Lobby/LobbyCarrierShell")
local LobbyCommandTablet = require("./Lobby/LobbyCommandTablet")
local LobbyEastCombat = require("./Lobby/LobbyEastCombat")
local LobbyNorthLaunch = require("./Lobby/LobbyNorthLaunch")
local LobbySkyboxBuilder = require("./Lobby/LobbySkyboxBuilder")
local LobbyTerracesAndPier = require("./Lobby/LobbyTerracesAndPier")
local LobbyWestLoadout = require("./Lobby/LobbyWestLoadout")

export type CloudDrifter = LobbySkyboxBuilder.CloudDrifter
export type ClientVisualsResult = LobbySkyboxBuilder.ClientVisualsResult
type ModuleSpec = LobbyLayoutConfig.ModuleSpec
type ModuleBuilderFn = (mod: ModuleSpec, parent: Folder) -> ()

local SERVER_FOLDER_NAME = "SkyCarrierLobby"
local CLIENT_FOLDER_NAME = "SkyCarrierClientVisuals"
local MODULES_FOLDER_NAME = "Modules"

local MODULE_BUILDERS: { [string]: ModuleBuilderFn } = {
	hq_spawn = LobbyCommandTablet.buildHqSpawn,
	command_tablet = LobbyCommandTablet.buildCommandTablet,
	mothership_breach = LobbyNorthLaunch.buildMothershipBreach,
	coop_2p = LobbyNorthLaunch.buildCoop2P,
	coop_4p = LobbyNorthLaunch.buildCoop4P,
	server_buffs = LobbyNorthLaunch.buildServerBuffs,
	units = LobbyWestLoadout.buildUnits,
	classes = LobbyWestLoadout.buildClasses,
	charms = LobbyWestLoadout.buildCharms,
	pvp_arena = LobbyEastCombat.buildPvpArena,
	afk_patrol = LobbyEastCombat.buildAfkPatrol,
	shop = LobbyTerracesAndPier.buildShop,
	battlepass = LobbyTerracesAndPier.buildBattlepass,
	clan_hall = LobbyTerracesAndPier.buildClanHall,
	leaderboards = LobbyTerracesAndPier.buildLeaderboards,
}

local LobbyWorldBuilder = {}

LobbyWorldBuilder.SERVER_FOLDER_NAME = SERVER_FOLDER_NAME
LobbyWorldBuilder.CLIENT_FOLDER_NAME = CLIENT_FOLDER_NAME
LobbyWorldBuilder.MODULES_FOLDER_NAME = MODULES_FOLDER_NAME

function LobbyWorldBuilder.applyTwilightLighting(lighting: Lighting, lobby: boolean?): ()
	LobbyCarrierShell.applyTwilightLighting(lighting, lobby)
end

function LobbyWorldBuilder.buildModuleById(mod: ModuleSpec, parent: Folder): Folder
	local modFolder = Instance.new("Folder")
	modFolder.Name = mod.id
	modFolder.Parent = parent

	local builder = MODULE_BUILDERS[mod.id]
	assert(builder ~= nil, "Missing Stage 2 module builder for id: " .. mod.id)
	builder(mod, modFolder)

	return modFolder
end

function LobbyWorldBuilder.buildServerWorld(
	workspaceRef: Workspace,
	lighting: Lighting,
	trove: any?
): Folder
	local existing = workspaceRef:FindFirstChild(SERVER_FOLDER_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	-- Remove default Studio Baseplate & legacy root SpawnLocation so the Sky-Carrier floats cleanly
	local baseplate = workspaceRef:FindFirstChild("Baseplate")
	if baseplate ~= nil and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end
	local legacySpawn = workspaceRef:FindFirstChild("SpawnLocation")
	if legacySpawn ~= nil and legacySpawn:IsA("SpawnLocation") then
		legacySpawn:Destroy()
	end

	LobbyCarrierShell.applyTwilightLighting(lighting)

	local root = Instance.new("Folder")
	root.Name = SERVER_FOLDER_NAME
	root.Parent = workspaceRef
	if trove ~= nil then
		trove:Add(root)
	end

	LobbyCarrierShell.buildCarrierShell(root)

	local modulesFolder = Instance.new("Folder")
	modulesFolder.Name = MODULES_FOLDER_NAME
	modulesFolder.Parent = root

	for _, mod in ipairs(LobbyLayoutConfig.MODULES) do
		LobbyWorldBuilder.buildModuleById(mod, modulesFolder)
	end

	return root
end

function LobbyWorldBuilder.buildClientVisuals(
	workspaceRef: Workspace,
	trove: any?
): ClientVisualsResult
	return LobbySkyboxBuilder.buildClientVisuals(workspaceRef, CLIENT_FOLDER_NAME, trove)
end

return table.freeze(LobbyWorldBuilder)
