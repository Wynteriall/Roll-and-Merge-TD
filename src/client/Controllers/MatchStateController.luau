--!strict
-- Client-side match state store (Charm atoms) + Blink network bridge & action senders.
-- Session-aware for match state; always active for ProfileSummary and PlayerSettingsSync.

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

local SessionController = require("./SessionController")

type MatchStatus = MatchTypes.MatchStatus
type MatchEndReason = MatchTypes.MatchEndReason
type BossArchetype = MatchTypes.BossArchetype
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type UpgradeLevels = MatchTypes.UpgradeLevels
type DamageType = MatchTypes.DamageType
type AttackShape = MatchTypes.AttackShape
type ProfileSummaryView = PlayerProfile.ProfileSummaryView
type DeviceBucket = PlayerSettings.DeviceBucket
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type ClientTileView = {
	unitId: UnitId,
	count: number,
	units: { MatchTypes.UnitInstanceState },
	leadEnergyRatio: number,
}

export type ClientMatchView = {
	synced: boolean,
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	maxWaves: number,
	chapter: number,
	upcomingBossArchetype: BossArchetype,
	upcomingBossWave: number,
	bossTimerRemaining: number,
	bossTimerMax: number,
	draftActive: boolean,
	draftRemainingSeconds: number,
	draftChoices: { UnitId },
	bountyTier: number,
	bountyActive: boolean,
	bountyCooldown: number,
	bountyTimerRemaining: number,
	missionsCompletedMask: number,
	missionTotalCount: number,
	avatarClassId: MatchTypes.ClassId,
	avatarTileIndex: number,
	avatarSkillCooldown: number,
	avatarSkillCooldownMax: number,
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
	shield: number,
	maxShield: number,
	isBoss: boolean,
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

local function createDefaultView(): ClientMatchView
	return {
		synced = false,
		status = "Active",
		endReason = "None",
		wave = 0,
		maxWaves = GameConfig.MAX_WAVES,
		chapter = 1,
		upcomingBossArchetype = GameConfig.CHAPTER_ARCHETYPES[1],
		upcomingBossWave = GameConfig.CHAPTER_SIZE,
		bossTimerRemaining = 0,
		bossTimerMax = 0,
		draftActive = false,
		draftRemainingSeconds = 0,
		draftChoices = {},
		bountyTier = 1,
		bountyActive = false,
		bountyCooldown = 0,
		bountyTimerRemaining = 0,
		missionsCompletedMask = 0,
		missionTotalCount = #GameConfig.IN_MATCH_MISSIONS,
		avatarClassId = "Tactician",
		avatarTileIndex = GameConfig.AVATAR_DEFAULT_TILE,
		avatarSkillCooldown = 0,
		avatarSkillCooldownMax = GameConfig.AVATAR_SKILL_COOLDOWN,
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
MatchStateController.avatarMoveModeAtom = Charm.atom(false)
MatchStateController.draggingFromTileAtom = Charm.atom(nil :: number?)
MatchStateController.hoveredDragTargetAtom = Charm.atom(nil :: number?)

MatchStateController.onShotBatch = LemonSignal.new()
MatchStateController.onPlayerSettingsSync = (
	LemonSignal.new() :: any
) :: LemonSignal.Signal<DeviceBucket, PlayerSettingsData>

local latestEnemies: { ClientEnemyView } = {}
local latestEnemiesById: { [number]: ClientEnemyView } = {}

local function resetLocalMatchState(): ()
	latestEnemies = {}
	latestEnemiesById = {}
	MatchStateController.selectedTileAtom(nil)
	MatchStateController.avatarMoveModeAtom(false)
	MatchStateController.draggingFromTileAtom(nil)
	MatchStateController.hoveredDragTargetAtom(nil)
	MatchStateController.matchStateAtom(createDefaultView())
end

local function applySnapshot(payload: NetTypes.MatchSnapshotPayload): ()
	if not SessionController.isMatchMode() then
		return
	end

	local tiles: { [number]: ClientTileView? } = {}
	for i = 1, #payload.Tiles do
		local entry = payload.Tiles[i]
		local unitId: UnitId = entry.UnitId
		local unitInstances: { MatchTypes.UnitInstanceState } = {}
		for u = 1, entry.Count do
			unitInstances[u] = {
				attackCooldown = 0,
				energy = 0,
				shotCount = 0,
				level = 1,
			}
		end
		tiles[entry.TileIndex] = {
			unitId = unitId,
			count = entry.Count,
			units = unitInstances,
			leadEnergyRatio = entry.LeadEnergyRatio,
		}
	end

	local status: MatchStatus = payload.Status
	local endReason: MatchEndReason = payload.EndReason
	local upcomingBossArchetype: BossArchetype = payload.UpcomingBossArchetype
	local draftChoices: { UnitId } = {}
	for i = 1, #payload.DraftChoices do
		local uid: UnitId = payload.DraftChoices[i]
		draftChoices[i] = uid
	end
	local nextView: ClientMatchView = {
		synced = true,
		status = status,
		endReason = endReason,
		wave = payload.Wave,
		maxWaves = payload.MaxWaves,
		chapter = payload.Chapter,
		upcomingBossArchetype = upcomingBossArchetype,
		upcomingBossWave = payload.UpcomingBossWave,
		bossTimerRemaining = payload.BossTimerRemaining,
		bossTimerMax = payload.BossTimerMax,
		draftActive = payload.DraftActive,
		draftRemainingSeconds = payload.DraftRemainingSeconds,
		draftChoices = draftChoices,
		bountyTier = payload.BountyTier,
		bountyActive = payload.BountyActive,
		bountyCooldown = payload.BountyCooldown,
		bountyTimerRemaining = payload.BountyTimerRemaining,
		missionsCompletedMask = payload.MissionsCompletedMask,
		missionTotalCount = payload.MissionTotalCount,
		avatarClassId = payload.AvatarClassId,
		avatarTileIndex = payload.AvatarTileIndex,
		avatarSkillCooldown = payload.AvatarSkillCooldown,
		avatarSkillCooldownMax = payload.AvatarSkillCooldownMax,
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

	local selected = MatchStateController.selectedTileAtom()
	if selected ~= nil then
		if status ~= "Active" or tiles[selected] == nil then
			MatchStateController.selectedTileAtom(nil)
		end
	end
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
			distance = e.Distance,
			hp = e.Hp,
			maxHp = e.MaxHp,
			shield = e.Shield,
			maxShield = e.MaxShield,
			isBoss = e.IsBoss,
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
	NetClient.RestartMatch.Fire()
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
		purchaseUpgrade = MatchStateController.purchaseUpgrade,
		selectDraftPick = MatchStateController.selectDraftPick,
		triggerBounty = MatchStateController.triggerBounty,
		moveAvatar = MatchStateController.moveAvatar,
		castAvatarSkill = MatchStateController.castAvatarSkill,
		restartMatch = MatchStateController.restartMatch,
	})
end

return MatchStateController
