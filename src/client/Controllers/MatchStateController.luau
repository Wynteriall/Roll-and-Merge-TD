--!strict
-- Client-side match state store (Charm atoms) + Blink network bridge & action senders.

local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local LemonSignal = require("@game/ReplicatedStorage/Packages/LemonSignal")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetClient = require("@game/ReplicatedStorage/Shared/Generated/Net/Client")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerProfile = require("@game/ReplicatedStorage/Shared/Modules/PlayerProfile")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

type MatchStatus = MatchTypes.MatchStatus
type MatchEndReason = MatchTypes.MatchEndReason
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type UpgradeLevels = MatchTypes.UpgradeLevels
type ProfileSummaryView = PlayerProfile.ProfileSummaryView
type DeviceBucket = PlayerSettings.DeviceBucket
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type ClientTileView = MatchTypes.TileState

export type ClientMatchView = {
	synced: boolean,
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	maxWaves: number,
	elapsedSeconds: number,
	nextWaveCountdown: number,
	overflowCountdown: number,
	gold: number,
	dice: number,
	diceGeneratorProgress: number,
	upgrades: UpgradeLevels,
	aliveMobs: number,
	mobCap: number,
	boardUnits: number,
	boardUnitCap: number,
	tiles: { [number]: ClientTileView? },
}

export type ClientEnemyView = {
	id: number,
	distance: number,
	hp: number,
	maxHp: number,
	receivedAt: number,
}

export type ClientShotEvent = {
	tileIndex: number,
	enemyId: number,
}

local function createDefaultView(): ClientMatchView
	return {
		synced = false,
		status = "Active",
		endReason = "None",
		wave = 0,
		maxWaves = GameConfig.MAX_WAVES,
		elapsedSeconds = 0,
		nextWaveCountdown = GameConfig.INITIAL_WAVE_PREP_SECONDS,
		overflowCountdown = 0,
		gold = GameConfig.STARTING_GOLD,
		dice = GameConfig.STARTING_DICE,
		diceGeneratorProgress = 0,
		upgrades = {
			DiceGenerator = 1,
			SummonOdds = 1,
			BaseDamage = 1,
			HighTierDamage = 1,
		},
		aliveMobs = 0,
		mobCap = GameConfig.MOB_CAP,
		boardUnits = 0,
		boardUnitCap = GameConfig.BOARD_UNIT_CAP,
		tiles = {},
	}
end

local MatchStateController = {}

local controllerTrove = Trove.new()
local started = false

MatchStateController.matchStateAtom = Charm.atom(createDefaultView())
MatchStateController.profileSummaryAtom = Charm.atom(nil :: ProfileSummaryView?)
MatchStateController.selectedTileAtom = Charm.atom(nil :: number?)
MatchStateController.draggingFromTileAtom = Charm.atom(nil :: number?)
MatchStateController.hoveredDragTargetAtom = Charm.atom(nil :: number?)

MatchStateController.onShotBatch = LemonSignal.new()
MatchStateController.onPlayerSettingsSync = (
	LemonSignal.new() :: any
) :: LemonSignal.Signal<DeviceBucket, PlayerSettingsData>

local latestEnemies: { ClientEnemyView } = {}
local latestEnemiesById: { [number]: ClientEnemyView } = {}

local function applySnapshot(payload: NetTypes.MatchSnapshotPayload): ()
	local tiles: { [number]: ClientTileView? } = {}
	for i = 1, #payload.Tiles do
		local entry = payload.Tiles[i]
		local unitId: UnitId = entry.UnitId
		tiles[entry.TileIndex] = {
			unitId = unitId,
			count = entry.Count,
			attackCooldown = 0,
		}
	end

	local status: MatchStatus = payload.Status
	local endReason: MatchEndReason = payload.EndReason
	local nextView: ClientMatchView = {
		synced = true,
		status = status,
		endReason = endReason,
		wave = payload.Wave,
		maxWaves = payload.MaxWaves,
		elapsedSeconds = payload.ElapsedSeconds,
		nextWaveCountdown = payload.NextWaveCountdown,
		overflowCountdown = payload.OverflowCountdown,
		gold = payload.Gold,
		dice = payload.Dice,
		diceGeneratorProgress = payload.DiceGeneratorProgress,
		upgrades = {
			DiceGenerator = payload.DiceGenLevel,
			SummonOdds = payload.SummonOddsLevel,
			BaseDamage = payload.BaseDamageLevel,
			HighTierDamage = payload.HighTierDamageLevel,
		},
		aliveMobs = payload.AliveMobs,
		mobCap = payload.MobCap,
		boardUnits = payload.BoardUnits,
		boardUnitCap = payload.BoardUnitCap,
		tiles = tiles,
	}

	MatchStateController.matchStateAtom(nextView)

	-- Auto-clear selection if the selected tile became empty or the match ended
	local selected = MatchStateController.selectedTileAtom()
	if selected ~= nil then
		if status ~= "Active" or tiles[selected] == nil then
			MatchStateController.selectedTileAtom(nil)
		end
	end
end

local function applyEnemyFrame(payload: NetTypes.EnemyFramePayload): ()
	local now = os.clock()
	local count = #payload.Enemies
	local nextList: { ClientEnemyView } = table.create(count) :: { ClientEnemyView }
	local nextMap: { [number]: ClientEnemyView } = {}
	for i = 1, count do
		local e = payload.Enemies[i]
		local view: ClientEnemyView = {
			id = e.Id,
			distance = e.Distance,
			hp = e.Hp,
			maxHp = e.MaxHp,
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

function MatchStateController.craftChampion(): ()
	NetClient.CraftChampion.Fire()
end

function MatchStateController.purchaseUpgrade(track: UpgradeTrack): ()
	NetClient.PurchaseUpgrade.Fire({
		Track = track,
	})
end

function MatchStateController.restartMatch(): ()
	MatchStateController.selectedTileAtom(nil)
	MatchStateController.setDragState(nil, nil)
	NetClient.RestartMatch.Fire()
end

function MatchStateController.requestProfileSync(deviceBucket: DeviceBucket): ()
	NetClient.RequestProfileSync.Fire({
		DeviceBucket = deviceBucket,
	})
end

function MatchStateController.savePlayerSettings(
	deviceBucket: DeviceBucket,
	settings: PlayerSettingsData
): ()
	local payload: NetTypes.PlayerSettingsPayload = PlayerSettings.toNetPayload(settings)
	NetClient.SavePlayerSettings.Fire({
		DeviceBucket = deviceBucket,
		Settings = payload,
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
	controllerTrove:Add(NetClient.ShotBatch.On(function(payload: NetTypes.ShotBatchPayload)
		local shots: { ClientShotEvent } = table.create(#payload.Shots) :: { ClientShotEvent }
		for i = 1, #payload.Shots do
			local s = payload.Shots[i]
			shots[i] = {
				tileIndex = s.TileIndex,
				enemyId = s.EnemyId,
			}
		end
		MatchStateController.onShotBatch:Fire(shots)
	end))
	controllerTrove:Add(
		NetClient.ProfileSummary.On(function(payload: NetTypes.ProfileSummaryPayload)
			MatchStateController.profileSummaryAtom(PlayerProfile.fromNetSummaryPayload(payload))
		end)
	)
	controllerTrove:Add(
		NetClient.PlayerSettingsSync.On(function(payload: NetTypes.PlayerSettingsSyncPayload)
			local bucket: DeviceBucket = PlayerSettings.sanitizeDeviceBucket(payload.DeviceBucket)
			local decoded = PlayerSettings.fromNetPayload(payload.Settings)
			MatchStateController.onPlayerSettingsSync:Fire(bucket, decoded)
		end)
	)

	NetClient.RequestInitialSync.Fire()
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.expose("MatchStateController", {
		getSnapshot = function(): ClientMatchView
			return MatchStateController.matchStateAtom()
		end,
		getProfileSummary = function(): ProfileSummaryView?
			return MatchStateController.profileSummaryAtom()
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
		craftChampion = MatchStateController.craftChampion,
		purchaseUpgrade = MatchStateController.purchaseUpgrade,
		restartMatch = MatchStateController.restartMatch,
	})
end

return MatchStateController
