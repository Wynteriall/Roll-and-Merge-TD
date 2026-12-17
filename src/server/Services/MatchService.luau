--!strict
-- Thin Blink / Heartbeat / ProfileService server adapter backed by MatchSession.
-- Started/stopped per player by SessionService when launching from or returning to the Sky-Carrier Lobby.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetServer = require("@game/ReplicatedStorage/Shared/Generated/Net/Server")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local MatchSession = require("@game/ReplicatedStorage/Shared/Modules/MatchSession")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")

local ProfileService = require("./ProfileService")

type MatchState = MatchTypes.MatchState
type Session = MatchSession.Session

local MAX_STEP_DT = 0.25

local MatchService = {}

local serviceTrove = Trove.new()
local sessions: { [Player]: Session } = {}
local started = false

local function flushOutput(
	player: Player,
	session: Session,
	output: MatchSession.DispatchOutput | MatchSession.StepOutput
): ()
	if output.rewardsToCredit ~= nil then
		ProfileService.creditMatchRewards(player, output.rewardsToCredit)
	end

	if #output.shots > 0 then
		local shotPayloads: { NetTypes.ShotSnapshot } =
			table.create(#output.shots) :: { NetTypes.ShotSnapshot }
		for i = 1, #output.shots do
			local shot = output.shots[i]
			shotPayloads[i] = {
				TileIndex = shot.tileIndex,
				EnemyId = shot.enemyId,
				DamageType = shot.damageType,
				Shape = shot.shape,
				IsSkill = shot.isSkill,
				IsCrit = shot.isCrit,
				Radius = shot.radius,
				GoldProc = math.max(0, math.floor(shot.goldProc)),
			}
		end
		NetServer.ShotBatch.Fire(player, { Shots = shotPayloads })
	end

	if output.snapshotDirty then
		NetServer.MatchSnapshot.Fire(player, MatchSession.getSnapshot(session))
	end
	if output.enemiesDirty then
		NetServer.EnemyFrame.Fire(player, MatchSession.getEnemyFrame(session))
	end
	if output.telemetryDirty then
		NetServer.TelemetrySnapshot.Fire(player, MatchSession.getTelemetrySnapshot(session))
	end
end

local function removeSession(player: Player): ()
	sessions[player] = nil
end

function MatchService.startMatchForPlayer(player: Player): ()
	local randomGen = Random.new()
	local profile = ProfileService.getProfile(player)
	local classId: MatchTypes.ClassId? = if profile ~= nil then profile.selectedClassId else nil
	local session = MatchSession.create({
		classId = classId,
		rng = function(): number
			return randomGen:NextNumber()
		end,
	})
	sessions[player] = session
	NetServer.MatchSnapshot.Fire(player, MatchSession.getSnapshot(session))
	NetServer.EnemyFrame.Fire(player, MatchSession.getEnemyFrame(session))
end

function MatchService.stopMatchForPlayer(player: Player): ()
	removeSession(player)
end

local function stepSession(player: Player, session: Session, dt: number): ()
	local output = MatchSession.step(session, dt)
	flushOutput(player, session, output)
end

local function dispatchForPlayer(player: Player, command: MatchSession.MatchCommand): ()
	local session = sessions[player]
	if session == nil then
		return
	end
	local output = MatchSession.dispatch(session, command)
	flushOutput(player, session, output)
end

local function onHeartbeat(rawDt: number): ()
	local dt = math.min(rawDt, MAX_STEP_DT)
	if dt <= 0 then
		return
	end

	for player, session in pairs(sessions) do
		stepSession(player, session, dt)
	end
end

function MatchService.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("MatchService")
end

function MatchService.Start(): ()
	if started then
		return
	end
	started = true

	serviceTrove:Connect(Players.PlayerRemoving, function(player: Player)
		removeSession(player)
	end)

	serviceTrove:Add(NetServer.RequestInitialSync.On(function(player: Player)
		local session = sessions[player]
		if session == nil then
			return
		end
		NetServer.MatchSnapshot.Fire(player, MatchSession.getSnapshot(session))
		NetServer.EnemyFrame.Fire(player, MatchSession.getEnemyFrame(session))
	end))

	serviceTrove:Add(NetServer.Summon.On(function(player: Player)
		dispatchForPlayer(player, { kind = "Summon" })
	end))

	serviceTrove:Add(
		NetServer.MoveOrSwapTile.On(function(player: Player, payload: NetTypes.MoveOrSwapPayload)
			dispatchForPlayer(player, {
				kind = "MoveOrSwapTile",
				fromTile = payload.FromTile,
				toTile = payload.ToTile,
			})
		end)
	)

	serviceTrove:Add(
		NetServer.MergeTile.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			dispatchForPlayer(player, {
				kind = "MergeTile",
				tileIndex = payload.TileIndex,
			})
		end)
	)

	serviceTrove:Add(
		NetServer.PeelRerollTile.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			dispatchForPlayer(player, {
				kind = "PeelRerollTile",
				tileIndex = payload.TileIndex,
			})
		end)
	)

	serviceTrove:Add(
		NetServer.SellTileUnit.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			dispatchForPlayer(player, {
				kind = "SellTileUnit",
				tileIndex = payload.TileIndex,
			})
		end)
	)

	serviceTrove:Add(
		NetServer.PurchaseUpgrade.On(
			function(player: Player, payload: NetTypes.PurchaseUpgradePayload)
				dispatchForPlayer(player, {
					kind = "PurchaseUpgrade",
					track = payload.Track,
				})
			end
		)
	)

	serviceTrove:Add(
		NetServer.SelectDraftPick.On(
			function(player: Player, payload: NetTypes.SelectDraftPickPayload)
				dispatchForPlayer(player, {
					kind = "SelectDraftPick",
					choiceIndex = payload.ChoiceIndex,
				})
			end
		)
	)

	serviceTrove:Add(NetServer.TriggerBounty.On(function(player: Player)
		dispatchForPlayer(player, { kind = "TriggerBounty" })
	end))

	serviceTrove:Add(
		NetServer.MoveAvatar.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			dispatchForPlayer(player, {
				kind = "MoveAvatar",
				tileIndex = payload.TileIndex,
			})
		end)
	)

	serviceTrove:Add(NetServer.CastAvatarSkill.On(function(player: Player)
		dispatchForPlayer(player, { kind = "CastAvatarSkill" })
	end))

	serviceTrove:Add(NetServer.RestartMatch.On(function(player: Player)
		local profile = ProfileService.getProfile(player)
		local classId: MatchTypes.ClassId? = if profile ~= nil then profile.selectedClassId else nil
		dispatchForPlayer(player, {
			kind = "RestartMatch",
			classId = classId,
		})
	end))

	serviceTrove:Add(
		NetServer.SetTelemetrySubscription.On(
			function(player: Player, payload: NetTypes.TelemetrySubscriptionPayload)
				dispatchForPlayer(player, {
					kind = "SetTelemetrySubscription",
					enabled = payload.Subscribed,
					window = payload.Window,
					scope = payload.Scope,
				})
			end
		)
	)

	serviceTrove:Connect(
		RunService.Heartbeat,
		PerfMonitor.wrapDt("MatchService.Heartbeat", onHeartbeat)
	)
end

function MatchService.getSessionState(player: Player): MatchState?
	local session = sessions[player]
	return if session ~= nil then MatchSession.getState(session) else nil
end

function MatchService.getSessionSummary(player: Player): MatchSession.SessionQuery?
	local session = sessions[player]
	if session == nil then
		return nil
	end
	return MatchSession.query(session)
end

function MatchService.stepForTest(player: Player, dt: number): boolean
	local session = sessions[player]
	if session == nil then
		return false
	end
	stepSession(player, session, dt)
	return true
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("MatchService", MatchService)
end

return MatchService
