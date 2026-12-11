--!strict
-- Pure-Luau deep MatchSession orchestrator unifying MatchLogic, CombatLogic,
-- ChapterLogic, BountyMissionLogic, AvatarClassLogic, and MatchRewards behind one narrow seam.

local AvatarClassLogic = require("./AvatarClassLogic")
local BountyMissionLogic = require("./BountyMissionLogic")
local ChapterLogic = require("./ChapterLogic")
local CombatLogic = require("./CombatLogic")
local GameConfig = require("./GameConfig")
local DebuffRules = require("./MatchInternal/DebuffRules")
local MatchLogic = require("./MatchLogic")
local MatchRewards = require("./MatchRewards")
local MatchTypes = require("./MatchTypes")

type ActionResult = MatchTypes.ActionResult
type BossArchetype = MatchTypes.BossArchetype
type ClassId = MatchTypes.ClassId
type CombatStepResult = MatchTypes.CombatStepResult
type MatchEndReason = MatchTypes.MatchEndReason
type MatchState = MatchTypes.MatchState
type MatchStatus = MatchTypes.MatchStatus
type RngFn = MatchTypes.RngFn
type ShotEvent = MatchTypes.ShotEvent
type TileState = MatchTypes.TileState
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack

export type MatchRewardBreakdown = MatchRewards.MatchRewardBreakdown

export type SessionConfig = {
	classId: ClassId?,
	rng: RngFn?,
	doubleRewards: boolean?,
	snapshotSyncInterval: number?,
	enemySyncInterval: number?,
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
	| { kind: "RestartMatch", classId: ClassId? }

export type TileSnapshot = {
	TileIndex: number,
	UnitId: UnitId,
	Count: number,
	LeadEnergyRatio: number,
}

export type MatchSnapshot = {
	Status: MatchStatus,
	EndReason: MatchEndReason,
	Wave: number,
	MaxWaves: number,
	Chapter: number,
	UpcomingBossArchetype: BossArchetype,
	UpcomingBossWave: number,
	BossTimerRemaining: number,
	BossTimerMax: number,
	DraftActive: boolean,
	DraftRemainingSeconds: number,
	DraftChoices: { UnitId },
	BountyTier: number,
	BountyActive: boolean,
	BountyCooldown: number,
	BountyTimerRemaining: number,
	MissionsCompletedMask: number,
	MissionTotalCount: number,
	AvatarClassId: ClassId,
	AvatarTileIndex: number,
	AvatarSkillCooldown: number,
	AvatarSkillCooldownMax: number,
	ElapsedSeconds: number,
	NextWaveCountdown: number,
	OverflowCountdown: number,
	Gold: number,
	Dice: number,
	DiceGeneratorProgress: number,
	DiceGenLevel: number,
	SummonOddsLevel: number,
	BaseDamageLevel: number,
	HighTierDamageLevel: number,
	AliveMobs: number,
	MobCap: number,
	BoardUnits: number,
	BoardUnitCap: number,
	Tiles: { TileSnapshot },
}

export type EnemySnapshot = {
	Id: number,
	Distance: number,
	Hp: number,
	MaxHp: number,
	Shield: number,
	MaxShield: number,
	IsBoss: boolean,
	DebuffMask: number,
}

export type EnemyFrame = {
	Enemies: { EnemySnapshot },
}

export type DispatchOutput = {
	result: ActionResult,
	snapshotDirty: boolean,
	enemiesDirty: boolean,
	shots: { ShotEvent },
	rewardsToCredit: MatchRewardBreakdown?,
	newlyCompletedMissions: { string },
}

export type StepOutput = {
	step: CombatStepResult?,
	gainedDice: number,
	snapshotDirty: boolean,
	enemiesDirty: boolean,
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
	_snapshotAccum: number,
	_enemyAccum: number,
	_lastEnemyCount: number,
	_rewardsCredited: boolean,
}

local DEFAULT_SNAPSHOT_SYNC_INTERVAL = 0.1
local DEFAULT_ENEMY_SYNC_INTERVAL = 1 / 15
local EMPTY_SHOTS: { ShotEvent } = table.freeze({}) :: { ShotEvent }
local EMPTY_MISSIONS: { string } = table.freeze({}) :: { string }

local MatchSession = {}

local function computeLeadEnergyRatio(tile: TileState): number
	local def = GameConfig.getUnitDef(tile.unitId)
	if def.energyCost <= 0 or #tile.units == 0 then
		return 0
	end
	local maxEnergy = 0
	for i = 1, #tile.units do
		local e = tile.units[i].energy
		if e > maxEnergy then
			maxEnergy = e
		end
	end
	return math.clamp(maxEnergy / def.energyCost, 0, 1)
end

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

	return {
		_state = MatchLogic.createInitialState(classId),
		_rng = rng,
		_doubleRewards = doubleRewards,
		_snapshotSyncInterval = snapshotInterval,
		_enemySyncInterval = enemyInterval,
		_snapshotAccum = 0,
		_enemyAccum = 0,
		_lastEnemyCount = 0,
		_rewardsCredited = false,
	}
end

function MatchSession.dispatch(session: Session, command: MatchCommand): DispatchOutput
	local state = session._state
	local kind = command.kind

	if kind == "RestartMatch" then
		local cmd = command :: { kind: "RestartMatch", classId: ClassId? }
		session._state = MatchLogic.createInitialState(cmd.classId)
		session._snapshotAccum = 0
		session._enemyAccum = 0
		session._lastEnemyCount = 0
		session._rewardsCredited = false
		return {
			result = { ok = true },
			snapshotDirty = true,
			enemiesDirty = true,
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
		res = AvatarClassLogic.moveAvatarToTile(state, cmd.tileIndex)
		mutatesBoard = true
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
		session._snapshotAccum = 0
	end
	if enemiesDirty then
		session._enemyAccum = 0
		session._lastEnemyCount = #state.enemies
	end

	return {
		result = res,
		snapshotDirty = snapshotDirty,
		enemiesDirty = enemiesDirty,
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
			shots = EMPTY_SHOTS,
			rewardsToCredit = nil,
			newlyCompletedMissions = EMPTY_MISSIONS,
		}
	end

	local hadPendingDraft = state.pendingDraft ~= nil
	local gainedDice = MatchLogic.tickDiceGenerator(state, dt)
	local stepResult = CombatLogic.stepCombat(state, dt, session._rng)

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

	local enemyCount = #state.enemies
	local countChanged = enemyCount ~= session._lastEnemyCount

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

	local snapshotDirty = stateChanged or session._snapshotAccum >= session._snapshotSyncInterval
	if snapshotDirty then
		session._snapshotAccum = 0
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
		shots = stepResult.shots,
		rewardsToCredit = rewardsToCredit,
		newlyCompletedMissions = newlyCompletedMissions,
	}
end

function MatchSession.getSnapshot(session: Session): MatchSnapshot
	local state = session._state
	session._snapshotAccum = 0

	local tileList: { TileSnapshot } = {}
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[tileIdx]
		if tile ~= nil and tile.count > 0 then
			local unitId: UnitId = tile.unitId
			table.insert(tileList, {
				TileIndex = tileIdx,
				UnitId = unitId,
				Count = tile.count,
				LeadEnergyRatio = computeLeadEnergyRatio(tile),
			})
		end
	end

	local draft = state.pendingDraft
	local draftChoices: { UnitId } = {}
	if draft ~= nil then
		for i = 1, #draft.choices do
			draftChoices[i] = draft.choices[i]
		end
	end

	return {
		Status = state.status,
		EndReason = state.endReason,
		Wave = state.wave,
		MaxWaves = GameConfig.MAX_WAVES,
		Chapter = state.chapter,
		UpcomingBossArchetype = state.upcomingBossArchetype,
		UpcomingBossWave = state.upcomingBossWave,
		BossTimerRemaining = math.max(0, state.bossTimerRemaining),
		BossTimerMax = math.max(0, state.bossTimerMax),
		DraftActive = draft ~= nil,
		DraftRemainingSeconds = if draft ~= nil then math.max(0, draft.remainingSeconds) else 0,
		DraftChoices = draftChoices,
		BountyTier = state.bountyTier,
		BountyActive = state.activeBountyEnemyId ~= nil,
		BountyCooldown = math.max(0, state.bountyCooldownRemaining),
		BountyTimerRemaining = math.max(0, state.bountyTimerRemaining),
		MissionsCompletedMask = BountyMissionLogic.computeCompletedMissionMask(state),
		MissionTotalCount = #GameConfig.IN_MATCH_MISSIONS,
		AvatarClassId = state.avatarClassId,
		AvatarTileIndex = state.avatarTileIndex,
		AvatarSkillCooldown = math.max(0, state.avatarSkillCooldown),
		AvatarSkillCooldownMax = math.max(0, state.avatarSkillCooldownMax),
		ElapsedSeconds = math.max(0, state.elapsedSeconds),
		NextWaveCountdown = math.max(0, state.nextWaveCountdown),
		OverflowCountdown = math.max(0, state.overflowCountdown),
		Gold = math.max(0, math.floor(state.gold)),
		Dice = math.max(0, math.floor(state.dice)),
		DiceGeneratorProgress = math.clamp(state.diceGeneratorProgress, 0, 0.9999),
		DiceGenLevel = state.upgrades.DiceGenerator,
		SummonOddsLevel = state.upgrades.SummonOdds,
		BaseDamageLevel = state.upgrades.BaseDamage,
		HighTierDamageLevel = state.upgrades.HighTierDamage,
		AliveMobs = #state.enemies,
		MobCap = GameConfig.MOB_CAP,
		BoardUnits = MatchLogic.getTotalBoardUnits(state),
		BoardUnitCap = state.boardUnitCap,
		Tiles = tileList,
	}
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
		list[i] = {
			Id = enemy.id,
			Distance = enemy.totalDistanceTraveled,
			Hp = math.max(0, enemy.hp),
			MaxHp = enemy.maxHp,
			Shield = math.max(0, enemy.shield),
			MaxShield = enemy.maxShield,
			IsBoss = enemy.isBoss,
			DebuffMask = DebuffRules.computeDebuffMask(enemy.debuffs),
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
		aliveMobs = #state.enemies,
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
