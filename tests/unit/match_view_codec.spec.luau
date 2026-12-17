--!strict

local frktest = require("../vendor/frktest/frktest")
local AvatarClassLogic = require("../../src/shared/Modules/AvatarClassLogic")
local BountyMissionLogic = require("../../src/shared/Modules/BountyMissionLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchSession = require("../../src/shared/Modules/MatchSession")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local MatchViewCodec = require("../../src/shared/Modules/MatchViewCodec")

local test = frktest.test
local check = frktest.assert.check

type MatchState = MatchTypes.MatchState
type TileState = MatchTypes.TileState
type UnitId = MatchTypes.UnitId

local function makeTile(unitId: UnitId, count: number, energies: { number }?): TileState
	local units: { MatchTypes.UnitInstanceState } = {}
	for i = 1, count do
		local inst = MatchLogic.createUnitInstance()
		if energies ~= nil and energies[i] ~= nil then
			inst.energy = energies[i]
		end
		table.insert(units, inst)
	end
	return {
		unitId = unitId,
		count = count,
		units = units,
	}
end

test.suite("MatchViewCodec", function()
	test.case(
		"createDefaultView and createMockView build isolated read views without unit arrays",
		function()
			local defaultView = MatchViewCodec.createDefaultView()
			check.is_false(defaultView.synced)
			check.equal(defaultView.status, "Active")
			check.equal(defaultView.endReason, "None")
			check.equal(defaultView.wave, 0)
			check.equal(defaultView.maxWaves, GameConfig.MAX_WAVES)
			check.equal(defaultView.chapter, 1)
			check.equal(defaultView.avatarClassId, "Tactician")
			check.equal(defaultView.avatarTileIndex, GameConfig.AVATAR_DEFAULT_TILE)
			check.equal(defaultView.gold, GameConfig.STARTING_GOLD)
			check.equal(defaultView.dice, GameConfig.STARTING_DICE)
			check.equal(next(defaultView.tiles), nil)
			check.equal(#defaultView.trackZones, 0)

			local mock1 = MatchViewCodec.createMockView()
			check.is_true(mock1.synced)
			check.equal(mock1.wave, 12)
			check.is_true(mock1.tiles[1] ~= nil)
			check.equal((mock1.tiles[1] :: any).units, nil)
			check.equal(#mock1.trackZones, 0)

			local choices: { UnitId } = { "C2_Marksman" }
			local zones: { MatchTypes.TrackZoneView } = {
				{
					id = 7,
					kind = "BountyZone",
					x = 10,
					z = -4,
					radius = GameConfig.BROKER_ZONE_RADIUS,
					remaining = 5,
				},
			}
			local overrides: MatchViewCodec.MatchViewOverrides = {
				status = "Won",
				endReason = "VictoryWave50",
				wave = 50,
				draftActive = true,
				draftChoices = choices,
				trackZones = zones,
			}
			local mock2 = MatchViewCodec.createMockView(overrides)
			check.equal(mock2.status, "Won")
			check.equal(mock2.endReason, "VictoryWave50")
			check.equal(mock2.wave, 50)
			check.is_true(mock2.draftActive)
			check.equal(#mock2.draftChoices, 1)
			check.equal(mock2.draftChoices[1], "C2_Marksman")
			check.equal(#mock2.trackZones, 1)
			check.equal(mock2.trackZones[1].kind, "BountyZone")

			-- Overrides must not leak into previous or subsequent calls
			check.equal(mock1.status, "Active")
			check.equal(mock1.wave, 12)
			check.equal(#mock1.trackZones, 0)

			local mock3 = MatchViewCodec.createMockView()
			check.equal(mock3.status, "Active")
			check.equal(#mock3.trackZones, 0)
		end
	)

	test.case(
		"encodeSnapshot and decodeSnapshot round-trip match scalars, tiles, draft choices, and active trackZones",
		function()
			local state: MatchState = MatchLogic.createInitialState("Broker")
			state.wave = 15
			state.chapter = 2
			state.upcomingBossArchetype = "Swarm"
			state.upcomingBossWave = 20
			state.bossTimerRemaining = 12.5
			state.bossTimerMax = 45
			state.gold = 340
			state.dice = 28
			state.diceGeneratorProgress = 0.625
			state.elapsedSeconds = 210.5
			state.nextWaveCountdown = 4.25
			state.overflowCountdown = 2.5
			state.upgrades.DiceGenerator = 2
			state.upgrades.BaseDamage = 3
			state.avatarTileIndex = 6
			state.bountyTier = 2
			state.activeBountyEnemyId = 99
			state.bountyCooldownRemaining = 0
			state.bountyTimerRemaining = 11.25
			state.completedMissions["first_merge"] = true
			state.completedMissions["triple_stack"] = true
			state.pendingDraft = {
				chapter = 1,
				choices = { "C2_Marksman", "C5_Relay", "C6_Coolant" },
				remainingSeconds = 9.5,
				upcomingBossArchetype = "Blitz",
			}

			local coolantEnergyCost = GameConfig.getUnitDef("C6_Coolant").energyCost
			state.tiles[1] = makeTile("C1_Trooper", 3)
			state.tiles[4] =
				makeTile("C6_Coolant", 2, { coolantEnergyCost * 0.2, coolantEnergyCost * 0.8 })
			state.tileSilences[13] = 2.5
			state.tileSlows[14] = { remaining = 2.0, slowAmount = 0.35 }
			table.insert(state.enemies, {
				id = 99,
				enemyId = "MOB_Bounty",
				hp = 100,
				maxHp = 100,
				shield = 0,
				maxShield = 0,
				baseSpeed = 4,
				totalDistanceTraveled = 5,
				killGold = 0,
				mobCapWeight = 0,
				isBoss = true,
				isBounty = true,
				specialization = "Shielded",
				debuffs = {
					woundedStacks = 0,
					woundedTimer = 0,
					chillSlow = 0,
					chillStacks = 0,
					chillTimer = 0,
					freezeTimer = 0,
					freezeShatterDamage = 0,
					freezeCritChance = 0,
					freezeCritMult = 1,
					acidStacks = 0,
					acidDps = 0,
					acidCritChance = 0,
					acidCritMult = 1,
					acidTimer = 0,
					burnDps = 0,
					burnCritChance = 0,
					burnCritMult = 1,
					burnTimer = 0,
					stunTimer = 0,
					rootTimer = 0,
					hardCcDrCount = 0,
					rootDrCount = 0,
				},
			})
			table.insert(state.enemies, {
				id = 100,
				enemyId = "MOB_Drone",
				hp = 50,
				maxHp = 50,
				shield = 0,
				maxShield = 0,
				baseSpeed = 14,
				totalDistanceTraveled = 8,
				killGold = 3,
				mobCapWeight = 1,
				isBoss = false,
				specialization = "Basic",
				debuffs = {
					woundedStacks = 0,
					woundedTimer = 0,
					chillSlow = 0,
					chillStacks = 0,
					chillTimer = 0,
					freezeTimer = 0,
					freezeShatterDamage = 0,
					freezeCritChance = 0,
					freezeCritMult = 1,
					acidStacks = 0,
					acidDps = 0,
					acidCritChance = 0,
					acidCritMult = 1,
					acidTimer = 0,
					burnDps = 0,
					burnCritChance = 0,
					burnCritMult = 1,
					burnTimer = 0,
					stunTimer = 0,
					rootTimer = 0,
					hardCcDrCount = 0,
					rootDrCount = 0,
				},
			})
			table.insert(state.enemies, {
				id = 101,
				enemyId = "MOB_Jammer",
				hp = 90,
				maxHp = 90,
				shield = 30,
				maxShield = 30,
				baseSpeed = 14,
				totalDistanceTraveled = 12,
				killGold = 6,
				mobCapWeight = 2,
				isBoss = false,
				isElite = true,
				jammerTelegraphRemaining = 1.0,
				jammerTelegraphDuration = 1.5,
				jammerTelegraphTiles = { 15 },
				specialization = "Disruptor",
				debuffs = {
					woundedStacks = 0,
					woundedTimer = 0,
					chillSlow = 0,
					chillStacks = 0,
					chillTimer = 0,
					freezeTimer = 0,
					freezeShatterDamage = 0,
					freezeCritChance = 0,
					freezeCritMult = 1,
					acidStacks = 0,
					acidDps = 0,
					acidCritChance = 0,
					acidCritMult = 1,
					acidTimer = 0,
					burnDps = 0,
					burnCritChance = 0,
					burnCritMult = 1,
					burnTimer = 0,
					stunTimer = 0,
					rootTimer = 0,
					hardCcDrCount = 0,
					rootDrCount = 0,
				},
			})

			local castRes = AvatarClassLogic.castActiveSkill(state)
			check.is_true(castRes.ok)
			table.insert(state.trackZones, {
				id = 42,
				kind = "FrostPocket",
				x = -12.5,
				z = 7.25,
				radius = 5.5,
				remaining = 3.25,
				slowPercent = 0.25,
				slowDuration = 1.5,
			})
			table.insert(state.trackZones, {
				id = 43,
				kind = "FrostPocket",
				x = 1,
				z = 1,
				radius = 4,
				remaining = 0,
				slowPercent = 0.2,
				slowDuration = 1,
			})

			local payload = MatchViewCodec.encodeSnapshot(state)
			local view = MatchViewCodec.decodeSnapshot(payload)

			check.is_true(view.synced)
			check.equal(view.status, "Active")
			check.equal(view.endReason, "None")
			check.equal(view.wave, 15)
			check.equal(view.maxWaves, GameConfig.MAX_WAVES)
			check.equal(view.chapter, 2)
			check.equal(view.upcomingBossArchetype, "Swarm")
			check.equal(view.upcomingBossWave, 20)
			check.equal(view.bossTimerRemaining, 12.5)
			check.equal(view.bossTimerMax, 45)
			check.is_true(view.draftActive)
			check.equal(view.draftRemainingSeconds, 9.5)
			check.equal(#view.draftChoices, 3)
			check.equal(view.draftChoices[1], "C2_Marksman")
			check.equal(view.draftChoices[2], "C5_Relay")
			check.equal(view.draftChoices[3], "C6_Coolant")
			check.equal(view.bountyTier, 2)
			check.is_true(view.bountyActive)
			check.equal(view.bountyCooldown, 0)
			check.equal(view.bountyTimerRemaining, 11.25)
			check.equal(
				view.missionsCompletedMask,
				BountyMissionLogic.computeCompletedMissionMask(state)
			)
			check.equal(view.missionTotalCount, #GameConfig.IN_MATCH_MISSIONS)
			check.equal(view.avatarClassId, "Broker")
			check.equal(view.avatarTileIndex, 6)
			check.equal(view.avatarSkillCooldown, GameConfig.getClassDef("Broker").cooldownSeconds)
			check.equal(
				view.avatarSkillCooldownMax,
				GameConfig.getClassDef("Broker").cooldownSeconds
			)
			check.equal(view.elapsedSeconds, 210.5)
			check.equal(view.nextWaveCountdown, 4.25)
			check.equal(view.overflowCountdown, 2.5)
			check.equal(view.gold, 340)
			check.equal(view.dice, 28)
			check.equal(view.diceGeneratorProgress, 0.625)
			check.equal(view.upgrades.DiceGenerator, 2)
			check.equal(view.upgrades.SummonOdds, 1)
			check.equal(view.upgrades.BaseDamage, 3)
			check.equal(view.upgrades.HighTierDamage, 1)
			check.equal(view.aliveMobs, 3)
			check.equal(view.mobCap, GameConfig.MOB_CAP)
			check.equal(view.boardUnits, 5)
			check.equal(view.boardUnitCap, state.boardUnitCap)
			check.equal(view.silencedTilesMask, bit32.lshift(1, 12))
			check.equal(view.slowedTilesMask, bit32.lshift(1, 13))
			check.equal(view.telegraphedTilesMask, bit32.lshift(1, 14))

			local t1 = view.tiles[1]
			check.is_true(t1 ~= nil)
			if t1 ~= nil then
				check.equal(t1.unitId, "C1_Trooper")
				check.equal(t1.count, 3)
				check.equal(t1.leadEnergyRatio, 0)
				check.equal((t1 :: any).units, nil)
			end

			local t4 = view.tiles[4]
			check.is_true(t4 ~= nil)
			if t4 ~= nil then
				check.equal(t4.unitId, "C6_Coolant")
				check.equal(t4.count, 2)
				check.is_true(math.abs(t4.leadEnergyRatio - 0.8) < 1e-5)
				check.equal((t4 :: any).units, nil)
			end

			check.equal(#view.trackZones, 2)
			check.equal(view.trackZones[1].kind, "BountyZone")
			check.equal(view.trackZones[1].radius, GameConfig.BROKER_ZONE_RADIUS)
			check.equal(view.trackZones[1].remaining, GameConfig.BROKER_ZONE_DURATION)
			check.equal(view.trackZones[2].id, 42)
			check.equal(view.trackZones[2].kind, "FrostPocket")
			check.equal(view.trackZones[2].x, -12.5)
			check.equal(view.trackZones[2].z, 7.25)
			check.equal(view.trackZones[2].radius, 5.5)
			check.equal(view.trackZones[2].remaining, 3.25)

			-- MatchView must satisfy MatchReadView directly without casts
			check.equal(MatchLogic.getTotalBoardUnits(view), MatchLogic.getTotalBoardUnits(state))
			check.equal(MatchLogic.isBoardFull(view), MatchLogic.isBoardFull(state))
			check.equal(MatchLogic.hasAnySummonSlot(view), MatchLogic.hasAnySummonSlot(state))
			check.equal(MatchLogic.canSummon(view), MatchLogic.canSummon(state))
			check.equal(MatchLogic.canMergeTile(view, 1), MatchLogic.canMergeTile(state, 1))
			check.equal(
				MatchLogic.canPeelRerollTile(view, 1),
				MatchLogic.canPeelRerollTile(state, 1)
			)
			check.equal(MatchLogic.getUpgradeLevel(view, "BaseDamage"), 3)
			check.equal(
				MatchLogic.canPurchaseUpgrade(view, "BaseDamage"),
				MatchLogic.canPurchaseUpgrade(state, "BaseDamage")
			)
		end
	)

	test.case(
		"MatchSession replicates Broker BountyZone and dirties snapshot when trackZones clear",
		function()
			local session = MatchSession.create({
				classId = "Broker",
				snapshotSyncInterval = 10,
			})
			local state = MatchSession.getState(session)
			state.nextWaveCountdown = 100

			local castOut = MatchSession.dispatch(session, { kind = "CastAvatarSkill" })
			check.is_true(castOut.result.ok)
			check.is_true(castOut.snapshotDirty)

			local view1 = MatchViewCodec.decodeSnapshot(MatchSession.getSnapshot(session))
			check.equal(#view1.trackZones, 1)
			check.equal(view1.trackZones[1].kind, "BountyZone")
			check.equal(view1.trackZones[1].radius, GameConfig.BROKER_ZONE_RADIUS)
			check.equal(view1.trackZones[1].remaining, GameConfig.BROKER_ZONE_DURATION)

			-- Stepping while zone remains active does not unnecessarily dirty throttled snapshot
			state.trackZones[1].remaining = 0.2
			state.diceGeneratorProgress = 0
			local midStep = MatchSession.step(session, 0.1)
			check.equal(midStep.gainedDice, 0)
			check.is_false(midStep.snapshotDirty)

			-- Stepping past expiration clears zone and dirties snapshot immediately
			local expireStep = MatchSession.step(session, 0.15)
			check.equal(expireStep.gainedDice, 0)
			check.is_true(expireStep.snapshotDirty)

			local view2 = MatchViewCodec.decodeSnapshot(MatchSession.getSnapshot(session))
			check.equal(#view2.trackZones, 0)
		end
	)
end)

return nil
