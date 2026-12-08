--!strict
-- Pure, Roblox-independent board, economy, and upgrade simulation for Roll & Merge TD.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type Rarity = MatchTypes.Rarity
type UnitId = MatchTypes.UnitId
type UpgradeTrack = MatchTypes.UpgradeTrack
type TileState = MatchTypes.TileState
type MatchReadView = MatchTypes.MatchReadView
type MatchState = MatchTypes.MatchState
type ActionResult = MatchTypes.ActionResult
type RngFn = MatchTypes.RngFn

local MatchLogic = {}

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

local function sampleRandom01(rng: RngFn?): number
	local value = if rng ~= nil then rng() else math.random()
	if value < 0 then
		return 0
	end
	if value >= 1 then
		return 0.999999999
	end
	return value
end

local function rollRarity(summonOddsLevel: number, rng: RngFn?): Rarity
	local weights = GameConfig.getSummonWeights(summonOddsLevel)
	local total = weights.Common + weights.Rare + weights.Epic + weights.Legendary
	local roll = sampleRandom01(rng) * total
	if roll < weights.Common then
		return "Common"
	end
	roll -= weights.Common
	if roll < weights.Rare then
		return "Rare"
	end
	roll -= weights.Rare
	if roll < weights.Epic then
		return "Epic"
	end
	return "Legendary"
end

local function rollUnitInRarity(rarity: Rarity, rng: RngFn?): UnitId
	local pool = GameConfig.UNITS_BY_RARITY[rarity]
	local idx = math.clamp(math.floor(sampleRandom01(rng) * #pool) + 1, 1, #pool)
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

local function findEmptyTile(tiles: { [number]: TileState? }): number?
	for i = 1, GameConfig.GRID_SIZE do
		if tiles[i] == nil then
			return i
		end
	end
	return nil
end

local function placeUnitAutoStack(state: MatchState, unitId: UnitId): number?
	local stackIdx = findStackableTile(state, unitId)
	if stackIdx ~= nil then
		local existing = state.tiles[stackIdx]
		if existing ~= nil then
			existing.count += 1
			return stackIdx
		end
	end
	local emptyIdx = findEmptyTile(state.tiles)
	if emptyIdx ~= nil then
		state.tiles[emptyIdx] = {
			unitId = unitId,
			count = 1,
			attackCooldown = 0,
		}
		return emptyIdx
	end
	return nil
end

function MatchLogic.createInitialState(): MatchState
	local tiles: { [number]: TileState? } = {}
	return {
		status = "Active",
		endReason = "None",
		wave = 0,
		elapsedSeconds = 0,
		nextWaveCountdown = GameConfig.INITIAL_WAVE_PREP_SECONDS,
		overflowCountdown = 0,
		pendingWaveSpawns = 0,
		spawnCooldown = 0,
		nextEnemyId = 1,
		gold = GameConfig.STARTING_GOLD,
		dice = GameConfig.STARTING_DICE,
		diceGeneratorProgress = 0,
		boardUnitCap = GameConfig.BOARD_UNIT_CAP,
		upgrades = {
			DiceGenerator = 1,
			SummonOdds = 1,
			BaseDamage = 1,
			HighTierDamage = 1,
		},
		tiles = tiles,
		enemies = {},
	}
end

function MatchLogic.resetMatchState(): MatchState
	return MatchLogic.createInitialState()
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
		if tile ~= nil and tile.count > 0 then
			total += tile.count
		end
	end
	return total
end

function MatchLogic.hasBoardUnitCapSpace(state: MatchReadView): boolean
	return MatchLogic.getTotalBoardUnits(state) < state.boardUnitCap
end

function MatchLogic.isBoardFull(state: MatchReadView): boolean
	return findEmptyTile(state.tiles) == nil
end

function MatchLogic.hasAnySummonSlot(state: MatchReadView): boolean
	if not MatchLogic.isBoardFull(state) then
		return true
	end
	for i = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[i]
		if tile ~= nil then
			local unitId: UnitId = tile.unitId
			local def = GameConfig.getUnitDef(unitId)
			if def.rarity ~= "Champion" and tile.count < def.maxStack then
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
	if not MatchLogic.hasBoardUnitCapSpace(state) then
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
	if not MatchLogic.hasBoardUnitCapSpace(state) then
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
	return succeed(placedIdx, unitId)
end

local function isValidTileIndex(tileIdx: number): boolean
	return tileIdx >= 1 and tileIdx <= GameConfig.GRID_SIZE and math.floor(tileIdx) == tileIdx
end

function MatchLogic.moveOrSwapTile(state: MatchState, fromIdx: number, toIdx: number): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not isValidTileIndex(fromIdx) or not isValidTileIndex(toIdx) then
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
		toTile.count += transfer
		fromTile.count -= transfer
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
	if state.status ~= "Active" or not isValidTileIndex(tileIdx) then
		return false
	end
	local tile = state.tiles[tileIdx]
	if tile == nil or tile.count ~= 3 then
		return false
	end
	local unitId: UnitId = tile.unitId
	local def = GameConfig.getUnitDef(unitId)
	return GameConfig.getNextMergeRarity(def.rarity) ~= nil
end

function MatchLogic.mergeTile(state: MatchState, tileIdx: number, rng: RngFn?): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not isValidTileIndex(tileIdx) then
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
	local nextRarity: Rarity? = GameConfig.NEXT_MERGE_RARITY[def.rarity]
	if nextRarity == nil then
		return fail("CannotMergeRarity")
	end

	-- Consume all 3 units before auto-stack check
	state.tiles[tileIdx] = nil
	local rolledUnit: UnitId = rollUnitInRarity(nextRarity, rng)

	local stackIdx = findStackableTile(state, rolledUnit)
	if stackIdx ~= nil then
		local existing = state.tiles[stackIdx]
		if existing ~= nil then
			existing.count += 1
			return succeed(stackIdx, rolledUnit)
		end
	end

	state.tiles[tileIdx] = {
		unitId = rolledUnit,
		count = 1,
		attackCooldown = 0,
	}
	return succeed(tileIdx, rolledUnit)
end

local function rollDifferentUnitInRarity(
	rarity: Rarity,
	excludeUnitId: UnitId,
	rng: RngFn?
): UnitId?
	local pool = GameConfig.UNITS_BY_RARITY[rarity]
	local candidates: { UnitId } = {}
	for _, candidate in ipairs(pool) do
		if candidate ~= excludeUnitId then
			table.insert(candidates, candidate)
		end
	end
	if #candidates == 0 then
		return nil
	end
	local idx = math.clamp(math.floor(sampleRandom01(rng) * #candidates) + 1, 1, #candidates)
	return candidates[idx]
end

function MatchLogic.canPeelRerollTile(state: MatchReadView, tileIdx: number): boolean
	if state.status ~= "Active" or not isValidTileIndex(tileIdx) then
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
	if tile.count >= 2 and MatchLogic.isBoardFull(state) then
		return false
	end
	return true
end

function MatchLogic.peelRerollTile(state: MatchState, tileIdx: number, rng: RngFn?): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not isValidTileIndex(tileIdx) then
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
		tile.attackCooldown = 0
		return succeed(tileIdx, chosenUnit)
	end

	tile.count -= 1
	local placedIdx = placeUnitAutoStack(state, chosenUnit)
	return succeed(placedIdx, chosenUnit)
end

function MatchLogic.sellTileUnit(state: MatchState, tileIdx: number): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end
	if not isValidTileIndex(tileIdx) then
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

	tile.count -= 1
	if tile.count <= 0 then
		state.tiles[tileIdx] = nil
	end
	return succeed(tileIdx, unitId)
end

local function findUnitTile(tiles: { [number]: TileState? }, targetUnitId: UnitId): number?
	for i = 1, GameConfig.GRID_SIZE do
		local tile = tiles[i]
		if tile ~= nil and tile.unitId == targetUnitId and tile.count >= 1 then
			return i
		end
	end
	return nil
end

function MatchLogic.getChampionRecipeStatus(state: MatchReadView): { [UnitId]: boolean }
	local present: { [UnitId]: boolean } = {}
	local recipe = GameConfig.getChampionRecipe()
	for i = 1, #recipe do
		local ingredient: UnitId = recipe[i]
		present[ingredient] = findUnitTile(state.tiles, ingredient) ~= nil
	end
	return present
end

function MatchLogic.canCraftChampion(state: MatchReadView): boolean
	if state.status ~= "Active" then
		return false
	end
	local recipe = GameConfig.getChampionRecipe()
	for i = 1, #recipe do
		local ingredient: UnitId = recipe[i]
		if findUnitTile(state.tiles, ingredient) == nil then
			return false
		end
	end
	return true
end

function MatchLogic.craftChampion(state: MatchState): ActionResult
	if state.status ~= "Active" then
		return fail("MatchNotActive")
	end

	local recipe = GameConfig.getChampionRecipe()
	local ingredientTiles: { number } = table.create(#recipe) :: { number }
	for i = 1, #recipe do
		local ingredient: UnitId = recipe[i]
		local foundIdx = findUnitTile(state.tiles, ingredient)
		if foundIdx == nil then
			return fail("MissingRecipeIngredients")
		end
		ingredientTiles[i] = foundIdx
	end

	-- Recipe[1] is LegendaryA: ChampionX replaces that tile while other ingredients peel 1 copy
	local spawnTileIdx = ingredientTiles[1]
	for i = 2, #ingredientTiles do
		local idx = ingredientTiles[i]
		local tile = state.tiles[idx]
		if tile ~= nil then
			tile.count -= 1
			if tile.count <= 0 then
				state.tiles[idx] = nil
			end
		end
	end

	local championUnit: UnitId = GameConfig.getChampionResultUnit()
	state.tiles[spawnTileIdx] = {
		unitId = championUnit,
		count = 1,
		attackCooldown = 0,
	}
	return succeed(spawnTileIdx, championUnit)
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

function MatchLogic.canPurchaseUpgrade(state: MatchReadView, track: UpgradeTrack): boolean
	if state.status ~= "Active" then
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
