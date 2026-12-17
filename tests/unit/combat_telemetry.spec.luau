--!strict

local frktest = require("../vendor/frktest/frktest")
local AvatarClassLogic = require("../../src/shared/Modules/AvatarClassLogic")
local BountyMissionLogic = require("../../src/shared/Modules/BountyMissionLogic")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local CombatTelemetry = require("../../src/shared/Modules/CombatTelemetry")
local EnemyFactory = require("../../src/shared/Modules/MatchInternal/EnemyFactory")
local MatchLogic = require("../../src/shared/Modules/MatchLogic")
local MatchSession = require("../../src/shared/Modules/MatchSession")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local TrackGeometry = require("../../src/shared/Modules/TrackGeometry")

local test = frktest.test
local check = frktest.assert.check

type MatchState = MatchTypes.MatchState
type TelemetrySourceId = MatchTypes.TelemetrySourceId
type UnitId = MatchTypes.UnitId

local function placeUnit(
	state: MatchState,
	tileIdx: number,
	unitId: UnitId,
	count: number,
	level: number?
): ()
	local units = {}
	for _ = 1, count do
		table.insert(units, MatchLogic.createUnitInstance(level))
	end
	state.tiles[tileIdx] = {
		unitId = unitId,
		count = count,
		units = units,
	}
	MatchLogic.markAurasDirty(state)
end

test.suite("CombatTelemetry", function()
	test.case(
		"normalizes damage shares to 100%, computes DPS, and handles zero-damage cleanly",
		function()
			local t = CombatTelemetry.createState()
			local emptySnap = CombatTelemetry.buildSnapshot(t, "FullMatch")
			check.equal(emptySnap.totalDamage, 0)
			check.equal(#emptySnap.entries, 0)

			CombatTelemetry.stepTime(t, 10, false)
			CombatTelemetry.recordDamage(t, "C1_Trooper" :: TelemetrySourceId, 300, 0, false, true)
			CombatTelemetry.recordDamage(
				t,
				"C4_Scatter" :: TelemetrySourceId,
				700,
				200,
				true,
				false
			)

			local snap = CombatTelemetry.buildSnapshot(t, "FullMatch")
			check.equal(snap.totalDamage, 1000)
			check.equal(snap.elapsedSeconds, 10)
			check.equal(#snap.entries, 2)

			local sumShare = snap.entries[1].damageSharePct + snap.entries[2].damageSharePct
			check.is_true(math.abs(sumShare - 100) < 0.01)
			check.equal(snap.entries[1].sourceId, "C4_Scatter")
			check.is_true(math.abs(snap.entries[1].dps - 70) < 0.01)
			check.equal(snap.entries[1].bossDamage, 700)
			check.equal(snap.entries[1].shieldDamage, 200)
			check.equal(snap.entries[2].kills, 1)
		end
	)

	test.case(
		"isolates CurrentWave, CurrentBoss, and FullMatch windows and resets cleanly",
		function()
			local t = CombatTelemetry.createState()
			CombatTelemetry.beginWave(t, 1)
			CombatTelemetry.stepTime(t, 4, false)
			CombatTelemetry.recordDamage(t, "C1_Trooper" :: TelemetrySourceId, 200, 0, false, true)

			CombatTelemetry.beginWave(t, 2)
			CombatTelemetry.beginBossEncounter(t)
			CombatTelemetry.stepTime(t, 5, true)
			CombatTelemetry.recordDamage(
				t,
				"C2_Marksman" :: TelemetrySourceId,
				500,
				150,
				true,
				false
			)
			CombatTelemetry.recordDebuff(t, "C2_Marksman" :: TelemetrySourceId, 4, 16)

			-- Boss defeated: retain CurrentBoss breakdown until next boss encounter
			CombatTelemetry.stepTime(t, 3, false)
			CombatTelemetry.recordDamage(t, "C1_Trooper" :: TelemetrySourceId, 100, 0, false, false)

			local waveSnap = CombatTelemetry.buildSnapshot(t, "CurrentWave")
			check.equal(waveSnap.elapsedSeconds, 8)
			check.equal(waveSnap.totalDamage, 600)

			local bossSnap = CombatTelemetry.buildSnapshot(t, "CurrentBoss")
			check.equal(bossSnap.elapsedSeconds, 5)
			check.equal(bossSnap.totalDamage, 500)
			check.equal(#bossSnap.entries, 1)
			check.equal(bossSnap.entries[1].sourceId, "C2_Marksman")
			check.equal(bossSnap.entries[1].debuffHits, 4)

			local fullSnap = CombatTelemetry.buildSnapshot(t, "FullMatch")
			check.equal(fullSnap.elapsedSeconds, 12)
			check.equal(fullSnap.totalDamage, 800)

			CombatTelemetry.resetAll(t)
			local resetSnap = CombatTelemetry.buildSnapshot(t, "FullMatch")
			check.equal(resetSnap.elapsedSeconds, 0)
			check.equal(resetSnap.totalDamage, 0)
			check.equal(#resetSnap.entries, 0)
		end
	)

	test.case("sorts across all 4 role views and round-trips Blink wire payload", function()
		local mock = CombatTelemetry.createMockSnapshot("FullMatch")
		local encoded = CombatTelemetry.encodeSnapshot(mock)
		local decoded = CombatTelemetry.decodeSnapshot(encoded)

		check.equal(decoded.window, "FullMatch")
		check.equal(decoded.scope, "Mine")
		check.is_true(decoded.totalDamage > 0)
		check.equal(#decoded.entries, #mock.entries)

		local byBoss = CombatTelemetry.sortEntriesForRole(decoded.entries, "BossShield")
		check.equal(byBoss[1].sourceId, "R6_Arc")

		local bySupport = CombatTelemetry.sortEntriesForRole(decoded.entries, "SupportControl")
		check.is_true(
			bySupport[1].sourceId == "C5_Relay"
				or bySupport[1].sourceId == "R4_Capacitor"
				or bySupport[1].sourceId == "C2_Marksman"
		)

		local byEco = CombatTelemetry.sortEntriesForRole(decoded.entries, "EconomyUtility")
		check.is_true(byEco[1].sourceId == "C3_Collector" or byEco[1].sourceId == "Avatar_Broker")
	end)

	test.case(
		"records live CombatLogic hits, shield/boss damage, debuffs, energy, auras, and economy procs",
		function()
			local state = MatchLogic.createInitialState("Breaker")
			state.wave = 5
			state.nextWaveCountdown = 99
			placeUnit(state, 15, "C1_Trooper", 1, 1)
			placeUnit(state, 14, "C2_Marksman", 1, 1)
			placeUnit(state, 16, "C3_Collector", 1, 1)
			placeUnit(state, 13, "C5_Relay", 1, 1)
			placeUnit(state, 9, "R4_Capacitor", 1, 6)

			-- Spawn a shielded boss on the track nearest to C3_Collector (tile 16, Short range)
			local collectorPos = TrackGeometry.getTilePosition("Active", 16, state.boardLayout)
			local bossDist = 0
			local bestDistSq = math.huge
			for d = 0, math.floor(TrackGeometry.getLoopLength(state.boardLayout)), 1 do
				local p = TrackGeometry.sampleTrackPosition(d, state.boardLayout)
				local dSq = (p.x - collectorPos.x) ^ 2 + (p.z - collectorPos.z) ^ 2
				if dSq < bestDistSq then
					bestDistSq = dSq
					bossDist = d
				end
			end
			local boss = EnemyFactory.spawnEnemy(state, {
				enemyId = "MOB_Aegis",
				hp = 5000,
				shield = 1000,
				baseSpeed = 0,
				totalDistanceTraveled = bossDist,
				killGold = 10,
				isBoss = true,
				isMiniBoss = true,
			})
			state.activeBossEnemyId = boss.id
			state.bossTimerRemaining = 45
			state.bossTimerMax = 45
			CombatTelemetry.beginBossEncounter(state.telemetry)

			local deterministicRng = function(): number
				return 0.05
			end

			-- Cast Breaker Active Skill (Shield Crack + Wounded) and step combat
			local castRes = AvatarClassLogic.castActiveSkill(state)
			check.is_true(castRes.ok)

			for _ = 1, 32 do
				CombatLogic.step(state, 0.25, deterministicRng)
			end

			local snap = CombatTelemetry.buildSnapshot(state.telemetry, "FullMatch")
			local byId: { [string]: MatchTypes.TelemetryEntryView } = {}
			for _, entry in ipairs(snap.entries) do
				byId[entry.sourceId] = entry
			end

			local trooper = byId["C1_Trooper"]
			check.not_nil(trooper)
			if trooper ~= nil then
				check.is_true(trooper.totalDamage > 0)
				check.is_true(trooper.bossDamage > 0)
			end

			local marksman = byId["C2_Marksman"]
			check.not_nil(marksman)
			if marksman ~= nil then
				check.is_true(marksman.debuffHits > 0)
				check.is_true(marksman.debuffUptimeSeconds > 0)
			end

			local collector = byId["C3_Collector"]
			check.not_nil(collector)
			if collector ~= nil then
				check.is_true(collector.goldGenerated > 0)
			end

			local relay = byId["C5_Relay"]
			check.not_nil(relay)
			if relay ~= nil then
				check.is_true(relay.auraUptimeSeconds > 0)
			end

			local breaker = byId["Avatar_Breaker"]
			check.not_nil(breaker)
			if breaker ~= nil then
				check.equal(breaker.skillCasts, 1)
				check.is_true(breaker.shieldDamage > 0)
				check.is_true(breaker.debuffHits > 0)
			end

			local cap = byId["R4_Capacitor"]
			check.not_nil(cap)
			if cap ~= nil then
				check.is_true(cap.energyGranted > 0 or cap.skillCasts > 0)
			end

			-- Also verify Bounty spawn resets CurrentBoss window cleanly
			state.activeBossEnemyId = nil
			state.bossTimerRemaining = 0
			state.bountyCooldownRemaining = 0
			local bountyRes = BountyMissionLogic.triggerBounty(state)
			check.is_true(bountyRes.ok)
			local postBountyBossSnap = CombatTelemetry.buildSnapshot(state.telemetry, "CurrentBoss")
			check.equal(postBountyBossSnap.totalDamage, 0)
		end
	)

	test.case(
		"MatchSession throttles telemetry updates to 1 Hz while subscribed and pushes final FullMatch report on end",
		function()
			local session = MatchSession.create({
				rng = function(): number
					return 0.1
				end,
			})

			-- Unsubscribed: telemetryDirty stays false across regular steps
			local step1 = MatchSession.step(session, 0.5)
			check.is_false(step1.telemetryDirty)
			local step2 = MatchSession.step(session, 0.6)
			check.is_false(step2.telemetryDirty)

			-- Subscribing triggers an immediate telemetry push
			local subOut = MatchSession.dispatch(session, {
				kind = "SetTelemetrySubscription",
				enabled = true,
				window = "CurrentWave",
				scope = "Mine",
			})
			check.is_true(subOut.result.ok)
			check.is_true(subOut.telemetryDirty)

			-- Sub-second step stays quiet, crossing 1.0s dirties telemetry
			local subStepA = MatchSession.step(session, 0.4)
			check.is_false(subStepA.telemetryDirty)
			local subStepB = MatchSession.step(session, 0.7)
			check.is_true(subStepB.telemetryDirty)

			-- Unsubscribe and force match end -> forces final FullMatch telemetryDirty push
			MatchSession.dispatch(session, {
				kind = "SetTelemetrySubscription",
				enabled = false,
				window = "CurrentWave",
				scope = "Mine",
			})
			local state = MatchSession.getState(session)
			state.wave = 50
			state.pendingWaveSpawns = 0
			table.clear(state.enemies)
			local endStep = MatchSession.step(session, 0.1)
			check.is_true(endStep.step ~= nil and endStep.step.wonNow)
			check.is_true(endStep.telemetryDirty)
			local finalPayload = MatchSession.getTelemetrySnapshot(session, "FullMatch")
			check.equal(finalPayload.Window, "FullMatch")
		end
	)
end)
