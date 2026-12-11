--!strict
-- Server-authoritative Solo match runner backed by MatchLogic, CombatLogic, and Blink.
-- Started/stopped per player by SessionService when launching from or returning to the Sky-Carrier Lobby.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetServer = require("@game/ReplicatedStorage/Shared/Generated/Net/Server")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local AvatarClassLogic = require("@game/ReplicatedStorage/Shared/Modules/AvatarClassLogic")
local BountyMissionLogic = require("@game/ReplicatedStorage/Shared/Modules/BountyMissionLogic")
local ChapterLogic = require("@game/ReplicatedStorage/Shared/Modules/ChapterLogic")
local CombatLogic = require("@game/ReplicatedStorage/Shared/Modules/CombatLogic")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchLogic = require("@game/ReplicatedStorage/Shared/Modules/MatchLogic")
local MatchRewards = require("@game/ReplicatedStorage/Shared/Modules/MatchRewards")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")

local ProfileService = require("./ProfileService")

type MatchState = MatchTypes.MatchState
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack

type PlayerSession = {
	player: Player,
	state: MatchState,
	snapshotAccum: number,
	enemyAccum: number,
	lastEnemyCount: number,
	rewardsCredited: boolean,
	rng: () -> number,
}

local SNAPSHOT_SYNC_INTERVAL = 0.1
local ENEMY_SYNC_INTERVAL = 1 / 15
local MAX_STEP_DT = 0.25

local MatchService = {}

local serviceTrove = Trove.new()
local sessions: { [Player]: PlayerSession } = {}
local started = false

local function computeLeadEnergyRatio(tile: MatchTypes.TileState): number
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

local function buildSnapshotPayload(state: MatchState): NetTypes.MatchSnapshotPayload
	local tileList: { NetTypes.TileSnapshot } = {}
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
	local draftChoices: { NetTypes.UnitIdEnum } = {}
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

local function buildEnemyFramePayload(state: MatchState): NetTypes.EnemyFramePayload
	local enemies = state.enemies
	local list: { NetTypes.EnemySnapshot } = table.create(#enemies) :: { NetTypes.EnemySnapshot }
	for i = 1, #enemies do
		local enemy = enemies[i]
		list[i] = {
			Id = enemy.id,
			Distance = enemy.totalDistanceTraveled,
			Hp = math.max(0, enemy.hp),
			MaxHp = enemy.maxHp,
			Shield = math.max(0, enemy.shield),
			MaxShield = enemy.maxShield,
			IsBoss = enemy.isBoss,
			DebuffMask = CombatLogic.computeDebuffMask(enemy.debuffs),
		}
	end
	return {
		Enemies = list,
	}
end

local function sendSnapshot(session: PlayerSession): ()
	session.snapshotAccum = 0
	NetServer.MatchSnapshot.Fire(session.player, buildSnapshotPayload(session.state))
end

local function sendEnemyFrame(session: PlayerSession): ()
	session.enemyAccum = 0
	session.lastEnemyCount = #session.state.enemies
	NetServer.EnemyFrame.Fire(session.player, buildEnemyFramePayload(session.state))
end

local function removeSession(player: Player): ()
	sessions[player] = nil
end

function MatchService.startMatchForPlayer(player: Player): ()
	local randomGen = Random.new()
	local profile = ProfileService.getProfile(player)
	local classId: MatchTypes.ClassId? = if profile ~= nil then profile.selectedClassId else nil
	local session: PlayerSession = {
		player = player,
		state = MatchLogic.createInitialState(classId),
		snapshotAccum = 0,
		enemyAccum = 0,
		lastEnemyCount = 0,
		rewardsCredited = false,
		rng = function(): number
			return randomGen:NextNumber()
		end,
	}
	sessions[player] = session
	sendSnapshot(session)
	sendEnemyFrame(session)
end

function MatchService.stopMatchForPlayer(player: Player): ()
	removeSession(player)
end

local function stepSession(session: PlayerSession, dt: number): ()
	local state = session.state
	if state.status ~= "Active" then
		return
	end

	local gainedDice = MatchLogic.tickDiceGenerator(state, dt)
	local step = CombatLogic.stepCombat(state, dt, session.rng)

	if (step.wonNow or step.lostNow) and not session.rewardsCredited then
		session.rewardsCredited = true
		local rewards = MatchRewards.calculateRewards(state.status, state.wave, false)
		ProfileService.creditMatchRewards(session.player, rewards)
	end

	if #step.shots > 0 then
		local shotPayloads: { NetTypes.ShotSnapshot } =
			table.create(#step.shots) :: { NetTypes.ShotSnapshot }
		for i = 1, #step.shots do
			local shot = step.shots[i]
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
		NetServer.ShotBatch.Fire(session.player, { Shots = shotPayloads })
	end

	session.snapshotAccum += dt
	local stateChanged = gainedDice > 0
		or step.waveStarted ~= nil
		or #step.kills > 0
		or #step.goldProcs > 0
		or step.miniBossRewardUnitId ~= nil
		or step.chapterBossDefeated ~= nil
		or step.wonNow
		or step.lostNow
		or #state.enemies ~= session.lastEnemyCount

	if stateChanged or session.snapshotAccum >= SNAPSHOT_SYNC_INTERVAL then
		sendSnapshot(session)
	end

	session.enemyAccum += dt
	local hasEnemies = #state.enemies > 0
	local countChanged = #state.enemies ~= session.lastEnemyCount
	if (hasEnemies and session.enemyAccum >= ENEMY_SYNC_INTERVAL) or countChanged then
		sendEnemyFrame(session)
	end
end

local function onHeartbeat(rawDt: number): ()
	local dt = math.min(rawDt, MAX_STEP_DT)
	if dt <= 0 then
		return
	end

	for _, session in pairs(sessions) do
		stepSession(session, dt)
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
		sendSnapshot(session)
		sendEnemyFrame(session)
	end))

	local function runPlayerAction(
		player: Player,
		action: (PlayerSession) -> MatchTypes.ActionResult
	): ()
		local session = sessions[player]
		if session == nil then
			return
		end
		local result = action(session)
		if result.ok then
			sendSnapshot(session)
		end
	end

	serviceTrove:Add(NetServer.Summon.On(function(player: Player)
		runPlayerAction(player, function(session: PlayerSession)
			return MatchLogic.summon(session.state, session.rng)
		end)
	end))

	serviceTrove:Add(
		NetServer.MoveOrSwapTile.On(function(player: Player, payload: NetTypes.MoveOrSwapPayload)
			runPlayerAction(player, function(session: PlayerSession)
				return MatchLogic.moveOrSwapTile(session.state, payload.FromTile, payload.ToTile)
			end)
		end)
	)

	serviceTrove:Add(
		NetServer.MergeTile.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			runPlayerAction(player, function(session: PlayerSession)
				return MatchLogic.mergeTile(session.state, payload.TileIndex, session.rng)
			end)
		end)
	)

	serviceTrove:Add(
		NetServer.PeelRerollTile.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			runPlayerAction(player, function(session: PlayerSession)
				return MatchLogic.peelRerollTile(session.state, payload.TileIndex, session.rng)
			end)
		end)
	)

	serviceTrove:Add(
		NetServer.SellTileUnit.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			runPlayerAction(player, function(session: PlayerSession)
				return MatchLogic.sellTileUnit(session.state, payload.TileIndex)
			end)
		end)
	)

	serviceTrove:Add(
		NetServer.PurchaseUpgrade.On(
			function(player: Player, payload: NetTypes.PurchaseUpgradePayload)
				runPlayerAction(player, function(session: PlayerSession)
					local track: UpgradeTrack = payload.Track
					return MatchLogic.purchaseUpgrade(session.state, track)
				end)
			end
		)
	)

	serviceTrove:Add(
		NetServer.SelectDraftPick.On(
			function(player: Player, payload: NetTypes.SelectDraftPickPayload)
				runPlayerAction(player, function(session: PlayerSession)
					return ChapterLogic.selectDraftPick(session.state, payload.ChoiceIndex)
				end)
			end
		)
	)

	serviceTrove:Add(NetServer.TriggerBounty.On(function(player: Player)
		local session = sessions[player]
		if session == nil then
			return
		end
		local res = BountyMissionLogic.triggerBounty(session.state)
		if res.ok then
			sendSnapshot(session)
			sendEnemyFrame(session)
		end
	end))

	serviceTrove:Add(
		NetServer.MoveAvatar.On(function(player: Player, payload: NetTypes.TileIndexPayload)
			runPlayerAction(player, function(session: PlayerSession)
				return AvatarClassLogic.moveAvatarToTile(session.state, payload.TileIndex)
			end)
		end)
	)

	serviceTrove:Add(NetServer.CastAvatarSkill.On(function(player: Player)
		local session = sessions[player]
		if session == nil then
			return
		end
		local res = AvatarClassLogic.castActiveSkill(session.state)
		if res.ok then
			sendSnapshot(session)
			sendEnemyFrame(session)
		end
	end))

	serviceTrove:Add(NetServer.RestartMatch.On(function(player: Player)
		local session = sessions[player]
		if session == nil then
			return
		end
		local profile = ProfileService.getProfile(player)
		local classId: MatchTypes.ClassId? = if profile ~= nil then profile.selectedClassId else nil
		session.state = MatchLogic.resetMatchState(classId)
		session.snapshotAccum = 0
		session.enemyAccum = 0
		session.lastEnemyCount = 0
		session.rewardsCredited = false
		sendSnapshot(session)
		sendEnemyFrame(session)
	end))

	serviceTrove:Connect(
		RunService.Heartbeat,
		PerfMonitor.wrapDt("MatchService.Heartbeat", onHeartbeat)
	)
end

function MatchService.getSessionState(player: Player): MatchState?
	local session = sessions[player]
	return if session ~= nil then session.state else nil
end

function MatchService.getSessionSummary(player: Player): { [string]: any }?
	local session = sessions[player]
	if session == nil then
		return nil
	end
	local state = session.state
	return {
		status = state.status,
		wave = state.wave,
		gold = state.gold,
		dice = state.dice,
		boardUnits = MatchLogic.getTotalBoardUnits(state),
		aliveMobs = #state.enemies,
		overflowCountdown = state.overflowCountdown,
	}
end

function MatchService.stepForTest(player: Player, dt: number): boolean
	local session = sessions[player]
	if session == nil then
		return false
	end
	stepSession(session, dt)
	return true
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("MatchService", MatchService)
end

return MatchService
