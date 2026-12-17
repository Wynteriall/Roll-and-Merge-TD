--!strict
-- Pure internal debuff simulation, tile surge/silence ticking, track zone ticking,
-- Energy Drain / Tile Silence, and Disruptor boss periodic silencing.

local EnemyCatalog = require("../EnemyCatalog")
local EnemyModifiers = require("../EnemyModifiers")
local GameConfig = require("../GameConfig")
local DebuffRules = require("../MatchInternal/DebuffRules")
local MatchUtil = require("../MatchInternal/MatchUtil")
local MatchTypes = require("../MatchTypes")
local TrackGeometry = require("../TrackGeometry")
local DamageResolver = require("./DamageResolver")

type CombatStepResult = MatchTypes.CombatStepResult
type DamageType = MatchTypes.DamageType
type MatchState = MatchTypes.MatchState
type RngFn = MatchTypes.RngFn
type TelemetrySourceId = MatchTypes.TelemetrySourceId
type TrackZoneState = MatchTypes.TrackZoneState

local DebuffEngine = {}

local scratchPreX: { number } = {}
local scratchPreZ: { number } = {}
local scratchEnergyTiles: { number } = {}
local scratchFrontRowTiles: { number } = {}
local scratchFrontRowDistSq: { number } = {}
local scratchDotReq: DamageResolver.DotDamageRequest? = nil
local scratchShatterReq: DamageResolver.FreezeShatterRequest? = nil
local scratchZoneDmgCtx: DamageResolver.DamageContext? = nil

DebuffEngine.computeDebuffMask = DebuffRules.computeDebuffMask
DebuffEngine.isControlled = DebuffRules.isControlled
DebuffEngine.countDistinctDebuffs = DebuffRules.countDistinctDebuffs
DebuffEngine.applyWounded = DebuffRules.applyWounded
DebuffEngine.applyAcid = DebuffRules.applyAcid
DebuffEngine.applyBurn = DebuffRules.applyBurn
DebuffEngine.applyChill = DebuffRules.applyChill
DebuffEngine.applyFreeze = DebuffRules.applyFreeze
DebuffEngine.applyContractMark = DebuffRules.applyContractMark
DebuffEngine.applyShieldRegenBlock = DebuffRules.applyShieldRegenBlock
DebuffEngine.applyStun = DebuffRules.applyStun
DebuffEngine.applyRoot = DebuffRules.applyRoot

local function applyZoneDamage(
	state: MatchState,
	enemy: MatchTypes.EnemyState,
	rawDamage: number,
	damageType: DamageType,
	result: CombatStepResult,
	rng: RngFn?,
	sourceId: TelemetrySourceId?,
	bossDamageMult: number?,
	empShieldMult: number?,
	critChance: number?,
	critMult: number?,
	enemyX: { number }?,
	enemyZ: { number }?,
	enemyPosCount: number,
	enemyIdx: number
): ()
	local ctx = scratchZoneDmgCtx
	if ctx == nil then
		ctx = {
			state = state,
			enemy = enemy,
			rawDamage = rawDamage,
			damageType = damageType,
			result = result,
			rng = rng,
			sourceId = sourceId,
			bossDamageMult = bossDamageMult,
			empShieldMult = empShieldMult,
			critChance = critChance,
			critMult = critMult,
			breaksFreeze = false,
			enemyX = enemyX,
			enemyZ = enemyZ,
			enemyPosCount = enemyPosCount,
			enemyIdx = enemyIdx,
		}
		scratchZoneDmgCtx = ctx
	else
		ctx.state = state
		ctx.enemy = enemy
		ctx.rawDamage = rawDamage
		ctx.damageType = damageType
		ctx.result = result
		ctx.rng = rng
		ctx.sourceId = sourceId
		ctx.bossDamageMult = bossDamageMult
		ctx.empShieldMult = empShieldMult
		ctx.critChance = critChance
		ctx.critMult = critMult
		ctx.breaksFreeze = false
		ctx.enemyX = enemyX
		ctx.enemyZ = enemyZ
		ctx.enemyPosCount = enemyPosCount
		ctx.enemyIdx = enemyIdx
	end
	DamageResolver.applyDamage(ctx :: DamageResolver.DamageContext)
end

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
	if (state.tileCleanseImmunity[tileIndex] or 0) > 0 then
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
	local surge = state.tileSurges[tileIndex]
	if
		surge ~= nil
		and surge.silenceShieldRemaining ~= nil
		and surge.silenceShieldRemaining > 0
	then
		return false
	end
	local existing = state.tileSilences[tileIndex] or 0
	state.tileSilences[tileIndex] = math.max(existing, duration)
	return true
end

function DebuffEngine.spawnTrackZone(state: MatchState, zone: TrackZoneState): ()
	MatchUtil.appendCappedTrackZone(state, zone)
end

function DebuffEngine.applyTileSlow(
	state: MatchState,
	tileIndex: number,
	duration: number,
	slowAmount: number
): boolean
	if duration <= 0 or slowAmount <= 0 then
		return false
	end
	if (state.tileCleanseImmunity[tileIndex] or 0) > 0 then
		return false
	end
	local tile = state.tiles[tileIndex]
	if tile == nil or tile.count <= 0 then
		return false
	end
	local existing = state.tileSlows[tileIndex]
	if existing == nil then
		state.tileSlows[tileIndex] = {
			remaining = duration,
			slowAmount = slowAmount,
		}
	else
		existing.remaining = math.max(existing.remaining, duration)
		existing.slowAmount = math.max(existing.slowAmount, slowAmount)
	end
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
	DebuffEngine.spawnTrackZone(state, {
		id = state.nextZoneId,
		kind = "FrostPocket",
		x = x,
		z = z,
		radius = radius,
		remaining = duration,
		slowPercent = slowPercent,
		slowDuration = slowDuration,
	})
end

function DebuffEngine.tickTileTimers(state: MatchState, dt: number): ()
	for tileIdx = 1, GameConfig.GRID_SIZE do
		local surge = state.tileSurges[tileIdx]
		if surge ~= nil then
			if surge.remaining > 0 then
				surge.remaining -= dt
			end
			if surge.energyRechargeRemaining ~= nil then
				surge.energyRechargeRemaining -= dt
				if surge.energyRechargeRemaining <= 0 then
					surge.energyRechargeRemaining = nil
					surge.energyRechargeBonus = nil
				end
			end
			if surge.nextSkillDamageRemaining ~= nil then
				surge.nextSkillDamageRemaining -= dt
				if surge.nextSkillDamageRemaining <= 0 then
					surge.nextSkillDamageRemaining = nil
					surge.nextSkillDamageBonus = nil
				end
			end
			if surge.silenceShieldRemaining ~= nil then
				surge.silenceShieldRemaining -= dt
				if surge.silenceShieldRemaining <= 0 then
					surge.silenceShieldRemaining = nil
				end
			end
			if surge.remaining <= 0 then
				local keepForShield = surge.silenceShieldRemaining ~= nil
					and surge.silenceShieldRemaining > 0
				local keepForSkillBonus = surge.nextSkillDamageBonus ~= nil
					and surge.nextSkillDamageBonus > 0
				if keepForShield or keepForSkillBonus then
					surge.remaining = 0
					surge.attackSpeedBonus = 0
					surge.attackBonus = nil
					surge.critChanceBonus = nil
					surge.critDamageBonus = nil
					surge.energyRechargeBonus = nil
					surge.energyRechargeRemaining = nil
				else
					state.tileSurges[tileIdx] = nil
				end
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
		local slow = state.tileSlows[tileIdx]
		if slow ~= nil then
			slow.remaining -= dt
			if slow.remaining <= 0 then
				state.tileSlows[tileIdx] = nil
			end
		end
		local immunity = state.tileCleanseImmunity[tileIdx]
		if immunity ~= nil then
			immunity -= dt
			if immunity <= 0 then
				state.tileCleanseImmunity[tileIdx] = nil
			else
				state.tileCleanseImmunity[tileIdx] = immunity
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
	local zoneCount = #state.trackZones

	if preCount == 0 then
		return
	end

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
			local x, z =
				TrackGeometry.sampleTrackXZ(enemies[i].totalDistanceTraveled, state.boardLayout)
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
						sourceId = debuffs.acidSourceId,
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
					dotReq.sourceId = debuffs.acidSourceId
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
						sourceId = debuffs.burnSourceId,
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
					dotReq.sourceId = debuffs.burnSourceId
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
						debuffs.woundedMaxCap = 0
					end
				end

				if debuffs.chillTimer > 0 then
					debuffs.chillTimer -= dt
					if debuffs.chillTimer <= 0 then
						debuffs.chillTimer = 0
						debuffs.chillSlow = 0
						debuffs.chillStacks = 0
						debuffs.hasExternalChill = false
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
								sourceId = debuffs.freezeSourceId,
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
							shatterReq.sourceId = debuffs.freezeSourceId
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
						debuffs.acidSourceId = nil
					end
				end

				if debuffs.burnTimer > 0 then
					debuffs.burnTimer -= dt
					if debuffs.burnTimer <= 0 then
						debuffs.burnTimer = 0
						debuffs.burnDps = 0
						debuffs.burnCritChance = 0
						debuffs.burnPopDamage = 0
						debuffs.burnPopRadius = 0
						debuffs.burnPopRefresh = 0
						debuffs.napalmDeathLevel = 0
						debuffs.napalmDeathDamage = 0
						debuffs.burnSourceId = nil
					end
				end

				if debuffs.contractTimer > 0 then
					debuffs.contractTimer -= dt
					if debuffs.contractTimer <= 0 then
						debuffs.contractTimer = 0
						debuffs.contractDamageAmp = 0
						debuffs.contractSourceLevel = 0
						debuffs.contractNextHpThreshold = 0
						debuffs.contractSourceTileIdx = 0
					end
				end

				if debuffs.shieldRegenBlockTimer > 0 then
					debuffs.shieldRegenBlockTimer = math.max(0, debuffs.shieldRegenBlockTimer - dt)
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
						if enemy.hp <= 0 then
							break
						end
						local zone = state.trackZones[zIdx]
						local dx = ex - zone.x
						local dz = ez - zone.z
						if (dx * dx + dz * dz) <= (zone.radius * zone.radius) then
							if zone.kind == "FrostPocket" then
								DebuffRules.applyChill(
									enemy,
									zone.slowPercent,
									zone.slowDuration,
									0,
									nil,
									nil,
									nil,
									nil,
									nil,
									nil,
									nil,
									zone.sourceId
								)
							elseif zone.kind == "ThermalBlanket" then
								if zone.dps ~= nil and zone.dps > 0 then
									applyZoneDamage(
										state,
										enemy,
										zone.dps * dt,
										"Elemental",
										result,
										rng,
										zone.sourceId,
										nil,
										nil,
										zone.critChance,
										zone.critMult,
										preEnemyX,
										preEnemyZ,
										prePosCount,
										i
									)
								end
								if enemy.hp > 0 and zone.burnDps ~= nil and zone.burnDps > 0 then
									local escalatedDps = zone.burnDps
									if
										zone.burnEscalateRate ~= nil
										and zone.burnEscalateRate > 0
									then
										local baseBurn = math.max(zone.burnDps, debuffs.burnDps)
										escalatedDps = math.min(
											zone.burnDps * 2.5,
											baseBurn + zone.burnDps * zone.burnEscalateRate * dt
										)
									end
									DebuffRules.applyBurn(
										enemy,
										escalatedDps,
										2.5,
										zone.critChance,
										zone.critMult,
										nil,
										nil,
										nil,
										nil,
										nil,
										zone.sourceId
									)
								end
							elseif zone.kind == "AcidFire" then
								if zone.dps ~= nil and zone.dps > 0 then
									applyZoneDamage(
										state,
										enemy,
										zone.dps * dt,
										"Elemental",
										result,
										rng,
										zone.sourceId,
										nil,
										nil,
										zone.critChance,
										zone.critMult,
										preEnemyX,
										preEnemyZ,
										prePosCount,
										i
									)
								end
								if enemy.hp > 0 then
									DebuffRules.applyAcid(
										enemy,
										3.5,
										zone.acidDps,
										1,
										zone.critChance,
										zone.critMult,
										zone.sourceId
									)
									if zone.burnDps ~= nil and zone.burnDps > 0 then
										DebuffRules.applyBurn(
											enemy,
											zone.burnDps,
											3.0,
											zone.critChance,
											zone.critMult,
											nil,
											nil,
											nil,
											nil,
											nil,
											zone.sourceId
										)
									end
								end
							elseif zone.kind == "EmpFallout" then
								if zone.dps ~= nil and zone.dps > 0 then
									applyZoneDamage(
										state,
										enemy,
										zone.dps * dt,
										"EMP",
										result,
										rng,
										zone.sourceId,
										zone.bossDamageMult,
										zone.empShieldMult or 2.5,
										zone.critChance,
										zone.critMult,
										preEnemyX,
										preEnemyZ,
										prePosCount,
										i
									)
								end
								if enemy.hp > 0 then
									DebuffRules.applyShieldRegenBlock(enemy, 0.5)
								end
							end
						end
					end
				end

				if enemy.hp > 0 then
					-- Unbroken Shield regeneration (MOD_Overcharge T2+)
					local shieldRegenRate = enemy.shieldRegenRate or 0
					if
						shieldRegenRate > 0
						and enemy.shield > 0
						and enemy.shield < enemy.maxShield
						and debuffs.shieldRegenBlockTimer <= 0
					then
						local prevDelay = enemy.shieldRegenDelay or 0
						if prevDelay > 0 then
							if dt <= prevDelay then
								enemy.shieldRegenDelay = prevDelay - dt
							else
								local regenDt = dt - prevDelay
								enemy.shieldRegenDelay = 0
								enemy.shield = math.min(
									enemy.maxShield,
									enemy.shield + enemy.maxShield * shieldRegenRate * regenDt
								)
							end
						else
							enemy.shield = math.min(
								enemy.maxShield,
								enemy.shield + enemy.maxShield * shieldRegenRate * dt
							)
						end
					end

					local isImmobilized = debuffs.freezeTimer > 0
						or debuffs.stunTimer > 0
						or debuffs.rootTimer > 0
					local effectiveSpeed = if isImmobilized
						then 0
						else enemy.baseSpeed * math.max(0, 1 - debuffs.chillSlow)
					enemy.totalDistanceTraveled += effectiveSpeed * dt

					-- Disruptor Chapter Boss (or Dual-Trait secondary Disruptor Boss) periodically silences an Energy tile unless Stunned/Frozen
					if
						enemy.isChapterBoss
						and (enemy.bossArchetype == "Disruptor" or enemy.secondaryBossArchetype == "Disruptor")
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
									if
										def.energyCost > 0
										and (state.tileCleanseImmunity[tIdx] or 0) <= 0
									then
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

					-- MOB_Jammer telegraphed front-row Static Pulse (Silence on Energy, AS Slow on Zero-Energy)
					local enemyDef = if enemy.enemyId ~= nil
						then EnemyCatalog.tryGet(enemy.enemyId)
						else nil
					local isJammer = not enemy.isBoss
						and (
							(enemyDef ~= nil and enemyDef.canStaticPulse)
							or enemy.specialization == "Disruptor"
						)
					if isJammer and debuffs.stunTimer <= 0 and debuffs.freezeTimer <= 0 then
						local pulseInterval = if enemyDef ~= nil
								and enemyDef.pulseInterval > 0
							then enemyDef.pulseInterval
							else GameConfig.JAMMER_PULSE_INTERVAL
						local telegraphDur = if enemyDef ~= nil
								and enemyDef.pulseTelegraphDuration > 0
							then enemyDef.pulseTelegraphDuration
							else GameConfig.JAMMER_TELEGRAPH_SECONDS
						local effectDur = if enemyDef ~= nil
								and enemyDef.pulseEffectDuration > 0
							then enemyDef.pulseEffectDuration
							else GameConfig.JAMMER_EFFECT_DURATION
						local targetCount = if enemyDef ~= nil
								and enemyDef.pulseTargetCount > 0
							then enemyDef.pulseTargetCount
							else 2
						local slowAmount = if enemyDef ~= nil
								and enemyDef.pulseSlowAmount > 0
							then enemyDef.pulseSlowAmount
							else GameConfig.JAMMER_SLOW_AMOUNT

						local staticTier =
							EnemyModifiers.getTier(state.activeModifiers, "MOD_Static")
						local staticMult = if staticTier > 0
							then math.max(0.7, 1 - (staticTier - 1) * 0.12)
							else 1.0

						local telegraphRem = enemy.jammerTelegraphRemaining or 0
						if telegraphRem > 0 then
							telegraphRem -= dt
							if telegraphRem <= 0 then
								local targets = enemy.jammerTelegraphTiles
								if targets ~= nil then
									for t = 1, #targets do
										local tileIdx = targets[t]
										if (state.tileCleanseImmunity[tileIdx] or 0) <= 0 then
											local tile = state.tiles[tileIdx]
											if tile ~= nil and tile.count > 0 then
												local unitDef = GameConfig.getUnitDef(tile.unitId)
												if unitDef.energyCost > 0 then
													DebuffEngine.applyTileSilence(
														state,
														tileIdx,
														effectDur
													)
												else
													DebuffEngine.applyTileSlow(
														state,
														tileIdx,
														effectDur,
														slowAmount
													)
												end
											end
										end
									end
								end
								enemy.jammerTelegraphRemaining = 0
								enemy.jammerTelegraphDuration = 0
								enemy.jammerTelegraphTiles = nil
								enemy.jammerCooldown = pulseInterval * staticMult
							else
								enemy.jammerTelegraphRemaining = telegraphRem
							end
						else
							local cd = (enemy.jammerCooldown or GameConfig.JAMMER_INITIAL_COOLDOWN)
								- dt
							if cd <= 0 then
								local activePulses = 0
								local disruptedMask = 0
								local disruptedCount = 0
								local telegraphedMask = 0

								for tIdx = 1, GameConfig.GRID_SIZE do
									if MatchUtil.isFrontRowTile(tIdx) then
										local sil = state.tileSilences[tIdx]
										local slw = state.tileSlows[tIdx]
										if
											(sil ~= nil and sil > 0)
											or (slw ~= nil and slw.remaining > 0)
										then
											local bit = bit32.lshift(1, tIdx - 1)
											if bit32.band(disruptedMask, bit) == 0 then
												disruptedMask = bit32.bor(disruptedMask, bit)
												disruptedCount += 1
											end
										end
									end
								end

								for eIdx = 1, #enemies do
									local other = enemies[eIdx]
									if
										other.hp > 0
										and (other.jammerTelegraphRemaining or 0) > 0
									then
										activePulses += 1
										local oTiles = other.jammerTelegraphTiles
										if oTiles ~= nil then
											for j = 1, #oTiles do
												local ot = oTiles[j]
												local bit = bit32.lshift(1, ot - 1)
												telegraphedMask = bit32.bor(telegraphedMask, bit)
												if
													MatchUtil.isFrontRowTile(ot)
													and bit32.band(disruptedMask, bit) == 0
												then
													disruptedMask = bit32.bor(disruptedMask, bit)
													disruptedCount += 1
												end
											end
										end
									end
								end

								local budget = math.min(
									targetCount,
									GameConfig.JAMMER_MAX_DISRUPTED_TILES - disruptedCount
								)
								local startedTelegraph = false
								if
									activePulses < GameConfig.JAMMER_MAX_CONCURRENT_PULSES
									and budget > 0
								then
									local ex, ez = TrackGeometry.sampleTrackXZ(
										enemy.totalDistanceTraveled,
										state.boardLayout
									)
									table.clear(scratchFrontRowTiles)
									table.clear(scratchFrontRowDistSq)
									for tIdx = 1, GameConfig.GRID_SIZE do
										if MatchUtil.isFrontRowTile(tIdx) then
											local tile = state.tiles[tIdx]
											local bit = bit32.lshift(1, tIdx - 1)
											if
												tile ~= nil
												and tile.count > 0
												and (state.tileCleanseImmunity[tIdx] or 0) <= 0
												and bit32.band(telegraphedMask, bit) == 0
											then
												local tx, tz = TrackGeometry.getTileXZ(
													"Active",
													tIdx,
													state.boardLayout
												)
												local dx = tx - ex
												local dz = tz - ez
												table.insert(scratchFrontRowTiles, tIdx)
												table.insert(
													scratchFrontRowDistSq,
													dx * dx + dz * dz
												)
											end
										end
									end

									if #scratchFrontRowTiles > 0 then
										local picked: { number } = {}
										local pickLimit = math.min(budget, #scratchFrontRowTiles)
										for _ = 1, pickLimit do
											local bestSlot: number? = nil
											local bestD2 = math.huge
											local bestTileIdx = math.huge
											for s = 1, #scratchFrontRowTiles do
												local d2 = scratchFrontRowDistSq[s]
												local cIdx = scratchFrontRowTiles[s]
												if
													d2 >= 0
													and (
														d2 < bestD2 - 1e-4
														or (
															math.abs(d2 - bestD2) <= 1e-4
															and cIdx < bestTileIdx
														)
													)
												then
													bestD2 = d2
													bestTileIdx = cIdx
													bestSlot = s
												end
											end
											if bestSlot ~= nil then
												table.insert(picked, scratchFrontRowTiles[bestSlot])
												scratchFrontRowDistSq[bestSlot] = -1
											end
										end

										if #picked > 0 then
											enemy.jammerTelegraphTiles = picked
											enemy.jammerTelegraphDuration = telegraphDur
											enemy.jammerTelegraphRemaining = telegraphDur
											enemy.jammerCooldown = 0
											startedTelegraph = true
										end
									end
								end

								if not startedTelegraph then
									enemy.jammerCooldown = 0
								end
							else
								enemy.jammerCooldown = cd
							end
						end
					end
				end
			end
		end
	end

	-- Zone-level periodic events: L5_Caustic Lv 6 Chemical Flare + E4_Orbital Lv 12 Satellite Aftershock
	if zoneCount > 0 and preEnemyX ~= nil and preEnemyZ ~= nil then
		for zIdx = 1, zoneCount do
			local zone = state.trackZones[zIdx]
			if
				zone.kind == "AcidFire"
				and zone.flareInterval ~= nil
				and zone.flareDamage ~= nil
			then
				local timer = (zone.flareTimer or zone.flareInterval) - dt
				if timer <= 0 then
					zone.flareTimer = timer + zone.flareInterval
					local zoneRadSq = zone.radius * zone.radius
					local flareRad = zone.flareRadius or 5.5
					local flareRadSq = flareRad * flareRad
					local flaresTriggered = 0
					for eIdx = 1, preCount do
						local host = enemies[eIdx]
						if host.hp > 0 then
							local hd = host.debuffs
							if
								hd.acidStacks > 0
								and hd.acidTimer > 0
								and hd.burnDps > 0
								and hd.burnTimer > 0
							then
								local hdx = preEnemyX[eIdx] - zone.x
								local hdz = preEnemyZ[eIdx] - zone.z
								if (hdx * hdx + hdz * hdz) <= zoneRadSq then
									flaresTriggered += 1
									local hx = preEnemyX[eIdx]
									local hz = preEnemyZ[eIdx]
									for otherIdx = 1, preCount do
										local other = enemies[otherIdx]
										if other.hp > 0 then
											local odx = preEnemyX[otherIdx] - hx
											local odz = preEnemyZ[otherIdx] - hz
											if (odx * odx + odz * odz) <= flareRadSq then
												applyZoneDamage(
													state,
													other,
													zone.flareDamage,
													"Elemental",
													result,
													rng,
													zone.sourceId,
													nil,
													nil,
													zone.critChance,
													zone.critMult,
													preEnemyX,
													preEnemyZ,
													prePosCount,
													otherIdx
												)
											end
										end
									end
									if flaresTriggered >= 3 then
										break
									end
								end
							end
						end
					end
				else
					zone.flareTimer = timer
				end
			elseif
				zone.kind == "EmpFallout"
				and zone.aftershockDelay ~= nil
				and zone.aftershockDamage ~= nil
			then
				zone.aftershockDelay -= dt
				if zone.aftershockDelay <= 0 then
					local afterDmg = zone.aftershockDamage
					zone.aftershockDelay = nil
					zone.aftershockDamage = nil
					local bestIdx: number? = nil
					if zone.aftershockTargetId ~= nil then
						for eIdx = 1, preCount do
							if
								enemies[eIdx].id == zone.aftershockTargetId
								and enemies[eIdx].hp > 0
							then
								bestIdx = eIdx
								break
							end
						end
					end
					if bestIdx == nil then
						local bestDistSq = (zone.radius + 4) * (zone.radius + 4)
						for eIdx = 1, preCount do
							if enemies[eIdx].hp > 0 then
								local dx = preEnemyX[eIdx] - zone.x
								local dz = preEnemyZ[eIdx] - zone.z
								local dSq = dx * dx + dz * dz
								if dSq <= bestDistSq then
									bestDistSq = dSq
									bestIdx = eIdx
								end
							end
						end
					end
					if bestIdx ~= nil then
						applyZoneDamage(
							state,
							enemies[bestIdx],
							afterDmg,
							"EMP",
							result,
							rng,
							zone.sourceId,
							zone.bossDamageMult,
							zone.empShieldMult or 2.5,
							zone.critChance,
							zone.critMult,
							preEnemyX,
							preEnemyZ,
							prePosCount,
							bestIdx
						)
					end
				end
			end
		end
	end
end

return table.freeze(DebuffEngine)
