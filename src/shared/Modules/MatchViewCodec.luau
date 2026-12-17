--!strict
-- Pure-Luau snapshot codec and canonical MatchView / MatchActionSink contracts
-- shared between MatchSession, MatchStateController, BoardVisualController, and UI.

local BountyMissionLogic = require("./BountyMissionLogic")
local EnemyCatalog = require("./EnemyCatalog")
local GameConfig = require("./GameConfig")
local MatchLogic = require("./MatchLogic")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")

export type BoardLayoutId = MatchTypes.BoardLayoutId
type BossArchetype = MatchTypes.BossArchetype
type ClassId = MatchTypes.ClassId
type MatchEndReason = MatchTypes.MatchEndReason
type MatchState = MatchTypes.MatchState
type MatchStatus = MatchTypes.MatchStatus
type TileState = MatchTypes.TileState
type UnitId = MatchTypes.UnitId
type UpgradeLevels = MatchTypes.UpgradeLevels
type UpgradeTrack = MatchTypes.UpgradeTrack

export type TileView = MatchTypes.TileView
export type TrackZoneKind = MatchTypes.TrackZoneKind
export type TrackZoneView = MatchTypes.TrackZoneView

export type TileSnapshot = {
	TileIndex: number,
	UnitId: UnitId,
	Count: number,
	LeadEnergyRatio: number,
}

export type TrackZoneSnapshot = {
	Id: number,
	Kind: TrackZoneKind,
	X: number,
	Z: number,
	Radius: number,
	Remaining: number,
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
	SilencedTilesMask: number,
	SlowedTilesMask: number,
	TelegraphedTilesMask: number,
	Tiles: { TileSnapshot },
	TrackZones: { TrackZoneSnapshot },
}

-- Structurally compatible with MatchTypes.MatchReadView (uses TileView without UnitInstanceState arrays).
export type MatchView = {
	boardLayout: BoardLayoutId,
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
	avatarClassId: ClassId,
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
	silencedTilesMask: number,
	slowedTilesMask: number,
	telegraphedTilesMask: number,
	tiles: { [number]: TileView? },
	trackZones: { TrackZoneView },
}

export type MatchViewOverrides = {
	boardLayout: BoardLayoutId?,
	synced: boolean?,
	status: MatchStatus?,
	endReason: MatchEndReason?,
	wave: number?,
	maxWaves: number?,
	chapter: number?,
	upcomingBossArchetype: BossArchetype?,
	upcomingBossWave: number?,
	bossTimerRemaining: number?,
	bossTimerMax: number?,
	draftActive: boolean?,
	draftRemainingSeconds: number?,
	draftChoices: { UnitId }?,
	bountyTier: number?,
	bountyActive: boolean?,
	bountyCooldown: number?,
	bountyTimerRemaining: number?,
	missionsCompletedMask: number?,
	missionTotalCount: number?,
	avatarClassId: ClassId?,
	avatarTileIndex: number?,
	avatarSkillCooldown: number?,
	avatarSkillCooldownMax: number?,
	elapsedSeconds: number?,
	nextWaveCountdown: number?,
	overflowCountdown: number?,
	gold: number?,
	dice: number?,
	diceGeneratorProgress: number?,
	upgrades: UpgradeLevels?,
	aliveMobs: number?,
	mobCap: number?,
	boardUnits: number?,
	boardUnitCap: number?,
	silencedTilesMask: number?,
	slowedTilesMask: number?,
	telegraphedTilesMask: number?,
	tiles: { [number]: TileView? }?,
	trackZones: { TrackZoneView }?,
}

export type MatchActionSink = {
	summon: () -> (),
	mergeTile: (number) -> (),
	peelRerollTile: (number) -> (),
	sellTileUnit: (number) -> (),
	purchaseUpgrade: (UpgradeTrack) -> (),
	selectDraftPick: (number) -> (),
	triggerBounty: () -> (),
	castAvatarSkill: () -> (),
	toggleAvatarMoveMode: () -> (),
	restartMatch: () -> (),
	returnToLobby: () -> (),
	setTelemetrySubscription: ((
		subscribed: boolean,
		window: MatchTypes.TelemetryWindowId?,
		scope: MatchTypes.TelemetryBoardScope?
	) -> ())?,
}

local MatchViewCodec = {}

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

function MatchViewCodec.computeTileDisruptMasks(state: MatchState): (number, number, number)
	local silencedMask = 0
	local slowedMask = 0
	local telegraphedMask = 0

	for tileIdx = 1, GameConfig.GRID_SIZE do
		local silence = state.tileSilences[tileIdx]
		if silence ~= nil and silence > 0 then
			silencedMask = bit32.bor(silencedMask, bit32.lshift(1, tileIdx - 1))
		end
		local slow = state.tileSlows[tileIdx]
		if slow ~= nil and slow.remaining > 0 then
			slowedMask = bit32.bor(slowedMask, bit32.lshift(1, tileIdx - 1))
		end
	end

	for eIdx = 1, #state.enemies do
		local enemy = state.enemies[eIdx]
		local telegraphTiles = enemy.jammerTelegraphTiles
		if enemy.hp > 0 and (enemy.jammerTelegraphRemaining or 0) > 0 and telegraphTiles ~= nil then
			for j = 1, #telegraphTiles do
				local tIdx = telegraphTiles[j]
				if tIdx >= 1 and tIdx <= GameConfig.GRID_SIZE then
					telegraphedMask = bit32.bor(telegraphedMask, bit32.lshift(1, tIdx - 1))
				end
			end
		end
	end

	return silencedMask, slowedMask, telegraphedMask
end

function MatchViewCodec.encodeSnapshot(state: MatchState): MatchSnapshot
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

	local zoneList: { TrackZoneSnapshot } = {}
	for i = 1, #state.trackZones do
		local zone = state.trackZones[i]
		if zone.remaining > 0 then
			table.insert(zoneList, {
				Id = zone.id,
				Kind = zone.kind,
				X = zone.x,
				Z = zone.z,
				Radius = math.max(0, zone.radius),
				Remaining = math.max(0, zone.remaining),
			})
		end
	end

	local silencedMask, slowedMask, telegraphedMask = MatchViewCodec.computeTileDisruptMasks(state)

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
		AliveMobs = EnemyCatalog.computeMobCapLoad(state.enemies),
		MobCap = GameConfig.MOB_CAP,
		BoardUnits = MatchLogic.getTotalBoardUnits(state),
		BoardUnitCap = state.boardUnitCap,
		SilencedTilesMask = silencedMask,
		SlowedTilesMask = slowedMask,
		TelegraphedTilesMask = telegraphedMask,
		Tiles = tileList,
		TrackZones = zoneList,
	}
end

function MatchViewCodec.decodeSnapshot(
	payload: MatchSnapshot,
	boardLayout: BoardLayoutId?
): MatchView
	local tiles: { [number]: TileView? } = {}
	for i = 1, #payload.Tiles do
		local entry = payload.Tiles[i]
		local unitId: UnitId = entry.UnitId
		tiles[entry.TileIndex] = {
			unitId = unitId,
			count = entry.Count,
			leadEnergyRatio = entry.LeadEnergyRatio,
		}
	end

	local draftChoices: { UnitId } = table.create(#payload.DraftChoices) :: { UnitId }
	for i = 1, #payload.DraftChoices do
		local uid: UnitId = payload.DraftChoices[i]
		draftChoices[i] = uid
	end

	local trackZones: { TrackZoneView } = table.create(#payload.TrackZones) :: { TrackZoneView }
	for i = 1, #payload.TrackZones do
		local z = payload.TrackZones[i]
		trackZones[i] = {
			id = z.Id,
			kind = z.Kind,
			x = z.X,
			z = z.Z,
			radius = z.Radius,
			remaining = z.Remaining,
		}
	end

	return {
		boardLayout = if boardLayout ~= nil then boardLayout else TrackGeometry.getDefaultLayout(),
		synced = true,
		status = payload.Status,
		endReason = payload.EndReason,
		wave = payload.Wave,
		maxWaves = payload.MaxWaves,
		chapter = payload.Chapter,
		upcomingBossArchetype = payload.UpcomingBossArchetype,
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
		silencedTilesMask = payload.SilencedTilesMask,
		slowedTilesMask = payload.SlowedTilesMask,
		telegraphedTilesMask = payload.TelegraphedTilesMask,
		tiles = tiles,
		trackZones = trackZones,
	}
end

function MatchViewCodec.createDefaultView(): MatchView
	return {
		boardLayout = TrackGeometry.getDefaultLayout(),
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
		silencedTilesMask = 0,
		slowedTilesMask = 0,
		telegraphedTilesMask = 0,
		tiles = {},
		trackZones = {},
	}
end

function MatchViewCodec.createMockView(overrides: MatchViewOverrides?): MatchView
	local view = MatchViewCodec.createDefaultView()
	view.synced = true
	view.wave = 12
	view.chapter = 2
	view.upcomingBossArchetype = "Blitz"
	view.upcomingBossWave = 20
	view.bountyTier = 2
	view.missionsCompletedMask = 2
	view.elapsedSeconds = 185
	view.nextWaveCountdown = 6.4
	view.gold = 145
	view.dice = 32
	view.diceGeneratorProgress = 0.65
	view.upgrades = {
		DiceGenerator = 2,
		SummonOdds = 3,
		BaseDamage = 2,
		HighTierDamage = 1,
	}
	view.aliveMobs = 18
	view.boardUnits = 7
	view.tiles = {
		[1] = {
			unitId = "C1_Trooper",
			count = 3,
			leadEnergyRatio = 0.72,
		},
		[2] = {
			unitId = "C2_Marksman",
			count = 1,
			leadEnergyRatio = 0,
		},
		[3] = {
			unitId = "C5_Relay",
			count = 2,
			leadEnergyRatio = 0.45,
		},
		[8] = {
			unitId = "C6_Coolant",
			count = 1,
			leadEnergyRatio = 0.85,
		},
	}

	if overrides ~= nil then
		if overrides.boardLayout ~= nil then
			view.boardLayout = overrides.boardLayout
		end
		if overrides.synced ~= nil then
			view.synced = overrides.synced
		end
		if overrides.status ~= nil then
			view.status = overrides.status
		end
		if overrides.endReason ~= nil then
			view.endReason = overrides.endReason
		end
		if overrides.wave ~= nil then
			view.wave = overrides.wave
		end
		if overrides.maxWaves ~= nil then
			view.maxWaves = overrides.maxWaves
		end
		if overrides.chapter ~= nil then
			view.chapter = overrides.chapter
		end
		if overrides.upcomingBossArchetype ~= nil then
			view.upcomingBossArchetype = overrides.upcomingBossArchetype
		end
		if overrides.upcomingBossWave ~= nil then
			view.upcomingBossWave = overrides.upcomingBossWave
		end
		if overrides.bossTimerRemaining ~= nil then
			view.bossTimerRemaining = overrides.bossTimerRemaining
		end
		if overrides.bossTimerMax ~= nil then
			view.bossTimerMax = overrides.bossTimerMax
		end
		if overrides.draftActive ~= nil then
			view.draftActive = overrides.draftActive
		end
		if overrides.draftRemainingSeconds ~= nil then
			view.draftRemainingSeconds = overrides.draftRemainingSeconds
		end
		if overrides.draftChoices ~= nil then
			view.draftChoices = overrides.draftChoices
		end
		if overrides.bountyTier ~= nil then
			view.bountyTier = overrides.bountyTier
		end
		if overrides.bountyActive ~= nil then
			view.bountyActive = overrides.bountyActive
		end
		if overrides.bountyCooldown ~= nil then
			view.bountyCooldown = overrides.bountyCooldown
		end
		if overrides.bountyTimerRemaining ~= nil then
			view.bountyTimerRemaining = overrides.bountyTimerRemaining
		end
		if overrides.missionsCompletedMask ~= nil then
			view.missionsCompletedMask = overrides.missionsCompletedMask
		end
		if overrides.missionTotalCount ~= nil then
			view.missionTotalCount = overrides.missionTotalCount
		end
		if overrides.avatarClassId ~= nil then
			view.avatarClassId = overrides.avatarClassId
		end
		if overrides.avatarTileIndex ~= nil then
			view.avatarTileIndex = overrides.avatarTileIndex
		end
		if overrides.avatarSkillCooldown ~= nil then
			view.avatarSkillCooldown = overrides.avatarSkillCooldown
		end
		if overrides.avatarSkillCooldownMax ~= nil then
			view.avatarSkillCooldownMax = overrides.avatarSkillCooldownMax
		end
		if overrides.elapsedSeconds ~= nil then
			view.elapsedSeconds = overrides.elapsedSeconds
		end
		if overrides.nextWaveCountdown ~= nil then
			view.nextWaveCountdown = overrides.nextWaveCountdown
		end
		if overrides.overflowCountdown ~= nil then
			view.overflowCountdown = overrides.overflowCountdown
		end
		if overrides.gold ~= nil then
			view.gold = overrides.gold
		end
		if overrides.dice ~= nil then
			view.dice = overrides.dice
		end
		if overrides.diceGeneratorProgress ~= nil then
			view.diceGeneratorProgress = overrides.diceGeneratorProgress
		end
		if overrides.upgrades ~= nil then
			view.upgrades = overrides.upgrades
		end
		if overrides.aliveMobs ~= nil then
			view.aliveMobs = overrides.aliveMobs
		end
		if overrides.mobCap ~= nil then
			view.mobCap = overrides.mobCap
		end
		if overrides.boardUnits ~= nil then
			view.boardUnits = overrides.boardUnits
		end
		if overrides.boardUnitCap ~= nil then
			view.boardUnitCap = overrides.boardUnitCap
		end
		if overrides.silencedTilesMask ~= nil then
			view.silencedTilesMask = overrides.silencedTilesMask
		end
		if overrides.slowedTilesMask ~= nil then
			view.slowedTilesMask = overrides.slowedTilesMask
		end
		if overrides.telegraphedTilesMask ~= nil then
			view.telegraphedTilesMask = overrides.telegraphedTilesMask
		end
		if overrides.tiles ~= nil then
			view.tiles = overrides.tiles
		end
		if overrides.trackZones ~= nil then
			view.trackZones = overrides.trackZones
		end
	end

	return view
end

return table.freeze(MatchViewCodec)
