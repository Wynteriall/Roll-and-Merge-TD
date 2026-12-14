--!strict
-- Server-authoritative Lobby <-> Match session coordinator and arena slot manager.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetServer = require("@game/ReplicatedStorage/Shared/Generated/Net/Server")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local SessionLogic = require("@game/ReplicatedStorage/Shared/Modules/SessionLogic")

type SessionMode = MatchTypes.SessionMode

local SessionService = {}

local serviceTrove = Trove.new()
local initialized = false
local started = false

local lobbyService: any = nil
local matchService: any = nil
local playerModes: { [Player]: SessionMode } = {}
local slotAllocator = SessionLogic.createSlotAllocator()

local function getPlayerSlotKey(player: Player): string
	return string.format("%s:%d", player.Name, player.UserId)
end

local function fireSessionChanged(
	player: Player,
	mode: SessionMode,
	padId: string,
	originX: number,
	originY: number,
	originZ: number,
	message: string
): ()
	NetServer.SessionChanged.Fire(player, {
		Mode = mode,
		PadId = padId,
		OriginX = originX,
		OriginY = originY,
		OriginZ = originZ,
		Message = message,
	})
end

function SessionService.getPlayerMode(player: Player): SessionMode
	return playerModes[player] or "Lobby"
end

function SessionService.isPlayerInLobby(player: Player): boolean
	return SessionService.getPlayerMode(player) == "Lobby"
end

local function handleLaunchRequest(player: Player, padId: string): boolean
	if not SessionService.isPlayerInLobby(player) then
		return false
	end
	local res = SessionLogic.resolveLaunchPad(padId)
	if res.allowed then
		local slotIndex = SessionLogic.allocateSlot(slotAllocator, getPlayerSlotKey(player))
		local origin = SessionLogic.getOriginForSlot(slotIndex)
		playerModes[player] = "Match"

		if matchService ~= nil and type(matchService.startMatchForPlayer) == "function" then
			matchService.startMatchForPlayer(player)
		end

		fireSessionChanged(player, "Match", padId, origin.x, origin.y, origin.z, res.message)
		return true
	end

	fireSessionChanged(player, "Lobby", padId, 0, 0, 0, res.message)
	return false
end

function SessionService.launchSoloForPlayer(player: Player): boolean
	return handleLaunchRequest(player, SessionLogic.SOLO_LAUNCH_PAD_ID)
end

function SessionService.returnPlayerToLobby(player: Player): boolean
	if SessionService.getPlayerMode(player) ~= "Match" then
		return false
	end

	if matchService ~= nil and type(matchService.stopMatchForPlayer) == "function" then
		matchService.stopMatchForPlayer(player)
	end

	SessionLogic.releaseSlot(slotAllocator, getPlayerSlotKey(player))
	playerModes[player] = "Lobby"

	if lobbyService ~= nil and type(lobbyService.spawnPlayerAtHQ) == "function" then
		lobbyService.spawnPlayerAtHQ(player)
	end

	fireSessionChanged(player, "Lobby", "", 0, 0, 0, "Returned to Sky-Carrier HQ.")
	return true
end

local function onPlayerAdded(player: Player): ()
	playerModes[player] = "Lobby"
	fireSessionChanged(player, "Lobby", "", 0, 0, 0, "")
end

local function onPlayerRemoving(player: Player): ()
	if playerModes[player] == "Match" then
		if matchService ~= nil and type(matchService.stopMatchForPlayer) == "function" then
			matchService.stopMatchForPlayer(player)
		end
	end
	SessionLogic.releaseSlot(slotAllocator, getPlayerSlotKey(player))
	playerModes[player] = nil
end

function SessionService.Init(registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("SessionService")

	lobbyService = registry.LobbyService
	matchService = registry.MatchService

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("SessionService", {
			getSummary = function()
				local lobbyCount = 0
				local matchCount = 0
				for _, mode in pairs(playerModes) do
					if mode == "Match" then
						matchCount += 1
					else
						lobbyCount += 1
					end
				end
				return {
					started = started,
					lobbyCount = lobbyCount,
					matchCount = matchCount,
				}
			end,
			launchSoloForPlayer = SessionService.launchSoloForPlayer,
			returnPlayerToLobby = SessionService.returnPlayerToLobby,
			getPlayerMode = SessionService.getPlayerMode,
		})
	end
end

function SessionService.Start(): ()
	if started then
		return
	end
	started = true

	serviceTrove:Connect(Players.PlayerAdded, onPlayerAdded)
	serviceTrove:Connect(Players.PlayerRemoving, onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	serviceTrove:Add(
		NetServer.LaunchFromPad.On(function(player: Player, payload: NetTypes.LaunchPadPayload)
			if
				SessionService.isPlayerInLobby(player)
				and payload.PadId == SessionLogic.SOLO_LAUNCH_PAD_ID
				and not lobbyService.isPlayerOnPad(player, payload.PadId)
			then
				fireSessionChanged(
					player,
					"Lobby",
					payload.PadId,
					0,
					0,
					0,
					"Step onto the launch pad."
				)
				return
			end
			handleLaunchRequest(player, payload.PadId)
		end)
	)

	serviceTrove:Add(NetServer.ReturnToLobby.On(function(player: Player)
		SessionService.returnPlayerToLobby(player)
	end))
end

function SessionService.Destroy(): ()
	serviceTrove:Clean()
	table.clear(playerModes)
	slotAllocator = SessionLogic.createSlotAllocator()
	started = false
end

return SessionService
