--!strict
-- Pure internal target selection, 5-shape target resolution, and aura-scope geometry along the shared track.

local GameConfig = require("../GameConfig")
local MatchUtil = require("../MatchInternal/MatchUtil")
local MatchTypes = require("../MatchTypes")
local TrackGeometry = require("../TrackGeometry")

type AttackShape = MatchTypes.AttackShape
type AuraScope = MatchTypes.AuraScope
type EnemyState = MatchTypes.EnemyState
type TargetingMode = MatchTypes.TargetingMode
type UnitAuraConfig = MatchTypes.UnitAuraConfig
type UnitDefinition = MatchTypes.UnitDefinition

export type ShapeOverrides = {
	shape: AttackShape?,
	lineLength: number?,
	lineWidth: number?,
	chainTargets: number?,
	chainRadius: number?,
	multiTargetCount: number?,
}

local TargetingShapes = {}

local scratchVisited: { [number]: boolean } = {}

function TargetingShapes.resolveAuraScope(cfg: UnitAuraConfig, level: number): AuraScope
	if level >= 12 and cfg.lv12Scope ~= nil then
		return cfg.lv12Scope
	end
	if level >= 6 and cfg.lv6Scope ~= nil then
		return cfg.lv6Scope
	end
	if cfg.scope ~= nil then
		return cfg.scope
	end
	return "Adjacent"
end

function TargetingShapes.isTileInAuraScope(
	srcIdx: number,
	dstIdx: number,
	scope: AuraScope,
	radiusTiles: number,
	defRange: number,
	boardLayout: MatchTypes.BoardLayoutId?
): boolean
	if scope == "OwnBoard" then
		return true
	end
	if scope == "InRange" then
		local sx, sz = TrackGeometry.getTileXZ("Active", srcIdx, boardLayout)
		local dx, dz = TrackGeometry.getTileXZ("Active", dstIdx, boardLayout)
		local maxStuds = math.min(defRange, GameConfig.AURA_IN_RANGE_MAX_STUDS)
		local ddx = sx - dx
		local ddz = sz - dz
		return (ddx * ddx + ddz * ddz) <= (maxStuds * maxStuds)
	end
	local c1, r1 = MatchUtil.getTileColRow(srcIdx)
	local c2, r2 = MatchUtil.getTileColRow(dstIdx)
	local cheb = math.max(math.abs(c1 - c2), math.abs(r1 - r2))
	if scope == "Radius2" then
		return cheb <= 2
	end
	return cheb <= radiusTiles
end

function TargetingShapes.selectPrimaryTarget(
	enemies: { EnemyState },
	enemyX: { number },
	enemyZ: { number },
	tileX: number,
	tileZ: number,
	rangeSq: number,
	targeting: TargetingMode,
	preferShielded: boolean?
): number?
	local enemyCount = #enemies
	local bestIdx: number? = nil

	if targeting == "First" then
		local bestDist = -1
		for eIdx = 1, enemyCount do
			local enemy = enemies[eIdx]
			if enemy.hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					if enemy.totalDistanceTraveled > bestDist then
						bestDist = enemy.totalDistanceTraveled
						bestIdx = eIdx
					end
				end
			end
		end
		return bestIdx
	end

	if targeting == "BossPriority" then
		if preferShielded == true then
			local bestScore = -1
			local bestDist = -1
			for eIdx = 1, enemyCount do
				local enemy = enemies[eIdx]
				if enemy.hp > 0 then
					local dx = enemyX[eIdx] - tileX
					local dz = enemyZ[eIdx] - tileZ
					if (dx * dx + dz * dz) <= rangeSq then
						local tier = 0
						if enemy.isBoss and enemy.shield > 0 then
							tier = 5
						elseif enemy.isBoss then
							tier = 4
						elseif enemy.isElite == true and enemy.shield > 0 then
							tier = 3
						elseif enemy.isElite == true then
							tier = 2
						elseif enemy.shield > 0 then
							tier = 1
						end
						local score = tier * 1e12 + enemy.hp + enemy.shield
						if
							score > bestScore
							or (score == bestScore and enemy.totalDistanceTraveled > bestDist)
						then
							bestScore = score
							bestDist = enemy.totalDistanceTraveled
							bestIdx = eIdx
						end
					end
				end
			end
			return bestIdx
		end

		local bestBossIdx: number? = nil
		local bestBossDist = -1
		local bestStrongIdx: number? = nil
		local bestStrongPool = -1
		local bestStrongDist = -1

		for eIdx = 1, enemyCount do
			local enemy = enemies[eIdx]
			if enemy.hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					if enemy.isBoss then
						if enemy.totalDistanceTraveled > bestBossDist then
							bestBossDist = enemy.totalDistanceTraveled
							bestBossIdx = eIdx
						end
					end
					local effectivePool = enemy.hp + enemy.shield
					if
						effectivePool > bestStrongPool
						or (
							effectivePool == bestStrongPool
							and enemy.totalDistanceTraveled > bestStrongDist
						)
					then
						bestStrongPool = effectivePool
						bestStrongDist = enemy.totalDistanceTraveled
						bestStrongIdx = eIdx
					end
				end
			end
		end

		return if bestBossIdx ~= nil then bestBossIdx else bestStrongIdx
	end

	-- Strongest
	local bestPool = -1
	local bestDist = -1
	for eIdx = 1, enemyCount do
		local enemy = enemies[eIdx]
		if enemy.hp > 0 then
			local dx = enemyX[eIdx] - tileX
			local dz = enemyZ[eIdx] - tileZ
			if (dx * dx + dz * dz) <= rangeSq then
				local effectivePool = enemy.hp + enemy.shield
				if
					effectivePool > bestPool
					or (effectivePool == bestPool and enemy.totalDistanceTraveled > bestDist)
				then
					bestPool = effectivePool
					bestDist = enemy.totalDistanceTraveled
					bestIdx = eIdx
				end
			end
		end
	end
	return bestIdx
end

function TargetingShapes.selectTargetsForShape(
	enemies: { EnemyState },
	enemyX: { number },
	enemyZ: { number },
	tileX: number,
	tileZ: number,
	primaryIdx: number,
	def: UnitDefinition,
	effectiveRangeOverride: number?,
	outTargets: { number }?,
	shapeOverrides: ShapeOverrides?
): { number }
	local hits: { number }
	if outTargets ~= nil then
		table.clear(outTargets)
		hits = outTargets
	else
		hits = {}
	end

	local enemyCount = #enemies
	if primaryIdx < 1 or primaryIdx > enemyCount or enemies[primaryIdx].hp <= 0 then
		return hits
	end

	local effectiveRange = if effectiveRangeOverride ~= nil
		then effectiveRangeOverride
		else def.range
	local shape: AttackShape = if shapeOverrides ~= nil and shapeOverrides.shape ~= nil
		then shapeOverrides.shape
		else def.shape

	if shape == "Single" then
		table.insert(hits, primaryIdx)
		return hits
	end

	if shape == "Splash" then
		local cx = enemyX[primaryIdx]
		local cz = enemyZ[primaryIdx]
		local radius = def.splashRadius
		local radiusSq = radius * radius
		for eIdx = 1, enemyCount do
			if enemies[eIdx].hp > 0 then
				local dx = enemyX[eIdx] - cx
				local dz = enemyZ[eIdx] - cz
				if (dx * dx + dz * dz) <= radiusSq then
					table.insert(hits, eIdx)
				end
			end
		end
		return hits
	end

	if shape == "Line" then
		local dxLine = enemyX[primaryIdx] - tileX
		local dzLine = enemyZ[primaryIdx] - tileZ
		local len = math.sqrt(dxLine * dxLine + dzLine * dzLine)
		table.insert(hits, primaryIdx)
		if len < 1e-5 then
			return hits
		end
		local dirX = dxLine / len
		local dirZ = dzLine / len
		local maxLen = if shapeOverrides ~= nil and shapeOverrides.lineLength ~= nil
			then math.max(shapeOverrides.lineLength, len)
			else math.max(effectiveRange, len)
		local lineWidth = if shapeOverrides ~= nil and shapeOverrides.lineWidth ~= nil
			then shapeOverrides.lineWidth
			elseif def.lineWidth ~= nil then def.lineWidth
			else GameConfig.DEFAULT_LINE_WIDTH
		local halfWidth = lineWidth * 0.5

		for eIdx = 1, enemyCount do
			if eIdx ~= primaryIdx and enemies[eIdx].hp > 0 then
				local rx = enemyX[eIdx] - tileX
				local rz = enemyZ[eIdx] - tileZ
				local proj = rx * dirX + rz * dirZ
				if proj >= 0 and proj <= maxLen then
					local perp = math.abs(rx * dirZ - rz * dirX)
					if perp <= halfWidth then
						table.insert(hits, eIdx)
					end
				end
			end
		end
		return hits
	end

	if shape == "Chain" then
		local maxTargets = if shapeOverrides ~= nil and shapeOverrides.chainTargets ~= nil
			then shapeOverrides.chainTargets
			elseif def.chainTargets ~= nil then def.chainTargets
			else GameConfig.DEFAULT_CHAIN_TARGETS
		local chainRadius = if shapeOverrides ~= nil and shapeOverrides.chainRadius ~= nil
			then shapeOverrides.chainRadius
			elseif def.chainRadius ~= nil then def.chainRadius
			else GameConfig.DEFAULT_CHAIN_RADIUS
		local chainRadiusSq = chainRadius * chainRadius

		table.clear(scratchVisited)
		table.insert(hits, primaryIdx)
		scratchVisited[primaryIdx] = true
		local curIdx = primaryIdx

		while #hits < maxTargets do
			local cx = enemyX[curIdx]
			local cz = enemyZ[curIdx]
			local bestNext: number? = nil
			local bestDistSq = math.huge
			local bestProgress = -1

			for eIdx = 1, enemyCount do
				if not scratchVisited[eIdx] and enemies[eIdx].hp > 0 then
					local dx = enemyX[eIdx] - cx
					local dz = enemyZ[eIdx] - cz
					local dSq = dx * dx + dz * dz
					if dSq <= chainRadiusSq then
						local prog = enemies[eIdx].totalDistanceTraveled
						if
							dSq < bestDistSq - 1e-4
							or (math.abs(dSq - bestDistSq) <= 1e-4 and prog > bestProgress)
						then
							bestDistSq = dSq
							bestProgress = prog
							bestNext = eIdx
						end
					end
				end
			end

			if bestNext == nil then
				break
			end
			scratchVisited[bestNext] = true
			table.insert(hits, bestNext)
			curIdx = bestNext
		end
		return hits
	end

	-- MultiTarget: pick up to multiTargetCount distinct in-range enemies ordered by targeting priority
	local maxCount = if shapeOverrides ~= nil and shapeOverrides.multiTargetCount ~= nil
		then shapeOverrides.multiTargetCount
		elseif def.multiTargetCount ~= nil then def.multiTargetCount
		else GameConfig.DEFAULT_MULTI_TARGET_COUNT
	local rangeSq = effectiveRange * effectiveRange
	table.clear(scratchVisited)
	table.insert(hits, primaryIdx)
	scratchVisited[primaryIdx] = true

	while #hits < maxCount do
		local bestIdx: number? = nil
		local bestScore = -1
		local bestProgress = -1
		for eIdx = 1, enemyCount do
			if not scratchVisited[eIdx] and enemies[eIdx].hp > 0 then
				local dx = enemyX[eIdx] - tileX
				local dz = enemyZ[eIdx] - tileZ
				if (dx * dx + dz * dz) <= rangeSq then
					local e = enemies[eIdx]
					local score: number
					if def.targeting == "First" then
						score = e.totalDistanceTraveled
					elseif def.targeting == "BossPriority" then
						if def.preferShielded == true then
							local tier = if e.isBoss and e.shield > 0
								then 5
								elseif e.isBoss then 4
								elseif e.isElite == true and e.shield > 0 then 3
								elseif e.isElite == true then 2
								elseif e.shield > 0 then 1
								else 0
							score = tier * 1e12 + e.hp + e.shield
						else
							score = (if e.isBoss then 1e12 else 0) + e.hp + e.shield
						end
					else
						score = e.hp + e.shield
					end
					if
						score > bestScore
						or (score == bestScore and e.totalDistanceTraveled > bestProgress)
					then
						bestScore = score
						bestProgress = e.totalDistanceTraveled
						bestIdx = eIdx
					end
				end
			end
		end
		if bestIdx == nil then
			break
		end
		scratchVisited[bestIdx] = true
		table.insert(hits, bestIdx)
	end
	return hits
end

return table.freeze(TargetingShapes)
