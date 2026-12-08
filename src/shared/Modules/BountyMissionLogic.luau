--!strict
-- Pure deterministic Player-Spawned Bounties (non-lethal escalating ladder)
-- and Static In-Match Missions (one-time payouts, zero duplicates).

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

type MatchState = MatchTypes.MatchState
type ActionResult = MatchTypes.ActionResult
type KillEvent = MatchTypes.KillEvent
type EnemyState = MatchTypes.EnemyState

local BountyMissionLogic = {}

local function createZeroDebuffs(): MatchTypes.EnemyDebuffState
	return {
		woundedStacks = 0,
		woundedTimer = 0,
		chillSlow = 0,
		chillStacks = 0,
		chillTimer = 0,
		freezeTimer = 0,
		freezeShatterDamage = 0,
		freezeCritChance = 0,
		freezeCritMult = 1.5,
		acidStacks = 0,
		acidDps = 0,
		acidCritChance = 0,
		acidCritMult = 1.5,
		acidTimer = 0,
		burnDps = 0,
		burnCritChance = 0,
		burnCritMult = 1.5,
		burnTimer = 0,
		stunTimer = 0,
		rootTimer = 0,
		hardCcDrCount = 0,
		rootDrCount = 0,
	}
end

function BountyMissionLogic.getTierConfig(tier: number): GameConfig.BountyTierConfig?
	local idx = math.floor(tier)
	if idx < 1 or idx > #GameConfig.BOUNTY_TIERS then
		return nil
	end
	return GameConfig.BOUNTY_TIERS[idx]
end

function BountyMissionLogic.canTriggerBounty(state: MatchState): boolean
	if state.status ~= "Active" then
		return false
	end
	if state.activeBountyEnemyId ~= nil then
		return false
	end
	if state.bountyCooldownRemaining > 0 then
		return false
	end
	return BountyMissionLogic.getTierConfig(state.bountyTier) ~= nil
end

function BountyMissionLogic.triggerBounty(state: MatchState): ActionResult
	if state.status ~= "Active" then
		return { ok = false, reason = "MatchNotActive" }
	end
	if state.activeBountyEnemyId ~= nil then
		return { ok = false, reason = "BountyAlreadyActive" }
	end
	if state.bountyCooldownRemaining > 0 then
		return { ok = false, reason = "BountyOnCooldown" }
	end
	local tierCfg = BountyMissionLogic.getTierConfig(state.bountyTier)
	if tierCfg == nil then
		return { ok = false, reason = "MaxBountyTierReached" }
	end

	local enemy: EnemyState = {
		id = state.nextEnemyId,
		hp = tierCfg.hp,
		maxHp = tierCfg.hp,
		shield = tierCfg.shield,
		maxShield = tierCfg.shield,
		baseSpeed = GameConfig.ENEMY_BASE_SPEED * 0.95,
		totalDistanceTraveled = 0,
		killGold = 0,
		isBoss = true,
		isMiniBoss = false,
		isChapterBoss = false,
		isBounty = true,
		bossArchetype = "None",
		disruptorCooldown = 0,
		specialization = if tierCfg.shield > 0 then "Shielded" else "Basic",
		debuffs = createZeroDebuffs(),
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)

	state.activeBountyEnemyId = enemy.id
	state.bountyTimerRemaining = tierCfg.timerSeconds
	state.bountyTimerMax = tierCfg.timerSeconds
	state.bountyCooldownRemaining = tierCfg.cooldownSeconds

	return { ok = true }
end

function BountyMissionLogic.stepBounty(state: MatchState, dt: number, kills: { KillEvent }): ()
	if state.status ~= "Active" or dt <= 0 then
		return
	end

	local activeId = state.activeBountyEnemyId
	if activeId ~= nil then
		-- Check if Bounty enemy was killed this step
		local killed = false
		for i = 1, #kills do
			if kills[i].enemyId == activeId then
				killed = true
				break
			end
		end

		if killed then
			local tierCfg = BountyMissionLogic.getTierConfig(state.bountyTier)
			if tierCfg ~= nil then
				state.gold += tierCfg.goldReward
				state.dice += tierCfg.diceReward
			end
			state.activeBountyEnemyId = nil
			state.bountyTimerRemaining = 0
			state.bountyTimerMax = 0
			state.bountyTier = math.min(#GameConfig.BOUNTY_TIERS, state.bountyTier + 1)
			return
		end

		-- Tick non-lethal timer
		state.bountyTimerRemaining -= dt
		if state.bountyTimerRemaining <= 0 then
			state.activeBountyEnemyId = nil
			state.bountyTimerRemaining = 0
			state.bountyTimerMax = 0
			-- Remove expired Bounty target cleanly without payout or tier change
			for i = #state.enemies, 1, -1 do
				if state.enemies[i].id == activeId then
					table.remove(state.enemies, i)
					break
				end
			end
		end
	elseif state.bountyCooldownRemaining > 0 then
		state.bountyCooldownRemaining = math.max(0, state.bountyCooldownRemaining - dt)
	end
end

function BountyMissionLogic.evaluateMissions(state: MatchState): { string }
	local newlyCompleted: { string } = {}
	if state.status ~= "Active" then
		return newlyCompleted
	end

	local uniqueCommons: { [string]: boolean } = {}
	local uniqueCommonCount = 0
	local tripleCount = 0

	for i = 1, GameConfig.GRID_SIZE do
		local tile = state.tiles[i]
		if tile ~= nil and tile.count > 0 then
			local def = GameConfig.getUnitDef(tile.unitId)
			if def.rarity == "Common" and not uniqueCommons[tile.unitId] then
				uniqueCommons[tile.unitId] = true
				uniqueCommonCount += 1
			end
			if tile.count >= 3 then
				tripleCount += 1
			end
		end
	end

	local totalCommons = #UnitCatalog.getIdsByRarity("Common")
	for i = 1, #GameConfig.IN_MATCH_MISSIONS do
		local m = GameConfig.IN_MATCH_MISSIONS[i]
		if not state.completedMissions[m.id] then
			local met = false
			if m.id == "collect_all_commons" then
				met = totalCommons > 0 and uniqueCommonCount >= totalCommons
			elseif m.id == "triple_stack" then
				met = tripleCount >= 1
			elseif m.id == "two_triples" then
				met = tripleCount >= 2
			elseif m.id == "bad_luck_pity" then
				met = state.consecutiveCommonSummons >= 6
			end

			if met then
				state.completedMissions[m.id] = true
				state.gold += m.goldReward
				state.dice += m.diceReward
				table.insert(newlyCompleted, m.id)
			end
		end
	end

	return newlyCompleted
end

function BountyMissionLogic.computeCompletedMissionMask(state: MatchState): number
	local mask = 0
	for i = 1, #GameConfig.IN_MATCH_MISSIONS do
		local m = GameConfig.IN_MATCH_MISSIONS[i]
		if state.completedMissions[m.id] then
			mask += m.bit
		end
	end
	return mask
end

return table.freeze(BountyMissionLogic)
