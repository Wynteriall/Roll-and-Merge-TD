--!strict
-- Pure internal debuff simulation, tile surge/silence ticking, track zone ticking,
-- Energy Drain / Tile Silence, and Disruptor boss periodic silencing.

local GameConfig = require("../GameConfig")
local DebuffRules = require("../MatchInternal/DebuffRules")
local MatchUtil = require("../MatchInternal/MatchUtil")
local MatchTypes = require("../MatchTypes")
local TrackGeometry = require("../TrackGeometry")
local DamageResolver = require("./DamageResolver")

type CombatStepResult = MatchTypes.CombatStepResult
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn

local DebuffEngine = {}

local scratchPreX: { number } = {}
local scratchPreZ: { number } = {}
local scratchEnergyTiles: { number } = {}
local scratchDotReq: DamageResolver.DotDamageRequest? = nil
local scratchShatterReq: DamageResolver.FreezeShatterRequest? = nil

DebuffEngine.computeDebuffMask = DebuffRules.computeDebuffMask
DebuffEngine.applyWounded = DebuffRules.applyWounded
DebuffEngine.applyAcid = DebuffRules.applyAcid
DebuffEngine.applyBurn = DebuffRules.applyBurn
DebuffEngine.applyChill = DebuffRules.applyChill
DebuffEngine.applyStun = DebuffRules.applyStun
DebuffEngine.applyRoot = DebuffRules.applyRoot

function DebuffEngine.applyEnergyDrain(
	state: MatchState,
	tileIndex: number,
	amount: number
): boolean
	if amount <= 0 then
		return false
	end
	local tile = state.tiles[tileIndex]
	if tile == nil or tile.count <= 0 then
		return false
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	if def.energyCost <= 0 then
		return false
	end
	for i = 1, tile.count do
		local unitInst = tile.units[i]
		if unitInst ~= nil then
			unitInst.energy = math.max(0, unitInst.energy - amount)
		end
	end
	return true
end

function DebuffEngine.applyTileSilence(
	state: MatchState,
	tileIndex: number,
	duration: number
): boolean
	if duration <= 0 then
		return false
	end
	local tile = state.tiles[tileIndex]
	if tile == nil or tile.count <= 0 then
		return false
	end
	local def = GameConfig.getUnitDef(tile.unitId)
	if def.energyCost <= 0 then
		return false
	end
	local existing = state.tileSilences[tileIndex] or 0
	state.tileSilences[tileIndex] = math.max(existing, duration)
	return true
end

function DebuffEngine.spawnFrostPocketZone(
	state: MatchState,
	x: number,
	z: number,
	radius: number,
	duration: number,
	slowPercent: number,
	slowDuration: number
): ()
	table.insert(state.trackZones, {
		id = state.nextZoneId,
		kind = "FrostPocket",
		x = x,
		z = z,
		radius = radius,
		remaining = duration,
		slowPercent = slowPercent,
		slowDuration = slowDuration,
	})
	state.nextZoneId += 1
end

function DebuffEngine.tickTileTimers(state: MatchState, dt: number): ()
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local surge = state.tileSurges[tileIdx]
		if surge ~= nil then
			surge.remaining -= dt
			if surge.energyRechargeRemaining ~= nil then
				surge.energyRechargeRemaining -= dt
				if surge.energyRechargeRemaining <= 0 then
					surge.energyRechargeRemaining = nil
					surge.energyRechargeBonus = nil
				end
			end
			if surge.remaining <= 0 then
				state.tileSurges[tileIdx] = nil
			end
		end
		local silence = state.tileSilences[tileIdx]
		if silence ~= nil then
			silence -= dt
			if silence <= 0 then
				state.tileSilences[tileIdx] = nil
			else
				state.tileSilences[tileIdx] = silence
			end
		end
	end
end

function DebuffEngine.tickTrackZones(state: MatchState, dt: number): ()
	local zones = state.trackZones
	local count = #zones
	if count == 0 then
		return
	end
	local writeIdx = 1
	for readIdx = 1, count do
		local zone = zones[readIdx]
		zone.remaining -= dt
		if zone.remaining > 0 then
			if writeIdx ~= readIdx then
				zones[writeIdx] = zone
			end
			writeIdx += 1
		end
	end
	for clearIdx = writeIdx, count do
		zones[clearIdx] = nil
	end
end

function DebuffEngine.tickEnemies(
	state: MatchState,
	dt: number,
	result: CombatStepResult,
	rng: RngFn?
): ()
	local enemies = state.enemies
	local preCount = #enemies
	if preCount == 0 then
		return
	end

	local zoneCount = #state.trackZones
	local needPrePositions = zoneCount > 0
	if not needPrePositions then
		for i = 1, preCount do
			local enemy = enemies[i]
			if enemy.hp > 0 then
				local debuffs = enemy.debuffs
				if
					(debuffs.acidTimer > 0 and debuffs.acidDps > 0)
					or (debuffs.burnTimer > 0 and debuffs.burnDps > 0)
					or debuffs.freezeTimer > 0
				then
					needPrePositions = true
					break
				end
			end
		end
	end

	local preEnemyX: { number }? = nil
	local preEnemyZ: { number }? = nil
	local prePosCount = 0
	if needPrePositions then
		for i = 1, preCount do
			local x, z = TrackGeometry.sampleTrackXZ(enemies[i].totalDistanceTraveled)
			scratchPreX[i] = x
			scratchPreZ[i] = z
		end
		preEnemyX = scratchPreX
		preEnemyZ = scratchPreZ
		prePosCount = preCount
	end

	for i = 1, preCount do
		local enemy = enemies[i]
		if enemy.hp > 0 then
			local debuffs = enemy.debuffs

			-- Tick Acid Elemental DoT before timer decrement
			if debuffs.acidTimer > 0 and debuffs.acidDps > 0 and enemy.hp > 0 then
				local acidDt = math.min(dt, debuffs.acidTimer)
				local dotReq: DamageResolver.DotDamageRequest
				local existingDot = scratchDotReq
				if existingDot == nil then
					dotReq = {
						state = state,
						enemy = enemy,
						rawDamage = debuffs.acidDps * acidDt,
						critChance = debuffs.acidCritChance,
						critMult = debuffs.acidCritMult,
						result = result,
						rng = rng,
						enemyX = preEnemyX,
						enemyZ = preEnemyZ,
						enemyPosCount = prePosCount,
						enemyIdx = i,
					}
					scratchDotReq = dotReq
				else
					dotReq = existingDot
					dotReq.state = state
					dotReq.enemy = enemy
					dotReq.rawDamage = debuffs.acidDps * acidDt
					dotReq.critChance = debuffs.acidCritChance
					dotReq.critMult = debuffs.acidCritMult
					dotReq.result = result
					dotReq.rng = rng
					dotReq.enemyX = preEnemyX
					dotReq.enemyZ = preEnemyZ
					dotReq.enemyPosCount = prePosCount
					dotReq.enemyIdx = i
				end
				DamageResolver.applyDotDamage(dotReq)
			end

			-- Tick Burn Elemental DoT before timer decrement
			if debuffs.burnTimer > 0 and debuffs.burnDps > 0 and enemy.hp > 0 then
				local burnDt = math.min(dt, debuffs.burnTimer)
				local dotReq: DamageResolver.DotDamageRequest
				local existingDot = scratchDotReq
				if existingDot == nil then
					dotReq = {
						state = state,
						enemy = enemy,
						rawDamage = debuffs.burnDps * burnDt,
						critChance = debuffs.burnCritChance,
						critMult = debuffs.burnCritMult,
						result = result,
						rng = rng,
						enemyX = preEnemyX,
						enemyZ = preEnemyZ,
						enemyPosCount = prePosCount,
						enemyIdx = i,
					}
					scratchDotReq = dotReq
				else
					dotReq = existingDot
					dotReq.state = state
					dotReq.enemy = enemy
					dotReq.rawDamage = debuffs.burnDps * burnDt
					dotReq.critChance = debuffs.burnCritChance
					dotReq.critMult = debuffs.burnCritMult
					dotReq.result = result
					dotReq.rng = rng
					dotReq.enemyX = preEnemyX
					dotReq.enemyZ = preEnemyZ
					dotReq.enemyPosCount = prePosCount
					dotReq.enemyIdx = i
				end
				DamageResolver.applyDotDamage(dotReq)
			end

			if enemy.hp > 0 then
				if debuffs.woundedTimer > 0 then
					debuffs.woundedTimer -= dt
					if debuffs.woundedTimer <= 0 then
						debuffs.woundedTimer = 0
						debuffs.woundedStacks = 0
					end
				end

				if debuffs.chillTimer > 0 then
					debuffs.chillTimer -= dt
					if debuffs.chillTimer <= 0 then
						debuffs.chillTimer = 0
						debuffs.chillSlow = 0
						debuffs.chillStacks = 0
					end
				end

				local wasFrozen = debuffs.freezeTimer > 0
				if wasFrozen then
					debuffs.freezeTimer = math.max(0, debuffs.freezeTimer - dt)
					if debuffs.freezeTimer <= 0 then
						local shatterReq: DamageResolver.FreezeShatterRequest
						local existingShatter = scratchShatterReq
						if existingShatter == nil then
							shatterReq = {
								state = state,
								enemy = enemy,
								damageMultiplier = 1.0,
								result = result,
								rng = rng,
								enemyX = preEnemyX,
								enemyZ = preEnemyZ,
								enemyPosCount = prePosCount,
								enemyIdx = i,
							}
							scratchShatterReq = shatterReq
						else
							shatterReq = existingShatter
							shatterReq.state = state
							shatterReq.enemy = enemy
							shatterReq.damageMultiplier = 1.0
							shatterReq.result = result
							shatterReq.rng = rng
							shatterReq.enemyX = preEnemyX
							shatterReq.enemyZ = preEnemyZ
							shatterReq.enemyPosCount = prePosCount
							shatterReq.enemyIdx = i
						end
						DamageResolver.resolveFreezeShatter(shatterReq)
					end
				end

				if debuffs.acidTimer > 0 then
					debuffs.acidTimer -= dt
					if debuffs.acidTimer <= 0 then
						debuffs.acidTimer = 0
						debuffs.acidStacks = 0
						debuffs.acidDps = 0
						debuffs.acidCritChance = 0
					end
				end

				if debuffs.burnTimer > 0 then
					debuffs.burnTimer -= dt
					if debuffs.burnTimer <= 0 then
						debuffs.burnTimer = 0
						debuffs.burnDps = 0
						debuffs.burnCritChance = 0
					end
				end

				if debuffs.stunTimer > 0 then
					debuffs.stunTimer = math.max(0, debuffs.stunTimer - dt)
				end

				if debuffs.rootTimer > 0 then
					debuffs.rootTimer = math.max(0, debuffs.rootTimer - dt)
				end

				if enemy.hp > 0 and zoneCount > 0 and preEnemyX ~= nil and preEnemyZ ~= nil then
					local ex = preEnemyX[i]
					local ez = preEnemyZ[i]
					for zIdx = 1, zoneCount do
						local zone = state.trackZones[zIdx]
						if zone.kind == "FrostPocket" then
							local dx = ex - zone.x
							local dz = ez - zone.z
							if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
								DebuffRules.applyChill(
									enemy,
									zone.slowPercent,
									zone.slowDuration,
									0
								)
							end
						end
					end
				end

				if enemy.hp > 0 then
					local isImmobilized = debuffs.freezeTimer > 0
						or debuffs.stunTimer > 0
						or debuffs.rootTimer > 0
					local effectiveSpeed = if isImmobilized
						then 0
						else enemy.baseSpeed * math.max(0, 1 - debuffs.chillSlow)
					enemy.totalDistanceTraveled += effectiveSpeed * dt

					-- Disruptor Chapter Boss periodically silences an Energy tile unless Stunned/Frozen
					if
						enemy.isChapterBoss
						and enemy.bossArchetype == "Disruptor"
						and debuffs.stunTimer <= 0
						and debuffs.freezeTimer <= 0
					then
						local cd = (
							enemy.disruptorCooldown or GameConfig.DISRUPTOR_SILENCE_INTERVAL
						) - dt
						if cd <= 0 then
							table.clear(scratchEnergyTiles)
							for tIdx = 1, GameConfig.GRID_SIZE do
								local tile = state.tiles[tIdx]
								if tile ~= nil and tile.count > 0 then
									local def = GameConfig.getUnitDef(tile.unitId)
									if def.energyCost > 0 then
										table.insert(scratchEnergyTiles, tIdx)
									end
								end
							end
							if #scratchEnergyTiles > 0 then
								local pick = math.clamp(
									math.floor(MatchUtil.sampleRandom01(rng) * #scratchEnergyTiles)
										+ 1,
									1,
									#scratchEnergyTiles
								)
								DebuffEngine.applyTileSilence(
									state,
									scratchEnergyTiles[pick],
									GameConfig.DISRUPTOR_SILENCE_DURATION
								)
							end
							cd = GameConfig.DISRUPTOR_SILENCE_INTERVAL
						end
						enemy.disruptorCooldown = cd
					end
				end
			end
		end
	end
end

return table.freeze(DebuffEngine)
