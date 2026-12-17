--!strict
-- Pure, Roblox-independent board, economy, and upgrade simulation for Roll & Merge TD.

local CombatTelemetry = require("./CombatTelemetry")
local EnemyModifiers = require("./EnemyModifiers")
local GameConfig = require("./GameConfig")
local MatchUtil = require("./MatchInternal/MatchUtil")
local MatchTypes = require("./MatchTypes")
local TrackGeometry = require("./TrackGeometry")
local UnitCatalog = require("./UnitCatalog")

type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type UnitInstanceState = MatchTypes.UnitInstanceState
type TileState = MatchTypes.TileState
type MatchTileMap = MatchTypes.MatchTileMap
type MatchReadView = MatchTypes.MatchReadView
type MatchState = MatchTypes.MatchState
type ActionResult = MatchTypes.ActionResult
type RngFn = MatchTypes.RngFn

local MatchLogic = {}

local SUMMONABLE_RARITIES: { Rarity } = {
	"Common",
	"Rare",
	"Epic",
	"Legendary",
}

local function fail(reason: string): ActionResult
	return {
		ok = false,
		reason = reason,
	}
end

local function succeed(tileIndex: number?, unitId: UnitId?): ActionResult
	return {
		ok = true,
		tileIndex = tileIndex,
		unitId = unitId,
	}
end

local function getRarityWeight(weights: GameConfig.SummonWeightRow, rarity: Rarity): number
	if rarity == "Common" then
		return weights.Common
	elseif rarity == "Rare" then
		return weights.Rare
	elseif rarity == "Epic" then
		return weights.Epic
	elseif rarity == "Legendary" then
		return weights.Legendary
	end
	return 0
end

local function rollRarity(summonOddsLevel: number, rng: RngFn?): Rarity
	local weights = GameConfig.getSummonWeights(summonOddsLevel)
	local activeRarities: { Rarity } = {}
	local activeWeights: { number } = {}
	local total = 0

	for i = 1, #SUMMONABLE_RARITIES do
		local rarity: Rarity = SUMMONABLE_RARITIES[i]
		if UnitCatalog.hasRarityPool(rarity) then
			local w = getRarityWeight(weights, rarity)
			if w > 0 then
				table.insert(activeRarities, rarity)
				table.insert(activeWeights, w)
				total += w
			end
		end
	end

	if #activeRarities == 0 then
		return "Common"
	end
	if #activeRarities == 1 then
		return activeRarities[1]
	end

	local roll = MatchUtil.sampleRandom01(rng) * total
	for i = 1, #activeRarities do
		local w = activeWeights[i]
		if roll < w then
			return activeRarities[i]
		end
		roll -= w
	end

	return activeRarities[#activeRarities]
end

local function rollUnitInRarity(rarity: Rarity, rng: RngFn?): UnitId
	local pool = UnitCatalog.getIdsByRarity(rarity)
	local idx = math.clamp(math.floor(MatchUtil.sampleRandom01(rng) * #pool) + 1, 1, #pool)
	return pool[idx]
end

local function findStackableTile(state: MatchState, unitId: UnitId): number?
	local maxStack = GameConfig.getUnitDef(unitId).maxStack
	for i = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[i]
		if tile ~= nil and tile.unitId == unitId and tile.count < maxStack then
			return i
		end
	end
	return nil
end

local function findEmptyTile(tiles: MatchTileMap): number?
	for i = 1, GameConfig.GRID_SIZE do
		if tiles[i] == nil then
			return i
		end
	end
	return nil
end

function MatchLogic.createUnitInstance(level: number?): UnitInstanceState
	return {
		attackCooldown = 0,
		energy = 0,
		shotCount = 0,
		level = level or 1,
	}
end

local function placeUnitAutoStack(
	state: MatchState,
	unitId: UnitId,
	unitInst: UnitInstanceState?
): number?
	local inst = if unitInst ~= nil then unitInst else MatchLogic.createUnitInstance()
	local stackIdx = findStackableTile(state, unitId)
	if stackIdx ~= nil then
		local existing = state.tiles[stackIdx]
		if existing ~= nil then
			table.insert(existing.units, inst)
			existing.count = #existing.units
			return stackIdx
		end
	end
	local emptyIdx = findEmptyTile(state.tiles)
	if emptyIdx ~= nil then
		state.tiles[emptyIdx] = {
			unitId = unitId,
			count = 1,
			units = { inst },
		}
		return emptyIdx
	end
	return nil
end

local function createEmptyTileAuras(): { [number]: MatchTypes.TileAuraStats }
	local auras: { [number]: MatchTypes.TileAuraStats } = table.create(GameConfig.GRID_SIZE)
	for i = 1, GameConfig.GRID_SIZE do
		auras[i] = {
			attackBonus = 0,
			attackSpeedBonus = 0,
			critChanceBonus = 0,
			critDamageBonus = 0,
			energyRechargeBonus = 0,
			empDamageBonus = 0,
			techSkillDamageBonus = 0,
			rangeBonus = 0,
			bossDamageBonus = 0,
			controlProcBonus = 0,
			economyProcBonus = 0,
		}
	end
	return auras
end

function MatchLogic.markAurasDirty(state: MatchState): ()
	state.aurasDirty = true
end

function MatchLogic.placeUnitOrGrantDice(
	state: MatchState,
	unitId: UnitId,
	fallbackDice: number
): number?
	local cap = if state.boardUnitCap > 0 then state.boardUnitCap else GameConfig.BOARD_UNIT_CAP
	if MatchLogic.getTotalBoardUnits(state) < cap then
		local placedIdx = placeUnitAutoStack(state, unitId)
		if placedIdx ~= nil then
			return placedIdx
		end
	end
	state.dice += math.max(0, fallbackDice)
	return nil
end

function MatchLogic.createInitialState(
	classId: MatchTypes.ClassId?,
	enemyCurve: MatchTypes.EnemyScalingCurve?,
	activeModifiers: MatchTypes.EnemyModifierConfig?,
	boardLayout: MatchTypes.BoardLayoutId?
): MatchState
	local tiles: { [number]: TileState? } = {}
	local resolvedClass: MatchTypes.ClassId = if classId ~= nil
		then classId
		else "Tactician" :: MatchTypes.ClassId
	local resolvedLayout: MatchTypes.BoardLayoutId = if boardLayout ~= nil
		then boardLayout
		else TrackGeometry.getDefaultLayout()
	local classDef = GameConfig.getClassDef(resolvedClass)
	local resolvedCurve: MatchTypes.EnemyScalingCurve = if enemyCurve ~= nil
		then table.clone(enemyCurve)
		else EnemyModifiers.createDefaultCurve()
	local resolvedModifiers: MatchTypes.EnemyModifierConfig = if activeModifiers ~= nil
		then table.clone(activeModifiers)
		else EnemyModifiers.createDefaultModifiers()
	local primaryArchetype: MatchTypes.BossArchetype = GameConfig.CHAPTER_ARCHETYPES[1]
	local secondaryArchetype: MatchTypes.BossArchetype = if EnemyModifiers.getTier(
			resolvedModifiers,
			"MOD_DualTrait"
		) > 0
		then EnemyModifiers.getSecondaryArchetype(primaryArchetype)
		else "None"

	return {
		boardLayout = resolvedLayout,
		status = "Active",
		endReason = "None",
		wave = 0,
		chapter = 1,
		upcomingBossArchetype = primaryArchetype,
		upcomingBossWave = GameConfig.CHAPTER_SIZE,
		secondaryBossArchetype = secondaryArchetype,
		enemyCurve = resolvedCurve,
		activeModifiers = resolvedModifiers,
		activeBossEnemyId = nil,
		bossTimerRemaining = 0,
		bossTimerMax = 0,
		pendingDraft = nil,
		bountyTier = 1,
		bountyCooldownRemaining = 0,
		activeBountyEnemyId = nil,
		bountyTimerRemaining = 0,
		bountyTimerMax = 0,
		completedMissions = {},
		consecutiveCommonSummons = 0,
		avatarClassId = resolvedClass,
		avatarTileIndex = GameConfig.AVATAR_DEFAULT_TILE,
		avatarSkillCooldown = 0,
		avatarSkillCooldownMax = classDef.cooldownSeconds,
		elapsedSeconds = 0,
		nextWaveCountdown = GameConfig.INITIAL_WAVE_PREP_SECONDS,
		pendingWaveSpawns = 0,
		spawnedInWave = 0,
		spawnCooldown = 0,
		nextEnemyId = 1,
		nextZoneId = 1,
		gold = GameConfig.STARTING_GOLD,
		dice = GameConfig.STARTING_DICE,
		diceGeneratorProgress = 0,
		overflowCountdown = 0,
		boardUnitCap = GameConfig.BOARD_UNIT_CAP,
		upgrades = {
			DiceGenerator = 1,
			SummonOdds = 1,
			BaseDamage = 1,
			HighTierDamage = 1,
		},
		tiles = tiles,
		tileAuras = createEmptyTileAuras(),
		tileAuraRecipientCounts = table.create(GameConfig.GRID_SIZE, 0),
		tileSurges = {},
		tileSilences = {},
		tileSlows = {},
		tileCleanseImmunity = {},
		aurasDirty = true,
		trackZones = {},
		enemies = {},
		telemetry = CombatTelemetry.createState(),
	}
end

function MatchLogic.tickDiceGenerator(state: MatchState, dt: number): number
	if state.status ~= "Active" or dt <= 0 then
		return 0
	end
	local rate = GameConfig.getDiceGeneratorRate(state.upgrades.DiceGenerator)
	local nextProgress = state.diceGeneratorProgress + dt * rate
	local gained = math.floor(nextProgress)
	if gained > 0 then
		state.dice += gained
		state.diceGeneratorProgress = nextProgress - gained
	else
		state.diceGeneratorProgress = nextProgress
	end
	return gained
end

function MatchLogic.getTotalBoardUnits(state: MatchReadView): number
	local total = 0
	for i = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[i]
		if tile ~= nil then
			total += tile.count
		end
	end
	return total
end

function MatchLogic.isBoardFull(state: MatchReadView): boolean
	return findEmptyTile(state.tiles) == nil
end

function MatchLogic.hasAnySummonSlot(state: MatchReadView): boolean
	local cap = if state.boardUnitCap > 0 then state.boardUnitCap else GameConfig.BOARD_UNIT_CAP
	if MatchLogic.getTotalBoardUnits(state) >= cap then
		return false
	end
	if not MatchLogic.isBoardFull(state) then
		return true
	end
	for i = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[i]
		if tile ~= nil then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			if
				def.rarity ~= "Champion"
				and UnitCatalog.hasRarityPool(def.rarity)
				and tile.count < def.maxStack
			then
				return true
			end
		end
	end
	return false
end

function MatchLogic.canSummon(state: MatchReadView): boolean
	if state.status ~= "Active" then
		return false
	end
	if state.dice < GameConfig.SUMMON_COST then
		return false
	end
	return MatchLogic.hasAnySummonSlot(state)
end

function MatchLogic.summon(state: MatchState, rng: RngFn?): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if state.dice < GameConfig.SUMMON_COST then
		return fail("InsufficientDice")
	end
	if MatchLogic.getTotalBoardUnits(state) >= state.boardUnitCap then
		return fail("BoardUnitCapReached")
	end
	if not MatchLogic.hasAnySummonSlot(state) then
		return fail("BoardFull")
	end

	local rarity: Rarity = rollRarity(state.upgrades.SummonOdds, rng)
	local unitId: UnitId = rollUnitInRarity(rarity, rng)
	local placedIdx = placeUnitAutoStack(state, unitId)
	if placedIdx == nil then
		return fail("NoSlotForRolledUnit")
	end

	state.dice -= GameConfig.SUMMON_COST
	if rarity == "Common" then
		state.consecutiveCommonSummons += 1
	else
		state.consecutiveCommonSummons = 0
	end
	return succeed(placedIdx, unitId)
end

function MatchLogic.moveOrSwapTile(state: MatchState, fromIdx: number, toIdx: number): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not MatchUtil.isValidTileIndex(fromIdx) or not MatchUtil.isValidTileIndex(toIdx) then
		return fail("InvalidTileIndex")
	end
	if fromIdx == toIdx then
		return fail("SameTile")
	end

	local fromTile = state.tiles[fromIdx]
	if fromTile == nil then
		return fail("SourceTileEmpty")
	end

	local toTile = state.tiles[toIdx]
	if toTile == nil then
		state.tiles[toIdx] = fromTile
		state.tiles[fromIdx] = nil
		return succeed(toIdx, fromTile.unitId)
	end

	local maxStack = GameConfig.getUnitDef(fromTile.unitId).maxStack
	if toTile.unitId == fromTile.unitId and toTile.count < maxStack then
		local space = maxStack - toTile.count
		local transfer = math.min(space, fromTile.count)
		for _ = 1, transfer do
			local movedInst = table.remove(fromTile.units)
			if movedInst ~= nil then
				table.insert(toTile.units, movedInst)
			end
		end
		toTile.count = #toTile.units
		fromTile.count = #fromTile.units
		if fromTile.count <= 0 then
			state.tiles[fromIdx] = nil
		end
		return succeed(toIdx, toTile.unitId)
	end

	state.tiles[toIdx] = fromTile
	state.tiles[fromIdx] = toTile
	return succeed(toIdx, fromTile.unitId)
end

function MatchLogic.canMergeTile(state: MatchReadView, tileIdx: number): boolean
	if state.status ~= "Active" or not MatchUtil.isValidTileIndex(tileIdx) then
		return false
	end
	local tile = state.tiles[tileIdx]
	if tile == nil or tile.count ~= 3 then
		return false
	end
	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	local nextRarity: Rarity? = GameConfig.getNextMergeRarity(def.rarity)
	if nextRarity == nil then
		return false
	end
	return UnitCatalog.hasRarityPool(nextRarity)
end

function MatchLogic.mergeTile(state: MatchState, tileIdx: number, rng: RngFn?): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not MatchUtil.isValidTileIndex(tileIdx) then
		return fail("InvalidTileIndex")
	end
	local tile = state.tiles[tileIdx]
	if tile == nil then
		return fail("TileEmpty")
	end
	if tile.count ~= 3 then
		return fail("RequiresFullStackOf3")
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	local nextRarity: Rarity? = GameConfig.getNextMergeRarity(def.rarity)
	if nextRarity == nil or not UnitCatalog.hasRarityPool(nextRarity) then
		return fail("Next rarity not unlocked yet")
	end

	-- Consume all 3 units before auto-stack check
	state.tiles[tileIdx] = nil
	local rolledUnit: UnitId = rollUnitInRarity(nextRarity, rng)

	local stackIdx = findStackableTile(state, rolledUnit)
	if stackIdx ~= nil then
		local existing = state.tiles[stackIdx]
		if existing ~= nil then
			table.insert(existing.units, MatchLogic.createUnitInstance())
			existing.count = #existing.units
			return succeed(stackIdx, rolledUnit)
		end
	end

	state.tiles[tileIdx] = {
		unitId = rolledUnit,
		count = 1,
		units = { MatchLogic.createUnitInstance() },
	}
	return succeed(tileIdx, rolledUnit)
end

local function rollDifferentUnitInRarity(
	rarity: Rarity,
	excludeUnitId: UnitId,
	rng: RngFn?
): UnitId?
	local pool = UnitCatalog.getIdsByRarity(rarity)
	local candidates: { UnitId } = {}
	for _, candidate in ipairs(pool) do
		if candidate ~= excludeUnitId then
			table.insert(candidates, candidate)
		end
	end
	if #candidates == 0 then
		return nil
	end
	local idx =
		math.clamp(math.floor(MatchUtil.sampleRandom01(rng) * #candidates) + 1, 1, #candidates)
	return candidates[idx]
end

function MatchLogic.canPeelRerollTile(state: MatchReadView, tileIdx: number): boolean
	if state.status ~= "Active" or not MatchUtil.isValidTileIndex(tileIdx) then
		return false
	end
	local tile = state.tiles[tileIdx]
	if tile == nil then
		return false
	end
	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	local cost = GameConfig.PEEL_REROLL_COST_BY_RARITY[def.rarity]
	if cost == nil or state.dice < cost then
		return false
	end
	if #UnitCatalog.getIdsByRarity(def.rarity) < 2 then
		return false
	end
	if tile.count >= 2 and MatchLogic.isBoardFull(state) then
		return false
	end
	return true
end

function MatchLogic.peelRerollTile(state: MatchState, tileIdx: number, rng: RngFn?): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not MatchUtil.isValidTileIndex(tileIdx) then
		return fail("InvalidTileIndex")
	end
	local tile = state.tiles[tileIdx]
	if tile == nil then
		return fail("TileEmpty")
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	local cost = GameConfig.PEEL_REROLL_COST_BY_RARITY[def.rarity]
	if cost == nil then
		return fail("CannotRerollRarity")
	end
	if state.dice < cost then
		return fail("InsufficientDice")
	end
	if tile.count >= 2 and MatchLogic.isBoardFull(state) then
		return fail("BoardFullForPeel")
	end

	local nextUnit: UnitId? = rollDifferentUnitInRarity(def.rarity, tile.unitId, rng)
	if nextUnit == nil then
		return fail("NoAlternativeUnit")
	end
	local chosenUnit: UnitId = nextUnit

	state.dice -= cost

	if tile.count == 1 then
		tile.unitId = chosenUnit
		tile.units = { MatchLogic.createUnitInstance() }
		tile.count = 1
		return succeed(tileIdx, chosenUnit)
	end

	table.remove(tile.units)
	tile.count = #tile.units
	local placedIdx = placeUnitAutoStack(state, chosenUnit)
	return succeed(placedIdx, chosenUnit)
end

function MatchLogic.sellTileUnit(state: MatchState, tileIdx: number): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not MatchUtil.isValidTileIndex(tileIdx) then
		return fail("InvalidTileIndex")
	end
	local tile = state.tiles[tileIdx]
	if tile == nil then
		return fail("TileEmpty")
	end

	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	local refund = GameConfig.SELL_REFUND_BY_RARITY[def.rarity]
	state.dice += refund

	table.remove(tile.units)
	tile.count = #tile.units
	if tile.count <= 0 then
		state.tiles[tileIdx] = nil
	end
	return succeed(tileIdx, unitId)
end

function MatchLogic.getUpgradeLevel(state: MatchReadView, track: UpgradeTrack): number?
	if track == "DiceGenerator" then
		return state.upgrades.DiceGenerator
	elseif track == "SummonOdds" then
		return state.upgrades.SummonOdds
	elseif track == "BaseDamage" then
		return state.upgrades.BaseDamage
	elseif track == "HighTierDamage" then
		return state.upgrades.HighTierDamage
	end
	return nil
end

local function setUpgradeLevel(state: MatchState, track: UpgradeTrack, level: number): ()
	if track == "DiceGenerator" then
		state.upgrades.DiceGenerator = level
	elseif track == "SummonOdds" then
		state.upgrades.SummonOdds = level
	elseif track == "BaseDamage" then
		state.upgrades.BaseDamage = level
	elseif track == "HighTierDamage" then
		state.upgrades.HighTierDamage = level
	end
end

function MatchLogic.isUpgradeTrackUnlocked(track: UpgradeTrack): boolean
	if track == "SummonOdds" then
		return UnitCatalog.hasRarityPool("Rare")
			or UnitCatalog.hasRarityPool("Epic")
			or UnitCatalog.hasRarityPool("Legendary")
	elseif track == "HighTierDamage" then
		return UnitCatalog.hasRarityPool("Legendary") or UnitCatalog.hasRarityPool("Champion")
	end
	return true
end

function MatchLogic.canPurchaseUpgrade(state: MatchReadView, track: UpgradeTrack): boolean
	if state.status ~= "Active" then
		return false
	end
	if not MatchLogic.isUpgradeTrackUnlocked(track) then
		return false
	end
	local currentLevel = MatchLogic.getUpgradeLevel(state, track)
	if currentLevel == nil then
		return false
	end
	local cost = GameConfig.getUpgradeCost(track, currentLevel)
	if cost == nil then
		return false
	end
	local currency = GameConfig.UPGRADE_CURRENCY[track]
	if currency == "Gold" then
		return state.gold >= cost
	end
	return state.dice >= cost
end

function MatchLogic.purchaseUpgrade(state: MatchState, track: UpgradeTrack): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not MatchLogic.isUpgradeTrackUnlocked(track) then
		return fail("UpgradeTrackLocked")
	end
	local currentLevel = MatchLogic.getUpgradeLevel(state, track)
	if currentLevel == nil then
		return fail("InvalidUpgradeTrack")
	end
	local cost = GameConfig.getUpgradeCost(track, currentLevel)
	if cost == nil then
		return fail("UpgradeMaxLevel")
	end

	local currency = GameConfig.UPGRADE_CURRENCY[track]
	if currency == "Gold" then
		if state.gold < cost then
			return fail("InsufficientGold")
		end
		state.gold -= cost
	else
		if state.dice < cost then
			return fail("InsufficientDice")
		end
		state.dice -= cost
	end

	setUpgradeLevel(state, track, currentLevel + 1)
	return succeed(nil, nil)
end

return MatchLogic
