--!strict
-- Client-side match state store (Charm atoms) + Blink match network bridge & action senders.
-- Session-aware: only decodes match snapshots, enemy frames, and shot batches in "Match" mode.

local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local LemonSignal = require("@game/ReplicatedStorage/Packages/LemonSignal")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetClient = require("@game/ReplicatedStorage/Shared/Generated/Net/Client")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")

local SessionController = require("./SessionController")

type UpgradeTrack = MatchTypes.UpgradeTrack
type DamageType = MatchTypes.DamageType
type AttackShape = MatchTypes.AttackShape
type CoreEnemyId = MatchTypes.CoreEnemyId
type TelemetryBoardScope = MatchTypes.TelemetryBoardScope
type TelemetrySnapshotView = MatchTypes.TelemetrySnapshotView
type TelemetryWindowId = MatchTypes.TelemetryWindowId
type MatchView = MatchViewCodec.MatchView

export type ClientEnemyView = {
	id: number,
	archetype: CoreEnemyId,
	distance: number,
	speed: number,
	hp: number,
	maxHp: number,
	shield: number,
	maxShield: number,
	isBoss: boolean,
	isElite: boolean,
	telegraphProgress: number,
	debuffMask: number,
	receivedAt: number,
}

export type ClientShotEvent = {
	tileIndex: number,
	enemyId: number,
	damageType: DamageType,
	shape: AttackShape,
	isSkill: boolean,
	isCrit: boolean,
	radius: number,
	goldProc: number,
}

local MatchStateController = {}

local controllerTrove = Trove.new()
local started = false

local defaultMatchView: MatchView = MatchViewCodec.createDefaultView()
MatchStateController.matchStateAtom = Charm.atom(defaultMatchView)
MatchStateController.telemetryAtom =
	Charm.atom(CombatTelemetry.createEmptySnapshot("FullMatch", "Mine"))
MatchStateController.selectedTileAtom = Charm.atom(nil :: number?)
MatchStateController.avatarMoveModeAtom = Charm.atom(false)
MatchStateController.draggingFromTileAtom = Charm.atom(nil :: number?)
MatchStateController.hoveredDragTargetAtom = Charm.atom(nil :: number?)

MatchStateController.onShotBatch = LemonSignal.new()

local latestEnemies: { ClientEnemyView } = {}
local latestEnemiesById: { [number]: ClientEnemyView } = {}

local function resetLocalMatchState(): ()
	latestEnemies = {}
	latestEnemiesById = {}
	MatchStateController.selectedTileAtom(nil)
	MatchStateController.avatarMoveModeAtom(false)
	MatchStateController.draggingFromTileAtom(nil)
	MatchStateController.hoveredDragTargetAtom(nil)
	MatchStateController.matchStateAtom(MatchViewCodec.createDefaultView())
	MatchStateController.telemetryAtom(CombatTelemetry.createEmptySnapshot("FullMatch", "Mine"))
end

local function applySnapshot(payload: NetTypes.MatchSnapshotPayload): ()
	if not SessionController.isMatchMode() then
		return
	end

	local nextView = MatchViewCodec.decodeSnapshot(payload)
	MatchStateController.matchStateAtom(nextView)

	local selected = MatchStateController.selectedTileAtom()
	if selected ~= nil then
		if nextView.status ~= "Active" or nextView.tiles[selected] == nil then
			MatchStateController.selectedTileAtom(nil)
		end
	end
end

local function applyTelemetrySnapshot(payload: NetTypes.TelemetrySnapshotPayload): ()
	if not SessionController.isMatchMode() then
		return
	end
	MatchStateController.telemetryAtom(CombatTelemetry.decodeSnapshot(payload))
end

local function applyEnemyFrame(payload: NetTypes.EnemyFramePayload): ()
	if not SessionController.isMatchMode() then
		return
	end
	local now = os.clock()
	local count = #payload.Enemies
	local nextList: { ClientEnemyView } = table.create(count) :: { ClientEnemyView }
	local nextMap: { [number]: ClientEnemyView } = {}
	for i = 1, count do
		local e = payload.Enemies[i]
		local view: ClientEnemyView = {
			id = e.Id,
			archetype = e.Archetype,
			distance = e.Distance,
			speed = e.Speed,
			hp = e.Hp,
			maxHp = e.MaxHp,
			shield = e.Shield,
			maxShield = e.MaxShield,
			isBoss = e.IsBoss,
			isElite = e.IsElite,
			telegraphProgress = e.TelegraphProgress,
			debuffMask = e.DebuffMask,
			receivedAt = now,
		}
		nextList[i] = view
		nextMap[e.Id] = view
	end
	latestEnemies = nextList
	latestEnemiesById = nextMap
end

function MatchStateController.getEnemies(): { ClientEnemyView }
	return latestEnemies
end

function MatchStateController.getEnemyById(enemyId: number): ClientEnemyView?
	return latestEnemiesById[enemyId]
end

function MatchStateController.setSelectedTile(tileIdx: number?): ()
	MatchStateController.selectedTileAtom(tileIdx)
end

function MatchStateController.setDragState(fromTile: number?, hoveredTarget: number?): ()
	MatchStateController.draggingFromTileAtom(fromTile)
	MatchStateController.hoveredDragTargetAtom(hoveredTarget)
end

function MatchStateController.summon(): ()
	NetClient.Summon.Fire()
end

function MatchStateController.moveOrSwapTile(fromTile: number, toTile: number): ()
	NetClient.MoveOrSwapTile.Fire({
		FromTile = fromTile,
		ToTile = toTile,
	})
end

function MatchStateController.mergeTile(tileIndex: number): ()
	NetClient.MergeTile.Fire({
		TileIndex = tileIndex,
	})
end

function MatchStateController.peelRerollTile(tileIndex: number): ()
	NetClient.PeelRerollTile.Fire({
		TileIndex = tileIndex,
	})
end

function MatchStateController.sellTileUnit(tileIndex: number): ()
	NetClient.SellTileUnit.Fire({
		TileIndex = tileIndex,
	})
end

function MatchStateController.purchaseUpgrade(track: UpgradeTrack): ()
	NetClient.PurchaseUpgrade.Fire({
		Track = track,
	})
end

function MatchStateController.selectDraftPick(choiceIndex: number): ()
	NetClient.SelectDraftPick.Fire({
		ChoiceIndex = choiceIndex,
	})
end

function MatchStateController.triggerBounty(): ()
	NetClient.TriggerBounty.Fire()
end

function MatchStateController.moveAvatar(tileIndex: number): ()
	MatchStateController.avatarMoveModeAtom(false)
	NetClient.MoveAvatar.Fire({
		TileIndex = tileIndex,
	})
end

function MatchStateController.castAvatarSkill(): ()
	NetClient.CastAvatarSkill.Fire()
end

function MatchStateController.setAvatarMoveMode(enabled: boolean): ()
	MatchStateController.avatarMoveModeAtom(enabled)
end

function MatchStateController.toggleAvatarMoveMode(): ()
	MatchStateController.avatarMoveModeAtom(not MatchStateController.avatarMoveModeAtom())
end

function MatchStateController.restartMatch(): ()
	MatchStateController.selectedTileAtom(nil)
	MatchStateController.setDragState(nil, nil)
	MatchStateController.telemetryAtom(CombatTelemetry.createEmptySnapshot("FullMatch", "Mine"))
	NetClient.RestartMatch.Fire()
end

function MatchStateController.setTelemetrySubscription(
	subscribed: boolean,
	window: TelemetryWindowId?,
	scope: TelemetryBoardScope?
): ()
	local resolvedWindow: TelemetryWindowId = window or "FullMatch"
	local resolvedScope: TelemetryBoardScope = scope or "Mine"
	NetClient.SetTelemetrySubscription.Fire({
		Subscribed = subscribed,
		Window = resolvedWindow,
		Scope = resolvedScope,
	})
end

function MatchStateController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("MatchStateController")
end

function MatchStateController.Start(): ()
	if started then
		return
	end
	started = true

	controllerTrove:Add(NetClient.MatchSnapshot.On(applySnapshot))
	controllerTrove:Add(NetClient.EnemyFrame.On(applyEnemyFrame))
	controllerTrove:Add(NetClient.TelemetrySnapshot.On(applyTelemetrySnapshot))
	controllerTrove:Add(NetClient.ShotBatch.On(function(payload: NetTypes.ShotBatchPayload)
		if not SessionController.isMatchMode() then
			return
		end
		local shots: { ClientShotEvent } = table.create(#payload.Shots) :: { ClientShotEvent }
		for i = 1, #payload.Shots do
			local s = payload.Shots[i]
			shots[i] = {
				tileIndex = s.TileIndex,
				enemyId = s.EnemyId,
				damageType = s.DamageType,
				shape = s.Shape,
				isSkill = s.IsSkill,
				isCrit = s.IsCrit,
				radius = s.Radius,
				goldProc = s.GoldProc,
			}
		end
		MatchStateController.onShotBatch:Fire(shots)
	end))

	local lastMode = SessionController.sessionAtom().mode
	controllerTrove:Add(Charm.subscribe(SessionController.sessionAtom, function(session)
		if session.mode ~= lastMode then
			lastMode = session.mode
			resetLocalMatchState()
			if session.mode == "Match" then
				NetClient.RequestInitialSync.Fire()
			end
		end
	end))
end

function MatchStateController.Destroy(): ()
	controllerTrove:Clean()
	resetLocalMatchState()
	started = false
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.expose("MatchStateController", {
		getSnapshot = function(): MatchView
			return MatchStateController.matchStateAtom()
		end,
		getTelemetry = function(): TelemetrySnapshotView
			return MatchStateController.telemetryAtom()
		end,
		getSelectedTile = function(): number?
			return MatchStateController.selectedTileAtom()
		end,
		getEnemies = MatchStateController.getEnemies,
		summon = MatchStateController.summon,
		moveOrSwapTile = MatchStateController.moveOrSwapTile,
		mergeTile = MatchStateController.mergeTile,
		peelRerollTile = MatchStateController.peelRerollTile,
		sellTileUnit = MatchStateController.sellTileUnit,
		purchaseUpgrade = MatchStateController.purchaseUpgrade,
		selectDraftPick = MatchStateController.selectDraftPick,
		triggerBounty = MatchStateController.triggerBounty,
		moveAvatar = MatchStateController.moveAvatar,
		castAvatarSkill = MatchStateController.castAvatarSkill,
		setTelemetrySubscription = MatchStateController.setTelemetrySubscription,
		restartMatch = MatchStateController.restartMatch,
	})
end

return MatchStateController
