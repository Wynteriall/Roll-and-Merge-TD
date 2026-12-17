--!strict
-- Pure-Luau deep MatchSession orchestrator unifying MatchLogic, CombatLogic,
-- ChapterLogic, BountyMissionLogic, AvatarClassLogic, and MatchRewards behind one narrow seam.

local AvatarClassLogic = require("./AvatarClassLogic")
local BountyMissionLogic = require("./BountyMissionLogic")
local ChapterLogic = require("./ChapterLogic")
local CombatLogic = require("./CombatLogic")
local CombatTelemetry = require("./CombatTelemetry")
local EnemyCatalog = require("./EnemyCatalog")
local MatchLogic = require("./MatchLogic")
local MatchRewards = require("./MatchRewards")
local MatchTypes = require("./MatchTypes")
local MatchViewCodec = require("./MatchViewCodec")

type ActionResult = MatchTypes.ActionResult
type BoardLayoutId = MatchTypes.BoardLayoutId
type BossArchetype = MatchTypes.BossArchetype
type ClassId = MatchTypes.ClassId
type CombatStepResult = MatchTypes.CombatStepResult
type CoreEnemyId = MatchTypes.CoreEnemyId
type EnemyModifierConfig = MatchTypes.EnemyModifierConfig
type EnemyScalingCurve = MatchTypes.EnemyScalingCurve
type MatchEndReason = MatchTypes.MatchEndReason
type MatchState = MatchTypes.MatchState
type MatchStatus = MatchTypes.MatchStatus
type RngFn = MatchTypes.RngFn
type ShotEvent = MatchTypes.ShotEvent
type TelemetryBoardScope = MatchTypes.TelemetryBoardScope
type TelemetrySnapshotNetPayload = CombatTelemetry.TelemetrySnapshotNetPayload
type TelemetryWindowId = MatchTypes.TelemetryWindowId
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack

export type MatchRewardBreakdown = MatchRewards.MatchRewardBreakdown

export type SessionConfig = {
	classId: ClassId?,
	rng: RngFn?,
	doubleRewards: boolean?,
	snapshotSyncInterval: number?,
	enemySyncInterval: number?,
	telemetrySyncInterval: number?,
	enemyCurve: EnemyScalingCurve?,
	activeModifiers: EnemyModifierConfig?,
	boardLayout: BoardLayoutId?,
}

export type MatchCommand =
	{ kind: "Summon" }
	| { kind: "MoveOrSwapTile", fromTile: number, toTile: number }
	| { kind: "MergeTile", tileIndex: number }
	| { kind: "PeelRerollTile", tileIndex: number }
	| { kind: "SellTileUnit", tileIndex: number }
	| { kind: "PurchaseUpgrade", track: UpgradeTrack }
	| { kind: "SelectDraftPick", choiceIndex: number }
	| { kind: "TriggerBounty" }
	| { kind: "MoveAvatar", tileIndex: number }
	| { kind: "CastAvatarSkill" }
	| {
		kind: "SetTelemetrySubscription",
		enabled: boolean,
		window: TelemetryWindowId?,
		scope: TelemetryBoardScope?,
	}
	| { kind: "RestartMatch", classId: ClassId? }

export type TileSnapshot = MatchViewCodec.TileSnapshot
export type TrackZoneSnapshot = MatchViewCodec.TrackZoneSnapshot
export type MatchSnapshot = MatchViewCodec.MatchSnapshot

export type EnemySnapshot = {
	Id: number,
	Archetype: CoreEnemyId,
	Distance: number,
	Speed: number,
	Hp: number,
	MaxHp: number,
	Shield: number,
	MaxShield: number,
	IsBoss: boolean,
	IsElite: boolean,
	TelegraphProgress: number,
	DebuffMask: number,
}

export type EnemyFrame = {
	Enemies: { EnemySnapshot },
}

export type DispatchOutput = {
	result: ActionResult,
	snapshotDirty: boolean,
	enemiesDirty: boolean,
	telemetryDirty: boolean,
	shots: { ShotEvent },
	rewardsToCredit: MatchRewardBreakdown?,
	newlyCompletedMissions: { string },
}

export type StepOutput = {
	step: CombatStepResult?,
	gainedDice: number,
	snapshotDirty: boolean,
	enemiesDirty: boolean,
	telemetryDirty: boolean,
	shots: { ShotEvent },
	rewardsToCredit: MatchRewardBreakdown?,
	newlyCompletedMissions: { string },
}

export type SessionQuery = {
	status: MatchStatus,
	endReason: MatchEndReason,
	wave: number,
	chapter: number,
	gold: number,
	dice: number,
	boardUnits: number,
	boardUnitCap: number,
	aliveMobs: number,
	overflowCountdown: number,
	bountyTier: number,
	bountyActive: boolean,
	missionsCompletedMask: number,
	avatarClassId: ClassId,
	avatarTileIndex: number,
	rewardsCredited: boolean,
	canSummon: boolean,
	canTriggerBounty: boolean,
	canCastAvatarSkill: boolean,
}

export type Session = {
	_state: MatchState,
	_rng: RngFn?,
	_doubleRewards: boolean,
	_snapshotSyncInterval: number,
	_enemySyncInterval: number,
	_telemetrySyncInterval: number,
	_enemyCurve: EnemyScalingCurve?,
	_activeModifiers: EnemyModifierConfig?,
	_snapshotAccum: number,
	_enemyAccum: number,
	_telemetryAccum: number,
	_telemetrySubscribed: boolean,
	_telemetryWindow: TelemetryWindowId,
	_telemetryScope: TelemetryBoardScope,
	_lastEnemyCount: number,
	_lastTrackZoneCount: number,
	_lastSilencedMask: number,
	_lastSlowedMask: number,
	_lastTelegraphedMask: number,
	_rewardsCredited: boolean,
}

local DEFAULT_SNAPSHOT_SYNC_INTERVAL = 0.1
local DEFAULT_ENEMY_SYNC_INTERVAL = 1 / 15
local DEFAULT_TELEMETRY_SYNC_INTERVAL = 1.0
local EMPTY_SHOTS: { ShotEvent } = table.freeze({}) :: { ShotEvent }
local EMPTY_MISSIONS: { string } = table.freeze({}) :: { string }

local MatchSession = {}

function MatchSession.create(config: SessionConfig?): Session
	local classId: ClassId? = if config ~= nil then config.classId else nil
	local rng: RngFn? = if config ~= nil then config.rng else nil
	local doubleRewards = if config ~= nil and config.doubleRewards == true then true else false
	local snapshotInterval = if config ~= nil and config.snapshotSyncInterval ~= nil
		then config.snapshotSyncInterval
		else DEFAULT_SNAPSHOT_SYNC_INTERVAL
	local enemyInterval = if config ~= nil and config.enemySyncInterval ~= nil
		then config.enemySyncInterval
		else DEFAULT_ENEMY_SYNC_INTERVAL
	local telemetryInterval = if config ~= nil and config.telemetrySyncInterval ~= nil
		then config.telemetrySyncInterval
		else DEFAULT_TELEMETRY_SYNC_INTERVAL
	local enemyCurve: EnemyScalingCurve? = if config ~= nil then config.enemyCurve else nil
	local activeModifiers: EnemyModifierConfig? = if config ~= nil
		then config.activeModifiers
		else nil
	local boardLayout: BoardLayoutId? = if config ~= nil then config.boardLayout else nil

	return {
		_state = MatchLogic.createInitialState(classId, enemyCurve, activeModifiers, boardLayout),
		_rng = rng,
		_doubleRewards = doubleRewards,
		_snapshotSyncInterval = snapshotInterval,
		_enemySyncInterval = enemyInterval,
		_telemetrySyncInterval = telemetryInterval,
		_enemyCurve = enemyCurve,
		_activeModifiers = activeModifiers,
		_snapshotAccum = 0,
		_enemyAccum = 0,
		_telemetryAccum = 0,
		_telemetrySubscribed = false,
		_telemetryWindow = "FullMatch",
		_telemetryScope = "Mine",
		_lastEnemyCount = 0,
		_lastTrackZoneCount = 0,
		_lastSilencedMask = 0,
		_lastSlowedMask = 0,
		_lastTelegraphedMask = 0,
		_rewardsCredited = false,
	}
end

function MatchSession.dispatch(session: Session, command: MatchCommand): DispatchOutput
	local state = session._state
	local kind = command.kind

	if kind == "RestartMatch" then
		local cmd = command :: { kind: "RestartMatch", classId: ClassId? }
		session._state = MatchLogic.createInitialState(
			cmd.classId,
			session._enemyCurve,
			session._activeModifiers,
			state.boardLayout
		)
		session._snapshotAccum = 0
		session._enemyAccum = 0
		session._telemetryAccum = 0
		session._telemetrySubscribed = false
		session._lastEnemyCount = 0
		session._lastTrackZoneCount = 0
		session._lastSilencedMask = 0
		session._lastSlowedMask = 0
		session._lastTelegraphedMask = 0
		session._rewardsCredited = false
		return {
			result = { ok = true },
			snapshotDirty = true,
			enemiesDirty = true,
			telemetryDirty = false,
			shots = EMPTY_SHOTS,
			rewardsToCredit = nil,
			newlyCompletedMissions = EMPTY_MISSIONS,
		}
	end

	if kind == "SetTelemetrySubscription" then
		local cmd = command :: {
			kind: "SetTelemetrySubscription",
			enabled: boolean,
			window: TelemetryWindowId?,
			scope: TelemetryBoardScope?,
		}
		session._telemetrySubscribed = cmd.enabled
		if cmd.window ~= nil then
			session._telemetryWindow = cmd.window
		end
		if cmd.scope ~= nil then
			session._telemetryScope = cmd.scope
		end
		session._telemetryAccum = 0
		return {
			result = { ok = true },
			snapshotDirty = false,
			enemiesDirty = false,
			telemetryDirty = cmd.enabled,
			shots = EMPTY_SHOTS,
			rewardsToCredit = nil,
			newlyCompletedMissions = EMPTY_MISSIONS,
		}
	end

	local res: ActionResult
	local mutatesBoard = false
	local mutatesEnemies = false

	if kind == "Summon" then
		res = MatchLogic.summon(state, session._rng)
		mutatesBoard = true
	elseif kind == "MoveOrSwapTile" then
		local cmd = command :: { kind: "MoveOrSwapTile", fromTile: number, toTile: number }
		res = MatchLogic.moveOrSwapTile(state, cmd.fromTile, cmd.toTile)
		mutatesBoard = true
	elseif kind == "MergeTile" then
		local cmd = command :: { kind: "MergeTile", tileIndex: number }
		res = MatchLogic.mergeTile(state, cmd.tileIndex, session._rng)
		mutatesBoard = true
	elseif kind == "PeelRerollTile" then
		local cmd = command :: { kind: "PeelRerollTile", tileIndex: number }
		res = MatchLogic.peelRerollTile(state, cmd.tileIndex, session._rng)
		mutatesBoard = true
	elseif kind == "SellTileUnit" then
		local cmd = command :: { kind: "SellTileUnit", tileIndex: number }
		res = MatchLogic.sellTileUnit(state, cmd.tileIndex)
		mutatesBoard = true
	elseif kind == "PurchaseUpgrade" then
		local cmd = command :: { kind: "PurchaseUpgrade", track: UpgradeTrack }
		res = MatchLogic.purchaseUpgrade(state, cmd.track)
	elseif kind == "SelectDraftPick" then
		local cmd = command :: { kind: "SelectDraftPick", choiceIndex: number }
		res = ChapterLogic.selectDraftPick(state, cmd.choiceIndex)
		mutatesBoard = true
	elseif kind == "TriggerBounty" then
		res = BountyMissionLogic.triggerBounty(state)
		mutatesEnemies = true
	elseif kind == "MoveAvatar" then
		local cmd = command :: { kind: "MoveAvatar", tileIndex: number }
		local prevTelegraph = session._lastTelegraphedMask
		res = AvatarClassLogic.moveAvatarToTile(state, cmd.tileIndex)
		mutatesBoard = true
		if res.ok and prevTelegraph ~= 0 then
			local _, _, nextTel = MatchViewCodec.computeTileDisruptMasks(state)
			if nextTel ~= prevTelegraph then
				mutatesEnemies = true
			end
		end
	elseif kind == "CastAvatarSkill" then
		res = AvatarClassLogic.castActiveSkill(state)
		mutatesEnemies = true
	else
		res = { ok = false, reason = "UnknownCommand" }
	end

	local newlyCompletedMissions = EMPTY_MISSIONS
	if res.ok and mutatesBoard then
		MatchLogic.markAurasDirty(state)
		newlyCompletedMissions = BountyMissionLogic.evaluateMissions(state)
	end

	local snapshotDirty = res.ok
	local enemiesDirty = res.ok and mutatesEnemies
	if snapshotDirty then
		local silMask, slwMask, telMask = MatchViewCodec.computeTileDisruptMasks(state)
		session._snapshotAccum = 0
		session._lastTrackZoneCount = #state.trackZones
		session._lastSilencedMask = silMask
		session._lastSlowedMask = slwMask
		session._lastTelegraphedMask = telMask
	end
	if enemiesDirty then
		session._enemyAccum = 0
		session._lastEnemyCount = #state.enemies
	end

	return {
		result = res,
		snapshotDirty = snapshotDirty,
		enemiesDirty = enemiesDirty,
		telemetryDirty = false,
		shots = EMPTY_SHOTS,
		rewardsToCredit = nil,
		newlyCompletedMissions = newlyCompletedMissions,
	}
end

function MatchSession.step(session: Session, dt: number): StepOutput
	local state = session._state
	if state.status ~= "Active" or dt <= 0 then
		return {
			step = nil,
			gainedDice = 0,
			snapshotDirty = false,
			enemiesDirty = false,
			telemetryDirty = false,
			shots = EMPTY_SHOTS,
			rewardsToCredit = nil,
			newlyCompletedMissions = EMPTY_MISSIONS,
		}
	end

	local hadPendingDraft = state.pendingDraft ~= nil
	local gainedDice = MatchLogic.tickDiceGenerator(state, dt)
	local stepResult = CombatLogic.step(state, dt, session._rng)

	local newlyCompletedMissions = EMPTY_MISSIONS
	local midStepBoardChanged = stepResult.miniBossRewardUnitId ~= nil
		or (hadPendingDraft and state.pendingDraft == nil)
	if midStepBoardChanged then
		MatchLogic.markAurasDirty(state)
		newlyCompletedMissions = BountyMissionLogic.evaluateMissions(state)
	end

	local rewardsToCredit: MatchRewardBreakdown? = nil
	if (stepResult.wonNow or stepResult.lostNow) and not session._rewardsCredited then
		session._rewardsCredited = true
		rewardsToCredit =
			MatchRewards.calculateRewards(state.status, state.wave, session._doubleRewards)
	end

	local telemetryDirty = false
	if stepResult.wonNow or stepResult.lostNow then
		telemetryDirty = true
		session._telemetryAccum = 0
	elseif session._telemetrySubscribed then
		session._telemetryAccum += dt
		if session._telemetryAccum >= session._telemetrySyncInterval then
			session._telemetryAccum = 0
			telemetryDirty = true
		end
	end

	local enemyCount = #state.enemies
	local countChanged = enemyCount ~= session._lastEnemyCount
	local zoneCount = #state.trackZones
	local zoneCountChanged = zoneCount ~= session._lastTrackZoneCount
	local silMask, slwMask, telMask = MatchViewCodec.computeTileDisruptMasks(state)
	local disruptChanged = silMask ~= session._lastSilencedMask
		or slwMask ~= session._lastSlowedMask
		or telMask ~= session._lastTelegraphedMask

	session._snapshotAccum += dt
	local stateChanged = gainedDice > 0
		or stepResult.waveStarted ~= nil
		or #stepResult.kills > 0
		or #stepResult.goldProcs > 0
		or stepResult.miniBossRewardUnitId ~= nil
		or stepResult.chapterBossDefeated ~= nil
		or #newlyCompletedMissions > 0
		or stepResult.wonNow
		or stepResult.lostNow
		or countChanged
		or zoneCountChanged
		or disruptChanged

	local snapshotDirty = stateChanged or session._snapshotAccum >= session._snapshotSyncInterval
	if snapshotDirty then
		session._snapshotAccum = 0
		session._lastTrackZoneCount = zoneCount
		session._lastSilencedMask = silMask
		session._lastSlowedMask = slwMask
		session._lastTelegraphedMask = telMask
	end

	session._enemyAccum += dt
	local hasEnemies = enemyCount > 0
	local enemiesDirty = (hasEnemies and session._enemyAccum >= session._enemySyncInterval)
		or countChanged
	if enemiesDirty then
		session._enemyAccum = 0
		session._lastEnemyCount = enemyCount
	end

	return {
		step = stepResult,
		gainedDice = gainedDice,
		snapshotDirty = snapshotDirty,
		enemiesDirty = enemiesDirty,
		telemetryDirty = telemetryDirty,
		shots = stepResult.shots,
		rewardsToCredit = rewardsToCredit,
		newlyCompletedMissions = newlyCompletedMissions,
	}
end

function MatchSession.getSnapshot(session: Session): MatchSnapshot
	local state = session._state
	local silMask, slwMask, telMask = MatchViewCodec.computeTileDisruptMasks(state)
	session._snapshotAccum = 0
	session._lastTrackZoneCount = #state.trackZones
	session._lastSilencedMask = silMask
	session._lastSlowedMask = slwMask
	session._lastTelegraphedMask = telMask
	return MatchViewCodec.encodeSnapshot(state)
end

function MatchSession.getTelemetrySnapshot(
	session: Session,
	windowOverride: TelemetryWindowId?,
	scopeOverride: TelemetryBoardScope?
): TelemetrySnapshotNetPayload
	local state = session._state
	local resolvedWindow: TelemetryWindowId
	if windowOverride ~= nil then
		resolvedWindow = windowOverride
	elseif state.status == "Won" or state.status == "Lost" then
		resolvedWindow = "FullMatch"
	else
		resolvedWindow = session._telemetryWindow
	end
	local resolvedScope: TelemetryBoardScope = scopeOverride or session._telemetryScope
	local view = CombatTelemetry.buildSnapshot(state.telemetry, resolvedWindow, resolvedScope)
	return CombatTelemetry.encodeSnapshot(view)
end

function MatchSession.getEnemyFrame(session: Session): EnemyFrame
	local state = session._state
	local enemies = state.enemies
	local enemyCount = #enemies
	session._enemyAccum = 0
	session._lastEnemyCount = enemyCount

	local list: { EnemySnapshot } = table.create(enemyCount) :: { EnemySnapshot }
	for i = 1, enemyCount do
		local enemy = enemies[i]
		local archetype: MatchTypes.CoreEnemyId =
			EnemyCatalog.resolveVisualArchetype(enemy.enemyId, enemy.specialization, enemy.isBounty)
		local telegraphProgress = 0
		if
			(enemy.jammerTelegraphRemaining or 0) > 0
			and (enemy.jammerTelegraphDuration or 0) > 0
		then
			telegraphProgress = math.clamp(
				1
					- enemy.jammerTelegraphRemaining :: number
						/ (enemy.jammerTelegraphDuration :: number),
				0.01,
				1
			)
		end
		list[i] = {
			Id = enemy.id,
			Archetype = archetype,
			Distance = enemy.totalDistanceTraveled,
			Speed = enemy.baseSpeed,
			Hp = math.max(0, enemy.hp),
			MaxHp = enemy.maxHp,
			Shield = math.max(0, enemy.shield),
			MaxShield = enemy.maxShield,
			IsBoss = enemy.isBoss,
			IsElite = enemy.isElite == true,
			TelegraphProgress = telegraphProgress,
			DebuffMask = CombatLogic.computeDebuffMask(enemy.debuffs),
		}
	end
	return {
		Enemies = list,
	}
end

function MatchSession.query(session: Session): SessionQuery
	local state = session._state
	return {
		status = state.status,
		endReason = state.endReason,
		wave = state.wave,
		chapter = state.chapter,
		gold = state.gold,
		dice = state.dice,
		boardUnits = MatchLogic.getTotalBoardUnits(state),
		boardUnitCap = state.boardUnitCap,
		aliveMobs = EnemyCatalog.computeMobCapLoad(state.enemies),
		overflowCountdown = state.overflowCountdown,
		bountyTier = state.bountyTier,
		bountyActive = state.activeBountyEnemyId ~= nil,
		missionsCompletedMask = BountyMissionLogic.computeCompletedMissionMask(state),
		avatarClassId = state.avatarClassId,
		avatarTileIndex = state.avatarTileIndex,
		rewardsCredited = session._rewardsCredited,
		canSummon = MatchLogic.canSummon(state),
		canTriggerBounty = BountyMissionLogic.canTriggerBounty(state),
		canCastAvatarSkill = AvatarClassLogic.canCastActiveSkill(state),
	}
end

function MatchSession.getState(session: Session): MatchState
	return session._state
end

return table.freeze(MatchSession)
