--!strict

local frktest = require("../vendor/frktest/frktest")
local BountyMissionLogic = require("../../src/shared/Modules/BountyMissionLogic")
local ChapterLogic = require("../../src/shared/Modules/ChapterLogic")
local DebuffEngine = require("../../src/shared/Modules/CombatInternal/DebuffEngine")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local EnemyCatalog = require("../../src/shared/Modules/EnemyCatalog")
local EnemyModifiers = require("../../src/shared/Modules/EnemyModifiers")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local EnemyFactory = require("../../src/shared/Modules/MatchInternal/EnemyFactory")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchSession = require("../../src/shared/Modules/MatchSession")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")

local test = frktest.test
local check = frktest.assert.check

type UnitId = MatchTypes.UnitId

local function makeConstRng(value: number): () -> number
	return function(): number
		return value
	end
end

local function makeTile(unitId: UnitId, count: number): MatchTypes.TileState
	local units: { MatchTypes.UnitInstanceState } = {}
	for _ = 1, count do
		table.insert(units, MatchLogic.createUnitInstance())
	end
	return {
		unitId = unitId,
		count = count,
		units = units,
	}
end

local function findNearestTrackDistance(tileIdx: number): number
	local tilePos = TrackGeometry.getTilePosition("Active", tileIdx)
	local loopLen = TrackGeometry.getLoopLength()
	local nearDist = 0
	local bestDistSq = math.huge
	for d = 0, math.floor(loopLen), 1 do
		local p = TrackGeometry.sampleTrackPosition(d)
		local dx = p.x - tilePos.x
		local dz = p.z - tilePos.z
		local dSq = dx * dx + dz * dz
		if dSq < bestDistSq then
			bestDistSq = dSq
			nearDist = d
		end
	end
	return nearDist
end

test.suite("ModularEnemyEngine", function()
	test.case(
		"EnemyCatalog defines all 8 core enemy chassis, chapter wave pools, and supports zero-rewrite registration",
		function()
			check.equal(#EnemyCatalog.CORE_IDS, 8)
			local seenIds: { [string]: boolean } = {}
			for _, id in ipairs(EnemyCatalog.CORE_IDS) do
				seenIds[id] = true
				local def = EnemyCatalog.get(id)
				check.equal(def.id, id)
				check.is_true(#def.displayName > 0)
				check.is_true(def.hpFactor > 0)
				check.is_true(def.speedFactor > 0)
				check.is_true(
					def.visual.sizeX > 0 and def.visual.sizeY > 0 and def.visual.sizeZ > 0
				)
			end
			check.is_true(seenIds["MOB_Drone"])
			check.is_true(seenIds["MOB_Beetle"])
			check.is_true(seenIds["MOB_Skitter"])
			check.is_true(seenIds["MOB_Broodling"])
			check.is_true(seenIds["MOB_Pod"])
			check.is_true(seenIds["MOB_Aegis"])
			check.is_true(seenIds["MOB_Jammer"])
			check.is_true(seenIds["MOB_Bounty"])

			-- Verify specific chassis contracts
			check.equal(EnemyCatalog.get("MOB_Drone").specialization, "Basic")
			check.equal(EnemyCatalog.get("MOB_Beetle").specialization, "Tank")
			check.equal(EnemyCatalog.get("MOB_Beetle").mobCapWeight, 1)
			check.equal(EnemyCatalog.get("MOB_Beetle").eliteMobCapWeight, 2)
			check.equal(EnemyCatalog.get("MOB_Skitter").specialization, "Runner")
			check.is_true(EnemyCatalog.get("MOB_Skitter").speedFactor >= 1.6)
			check.equal(EnemyCatalog.get("MOB_Pod").specialization, "Splitter")
			check.equal(EnemyCatalog.get("MOB_Pod").onDeathSplitEnemyId, "MOB_Broodling")
			check.equal(EnemyCatalog.get("MOB_Pod").onDeathSplitCount, 2)
			check.equal(EnemyCatalog.get("MOB_Pod").eliteSplitCount, 3)
			check.equal(EnemyCatalog.get("MOB_Aegis").specialization, "Shielded")
			check.is_true(EnemyCatalog.get("MOB_Aegis").shieldRatio > 0)
			check.equal(EnemyCatalog.get("MOB_Jammer").specialization, "Disruptor")
			check.equal(EnemyCatalog.get("MOB_Jammer").mobCapWeight, 2)
			check.is_true(EnemyCatalog.get("MOB_Jammer").canStaticPulse)
			check.equal(EnemyCatalog.get("MOB_Bounty").mobCapWeight, 0)

			-- Chapter pools cover all 4 chapter traits
			check.equal(EnemyCatalog.getChapterPool("Swarm").chapterAdd, "MOB_Broodling")
			check.equal(EnemyCatalog.getChapterPool("Disruptor").elite[1], "MOB_Jammer")

			-- Runtime extensibility: register a custom MOB_* and verify ChapterLogic picks it up with scaling/modifiers
			local customId = "MOB_TestAcidMite"
			EnemyCatalog.register({
				id = customId,
				displayName = "Acid Mite",
				category = "Normal",
				canBeElite = false,
				specialization = "Runner",
				secondarySpecialization = nil,
				hpFactor = 0.8,
				speedFactor = 1.4,
				shieldRatio = 0,
				mobCapWeight = 1,
				eliteMobCapWeight = 1,
				goldFactor = 1.2,
				minWave = 6,
				onDeathSplitEnemyId = nil,
				onDeathSplitCount = 0,
				eliteSplitCount = 0,
				canStaticPulse = false,
				pulseInterval = 0,
				pulseTelegraphDuration = 0,
				pulseEffectDuration = 0,
				pulseTargetCount = 0,
				pulseSlowAmount = 0,
				visualArchetype = "MOB_Skitter",
				visual = {
					sizeX = 1.4,
					sizeY = 1.0,
					sizeZ = 2.0,
					heightOffset = 0,
					shape = "Block",
					bodyColor = { r = 100, g = 200, b = 80 },
					accentColor = { r = 180, g = 255, b = 120 },
				},
			})
			EnemyCatalog.addToChapterPool("Colossus", "normal", customId)

			local modState = MatchLogic.createInitialState("Tactician", nil, { MOD_Frenzy = 1 })
			local sawCustom = false
			for sIdx = 1, 7 do
				local planned = ChapterLogic.planWaveEnemySpawn(modState, 6, sIdx, 8)
				if planned.enemyId == customId then
					sawCustom = true
					check.is_true(planned.baseSpeed > GameConfig.ENEMY_BASE_SPEED * 1.4)
				end
			end
			check.is_true(sawCustom)

			-- Cleanup custom mob so global catalog stays pristine for other tests
			EnemyCatalog.unregister(customId)
			check.equal(EnemyCatalog.tryGet(customId), nil)
		end
	)

	test.case(
		"6 composable MOD_* modifiers and Layer 2 curves stack cleanly across waves, spawns, Bounties, and Dual-Trait Bosses",
		function()
			check.equal(#EnemyModifiers.CORE_IDS, 6)

			local curve = EnemyModifiers.createDefaultCurve()
			curve.hpMultiplier = 1.2
			curve.speedMultiplier = 1.1
			curve.bountyPayoutMultiplier = 1.25

			local mods: MatchTypes.EnemyModifierConfig = {
				MOD_Intensity = 2,
				MOD_Overcharge = 2,
				MOD_Frenzy = 2,
				MOD_Fission = 2,
				MOD_Static = 2,
				MOD_DualTrait = 1,
			}

			local expectedRewardMult = 1
				+ 2 * 0.15
				+ 2 * 0.20
				+ 2 * 0.20
				+ 2 * 0.25
				+ 2 * 0.25
				+ 1 * 0.35
			check.is_true(
				math.abs(EnemyModifiers.computeRewardMultiplier(mods) - expectedRewardMult) < 1e-4
			)

			local state = MatchLogic.createInitialState("Breaker", curve, mods)
			local waveCfg = ChapterLogic.resolveWaveConfig(state, 8)
			check.equal(waveCfg.primaryTrait, "Colossus")
			check.equal(waveCfg.secondaryTrait, "Disruptor")
			check.is_true(waveCfg.spawnIntervalSeconds < GameConfig.ENEMY_SPAWN_INTERVAL_SECONDS)
			check.equal(waveCfg.injectStaticJammers, 2)
			check.is_true(waveCfg.rules.dualTraitActive)

			-- MOD_Static injects MOB_Jammer on Colossus Wave 8 elite slot and MOD_Fission adds Broodling split
			local elitePlan = ChapterLogic.planWaveEnemySpawn(
				state,
				8,
				waveCfg.enemiesPerWave,
				waveCfg.enemiesPerWave
			)
			check.equal(elitePlan.enemyId, "MOB_Jammer")
			check.is_true(elitePlan.isElite == true)
			check.equal(elitePlan.onDeathSplitEnemyId, "MOB_Broodling")
			check.equal(elitePlan.onDeathSplitCount, 3)
			check.is_true((elitePlan.shield or 0) > 0)
			check.is_true((elitePlan.shieldRegenRate or 0) > 0)

			-- Also verify non-Jammer Elite (Elite MOB_Beetle without MOD_Static) gains MOD_Fission + MOD_Overcharge
			local beetleState = MatchLogic.createInitialState("Tactician", nil, {
				MOD_Fission = 2,
				MOD_Overcharge = 2,
			})
			local beetleElite = ChapterLogic.planWaveEnemySpawn(beetleState, 8, 8, 8)
			check.equal(beetleElite.enemyId, "MOB_Beetle")
			check.is_true(beetleElite.isElite == true)
			check.equal(beetleElite.onDeathSplitEnemyId, "MOB_Broodling")
			check.equal(beetleElite.onDeathSplitCount, 3)
			check.is_true((beetleElite.shield or 0) > 0)

			-- MOD_Overcharge T2+ regenerates unbroken Shield after delay, and NEVER regenerates once broken to 0
			local regenEnemy = EnemyFactory.spawnEnemy(beetleState, {
				enemyId = "MOB_Aegis",
				hp = 200,
				shield = 100,
				baseSpeed = 0,
				killGold = 5,
				isBoss = false,
				shieldRegenRate = 0.10,
				specialization = "Shielded",
			})
			regenEnemy.shield = 60
			regenEnemy.shieldRegenDelay = 0.5
			beetleState.nextWaveCountdown = 100
			CombatLogic.step(beetleState, 0.5, makeConstRng(0.99))
			check.is_true(math.abs(regenEnemy.shield - 60) < 1e-4) -- still waiting on delay
			CombatLogic.step(beetleState, 1.0, makeConstRng(0.99))
			check.is_true(regenEnemy.shield > 60) -- regenerated unbroken shield

			-- Break shield to 0 -> never regenerates
			regenEnemy.shield = 0
			regenEnemy.shieldRegenDelay = 0
			CombatLogic.step(beetleState, 2.0, makeConstRng(0.99))
			check.equal(regenEnemy.shield, 0)

			-- MOD_Intensity scales MOB_Bounty HP, Shield, Gold, and Dice while ignoring Frenzy/Overcharge
			local bountyState = MatchLogic.createInitialState("Broker", curve, mods)
			bountyState.wave = 3
			bountyState.nextWaveCountdown = 100
			BountyMissionLogic.triggerBounty(bountyState)
			local tier1 = GameConfig.BOUNTY_TIERS[1]
			local bounty = bountyState.enemies[1]
			check.equal(bounty.enemyId, "MOB_Bounty")
			check.equal(bounty.mobCapWeight, 0)
			check.equal(bounty.maxHp, math.floor(tier1.hp * 1.2 * 1.5))
			check.equal(bounty.maxShield, math.floor(tier1.shield * 1.0 * 1.4))
			local goldBefore = bountyState.gold
			local diceBefore = bountyState.dice
			bounty.hp = 1
			bounty.shield = 0
			bounty.debuffs.burnDps = 50
			bounty.debuffs.burnTimer = 1.0
			CombatLogic.step(bountyState, 0.1, makeConstRng(0.99))
			local expectedPayoutMult = 1.25 * 1.30
			check.equal(
				bountyState.gold,
				goldBefore + math.floor(tier1.goldReward * expectedPayoutMult)
			)
			check.equal(
				bountyState.dice,
				diceBefore + math.floor(tier1.diceReward * expectedPayoutMult)
			)

			-- MOD_DualTrait Chapter Boss (Wave 20 Blitz + Swarm) gains Blitz speed AND spawns 0-gold Broodlings!
			local dualBossState =
				MatchLogic.createInitialState("Tactician", nil, { MOD_DualTrait = 1 })
			dualBossState.wave = 19
			dualBossState.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				CombatLogic.step(dualBossState, 0.5, makeConstRng(0.99))
			end
			check.equal(dualBossState.wave, 20)
			local boss = dualBossState.enemies[10]
			check.is_true(boss.isChapterBoss == true)
			check.equal(boss.bossArchetype, "Blitz")
			check.equal(boss.secondaryBossArchetype, "Swarm")
			check.equal(#dualBossState.enemies, 10 + GameConfig.SWARM_BOSS_ADD_COUNT)
			local broodAdd = dualBossState.enemies[11]
			check.equal(broodAdd.enemyId, "MOB_Broodling")
			check.equal(broodAdd.killGold, 0)
			check.is_true(broodAdd.isBossSummoned == true)
		end
	)

	test.case(
		"MOB_Pod and MOD_Fission split into staggered MOB_Broodlings on death with Burn spread, safe mid-step targeting, and weighted Mob-Cap accounting",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 8
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)

			-- 1. Normal MOB_Pod dies to Burn -> spawns 2 staggered MOB_Broodlings and spreads Burn onto them
			local podDef = EnemyCatalog.get("MOB_Pod")
			local pod = EnemyFactory.spawnEnemy(state, {
				enemyId = podDef.id,
				hp = 10,
				shield = 0,
				baseSpeed = 0,
				totalDistanceTraveled = nearDist,
				killGold = 5,
				mobCapWeight = 1,
				isBoss = false,
				onDeathSplitEnemyId = podDef.onDeathSplitEnemyId,
				onDeathSplitCount = podDef.onDeathSplitCount,
				specialization = podDef.specialization,
			})
			pod.debuffs.burnDps = 200
			pod.debuffs.burnTimer = 3.0

			local sBurn = CombatLogic.step(state, 0.1, makeConstRng(0.99))
			check.equal(#sBurn.kills, 1)
			check.equal(#state.enemies, 2)
			check.equal(state.enemies[1].enemyId, "MOB_Broodling")
			check.equal(state.enemies[2].enemyId, "MOB_Broodling")
			check.is_true(
				state.enemies[1].totalDistanceTraveled ~= state.enemies[2].totalDistanceTraveled
			)
			check.is_true(state.enemies[1].debuffs.burnTimer > 0)
			check.is_true(state.enemies[2].debuffs.burnTimer > 0)

			-- 2. Mid-step kill by tile 17 must safely sample new Broodling positions for tile 18 in the same step
			state.enemies = {}
			local elitePod = EnemyFactory.spawnEnemy(state, {
				enemyId = "MOB_Pod",
				hp = 10,
				shield = 0,
				baseSpeed = 0,
				totalDistanceTraveled = nearDist,
				killGold = 5,
				mobCapWeight = 1,
				isBoss = false,
				isElite = true,
				onDeathSplitEnemyId = "MOB_Broodling",
				onDeathSplitCount = 3,
				specialization = "Splitter",
			})
			check.is_true(elitePod.id > 0)
			state.tiles[17] = makeTile("C1_Trooper", 1)
			state.tiles[18] = makeTile("C4_Scatter", 1)
			local sMid = CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.is_true(#sMid.kills >= 1)
			check.is_true(#sMid.shots >= 2)
			check.equal(#state.enemies, 3)

			-- 3. Mob-Cap weight accounting: 58 Drones + 1 Jammer (weight 2) = load 60 -> Overflow starts!
			state.tiles[17] = nil
			state.tiles[18] = nil
			state.enemies = {}
			for i = 1, 58 do
				EnemyFactory.spawnEnemy(state, {
					enemyId = "MOB_Drone",
					hp = 500,
					baseSpeed = 0,
					totalDistanceTraveled = i,
					killGold = 3,
					isBoss = false,
				})
			end
			EnemyFactory.spawnEnemy(state, {
				enemyId = "MOB_Jammer",
				hp = 500,
				baseSpeed = 0,
				totalDistanceTraveled = 5,
				killGold = 6,
				isBoss = false,
				isElite = true,
			})
			check.equal(#state.enemies, 59)
			check.equal(EnemyCatalog.computeMobCapLoad(state.enemies), 60)
			CombatLogic.step(state, 1.0, makeConstRng(0.99))
			check.is_true(state.overflowCountdown > 0 and state.overflowCountdown < 10)
		end
	)

	test.case(
		"MOB_Aegis Shield pool takes 2x EMP with HP spill and 1x Physical/Elemental without hard immunities",
		function()
			local state = MatchLogic.createInitialState()
			state.wave = 3
			state.nextWaveCountdown = 100
			local nearDist = findNearestTrackDistance(18)

			local aegisDef = EnemyCatalog.get("MOB_Aegis")
			local aegis = EnemyFactory.spawnEnemy(state, {
				enemyId = aegisDef.id,
				hp = 100,
				shield = 40,
				baseSpeed = 0,
				totalDistanceTraveled = nearDist,
				killGold = 4,
				isBoss = false,
				specialization = aegisDef.specialization,
			})

			state.tiles[18] = makeTile("C1_Trooper", 1)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(aegis.shield, 26)
			check.equal(aegis.hp, 100)

			state.tiles[18] = makeTile("C6_Coolant", 1)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			check.equal(aegis.shield, 17)
			check.equal(aegis.hp, 100)

			state.tiles[18] = makeTile("C5_Relay", 2)
			CombatLogic.step(state, 0.05, makeConstRng(0.99))
			-- 2 Relays x 8 base EMP = 16 each: first breaks 17 -> 1, second breaks 1 (0.5 base) & spills 7.5 HP
			check.equal(aegis.shield, 0)
			check.is_true(math.abs(aegis.hp - 92.5) < 1e-4)
		end
	)

	test.case(
		"MOB_Jammer telegraphs front-row Static Pulse, Silences Energy vs Slows Zero-Energy, and Avatar cleanse grants immunity",
		function()
			local session = MatchSession.create({ rng = makeConstRng(0.99) })
			local state = MatchSession.getState(session)
			state.wave = 16
			state.nextWaveCountdown = 100

			-- Place Energy unit on front-row tile 17, Zero-Energy unit on front-row tile 18, and back-row unit on tile 5
			local t5 = makeTile("C1_Trooper", 1)
			local t17 = makeTile("C1_Trooper", 1)
			local t18 = makeTile("C2_Marksman", 1)
			-- Put units on cooldown so they don't kill the Jammer during the telegraph test
			t5.units[1].attackCooldown = 99
			t17.units[1].attackCooldown = 99
			t18.units[1].attackCooldown = 99
			state.tiles[5] = t5
			state.tiles[17] = t17
			state.tiles[18] = t18

			local jammerDef = EnemyCatalog.get("MOB_Jammer")
			local jammer = EnemyFactory.spawnEnemy(state, {
				enemyId = jammerDef.id,
				hp = 2000,
				shield = 500,
				baseSpeed = 0,
				totalDistanceTraveled = findNearestTrackDistance(18),
				killGold = 8,
				mobCapWeight = jammerDef.mobCapWeight,
				isBoss = false,
				isElite = true,
				jammerCooldown = 0.2,
				specialization = jammerDef.specialization,
			})

			-- 1. Stepping past 0.2s starts the 1.5s telegraph on nearest front-row tiles 17 & 18 (never back-row 5)
			local sTelegraph = MatchSession.step(session, 0.25)
			check.is_true(sTelegraph.snapshotDirty)
			check.is_true((jammer.jammerTelegraphRemaining or 0) > 0)
			check.is_true(jammer.jammerTelegraphTiles ~= nil)
			if jammer.jammerTelegraphTiles ~= nil then
				check.equal(#jammer.jammerTelegraphTiles, 2)
			end
			local snap1 = MatchSession.getSnapshot(session)
			local expectedTelMask = bit32.bor(bit32.lshift(1, 16), bit32.lshift(1, 17))
			check.equal(snap1.TelegraphedTilesMask, expectedTelMask)
			local frame1 = MatchSession.getEnemyFrame(session)
			check.equal(frame1.Enemies[1].Archetype, "MOB_Jammer")
			check.is_true(frame1.Enemies[1].IsElite)
			check.is_true(frame1.Enemies[1].TelegraphProgress > 0)

			-- 2. Completing 1.5s telegraph Silences Energy tile 17 and Slows Zero-Energy tile 18
			MatchSession.step(session, 1.5)
			check.equal(jammer.jammerTelegraphTiles, nil)
			local stats5 = CombatLogic.getTileStats(state, 5)
			local stats17 = CombatLogic.getTileStats(state, 17)
			local stats18 = CombatLogic.getTileStats(state, 18)
			check.is_false(stats5.isSilenced)
			check.is_false(stats5.isSlowed)
			check.is_true(stats17.isSilenced)
			check.is_false(stats17.isSlowed)
			check.is_false(stats18.isSilenced)
			check.is_true(stats18.isSlowed)
			check.is_true(stats18.attackSpeedMultiplier < 1.0)

			-- 3. Moving Avatar onto tile 17 cleanses Silence and grants 4s Cleanse Immunity; moving to 18 cleanses Slow
			local move17 = MatchSession.dispatch(session, { kind = "MoveAvatar", tileIndex = 17 })
			check.is_true(move17.result.ok)
			check.is_false(CombatLogic.getTileStats(state, 17).isSilenced)
			check.is_true((state.tileCleanseImmunity[17] or 0) > 3.5)

			-- Cleanse immunity blocks immediate re-application during the immunity window
			check.is_false(DebuffEngine.applyTileSilence(state, 17, 3.0))

			MatchSession.dispatch(session, { kind = "MoveAvatar", tileIndex = 18 })
			check.is_false(CombatLogic.getTileStats(state, 18).isSlowed)
			check.is_true((state.tileCleanseImmunity[18] or 0) > 3.5)
			check.is_false(DebuffEngine.applyTileSlow(state, 18, 3.0, 0.35))

			-- After Cleanse Immunity expires, tile can be disrupted again
			MatchSession.step(session, GameConfig.AVATAR_CLEANSE_IMMUNITY_SECONDS + 0.1)
			check.equal(state.tileCleanseImmunity[17], nil)
			check.is_true(DebuffEngine.applyTileSilence(state, 17, 1.0))
			state.tileSilences[17] = nil

			-- 4. Killing a telegraphing Jammer clears its telegraph immediately
			t17.units[1].attackCooldown = 99
			t18.units[1].attackCooldown = 99
			jammer.jammerCooldown = 0.05
			MatchSession.step(session, 0.1)
			check.is_true((jammer.jammerTelegraphRemaining or 0) > 0)
			jammer.hp = 1
			jammer.shield = 0
			jammer.debuffs.burnDps = 50
			jammer.debuffs.burnTimer = 1.0
			MatchSession.step(session, 0.1)
			check.equal(#state.enemies, 0)
			check.equal(MatchSession.getSnapshot(session).TelegraphedTilesMask, 0)

			-- 5. Concurrency cap prevents more than JAMMER_MAX_CONCURRENT_PULSES (2) and JAMMER_MAX_DISRUPTED_TILES (3)
			state.tiles[13] = makeTile("C1_Trooper", 1)
			state.tiles[14] = makeTile("C1_Trooper", 1)
			state.tiles[15] = makeTile("C1_Trooper", 1)
			state.tiles[16] = makeTile("C1_Trooper", 1)
			for i = 13, 18 do
				local t = state.tiles[i]
				if t ~= nil then
					t.units[1].attackCooldown = 99
				end
			end
			for j = 1, 4 do
				EnemyFactory.spawnEnemy(state, {
					enemyId = "MOB_Jammer",
					hp = 2000,
					baseSpeed = 0,
					totalDistanceTraveled = j * 3,
					killGold = 8,
					isBoss = false,
					isElite = true,
					jammerCooldown = 0.05,
					specialization = "Disruptor",
				})
			end
			MatchSession.step(session, 0.1)
			local activeTelegraphers = 0
			local telegraphedSet: { [number]: boolean } = {}
			local telegraphedCount = 0
			for _, e in ipairs(state.enemies) do
				if (e.jammerTelegraphRemaining or 0) > 0 and e.jammerTelegraphTiles ~= nil then
					activeTelegraphers += 1
					for _, tIdx in ipairs(e.jammerTelegraphTiles) do
						if not telegraphedSet[tIdx] then
							telegraphedSet[tIdx] = true
							telegraphedCount += 1
						end
					end
				end
			end
			check.is_true(activeTelegraphers <= GameConfig.JAMMER_MAX_CONCURRENT_PULSES)
			check.is_true(telegraphedCount <= GameConfig.JAMMER_MAX_DISRUPTED_TILES)
		end
	)

	test.case(
		"MOB_Bounty has MobCapWeight = 0 and never triggers Overflow Countdown even at 59+1 or 60 Bounties",
		function()
			local session = MatchSession.create({ rng = makeConstRng(0.99) })
			local state = MatchSession.getState(session)
			state.wave = 5
			state.nextWaveCountdown = 100

			for i = 1, GameConfig.MOB_CAP - 1 do
				EnemyFactory.spawnEnemy(state, {
					enemyId = "MOB_Drone",
					hp = 500,
					baseSpeed = 0,
					totalDistanceTraveled = i,
					killGold = 3,
					isBoss = false,
				})
			end

			local bountyRes = MatchSession.dispatch(session, { kind = "TriggerBounty" })
			check.is_true(bountyRes.result.ok)
			check.equal(#state.enemies, GameConfig.MOB_CAP)
			check.equal(EnemyCatalog.computeMobCapLoad(state.enemies), GameConfig.MOB_CAP - 1)
			check.equal(MatchSession.query(session).aliveMobs, GameConfig.MOB_CAP - 1)

			MatchSession.step(session, GameConfig.MOB_CAP_OVERFLOW_SECONDS + 1.0)
			check.equal(state.overflowCountdown, 0)
			check.equal(state.status, "Active")

			-- Even 60 MOB_Bounty enemies stay at load 0
			state.enemies = {}
			for i = 1, GameConfig.MOB_CAP do
				EnemyFactory.spawnEnemy(state, {
					enemyId = "MOB_Bounty",
					hp = 500,
					shield = 150,
					baseSpeed = 0,
					totalDistanceTraveled = i,
					killGold = 0,
					isBoss = true,
					isBounty = true,
				})
			end
			check.equal(EnemyCatalog.computeMobCapLoad(state.enemies), 0)
			MatchSession.step(session, 5.0)
			check.equal(state.overflowCountdown, 0)
			check.equal(state.status, "Active")
		end
	)
end)
