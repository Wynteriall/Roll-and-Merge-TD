--!strict

local frktest = require("../vendor/frktest/frktest")
local CombatLogic = require("../../src/shared/Modules/CombatLogic")
local GameConfig = require("../../src/shared/Modules/GameConfig")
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

type MemoryAdapter = {
	session: MatchSession.Session,
	snapshots: { MatchSession.MatchSnapshot },
	enemyFrames: { MatchSession.EnemyFrame },
	shotBatches: { { MatchTypes.ShotEvent } },
	rewards: { MatchSession.MatchRewardBreakdown },
	dispatch: (cmd: MatchSession.MatchCommand) -> MatchSession.DispatchOutput,
	step: (dt: number) -> MatchSession.StepOutput,
}

local function createMemoryAdapter(config: MatchSession.SessionConfig?): MemoryAdapter
	local session = MatchSession.create(config)
	local snapshots: { MatchSession.MatchSnapshot } = { MatchSession.getSnapshot(session) }
	local enemyFrames: { MatchSession.EnemyFrame } = { MatchSession.getEnemyFrame(session) }
	local shotBatches: { { MatchTypes.ShotEvent } } = {}
	local rewards: { MatchSession.MatchRewardBreakdown } = {}

	local function record(output: MatchSession.DispatchOutput | MatchSession.StepOutput): ()
		if output.rewardsToCredit ~= nil then
			table.insert(rewards, output.rewardsToCredit)
		end
		if #output.shots > 0 then
			table.insert(shotBatches, output.shots)
		end
		if output.snapshotDirty then
			table.insert(snapshots, MatchSession.getSnapshot(session))
		end
		if output.enemiesDirty then
			table.insert(enemyFrames, MatchSession.getEnemyFrame(session))
		end
	end

	return {
		session = session,
		snapshots = snapshots,
		enemyFrames = enemyFrames,
		shotBatches = shotBatches,
		rewards = rewards,
		dispatch = function(cmd: MatchSession.MatchCommand): MatchSession.DispatchOutput
			local out = MatchSession.dispatch(session, cmd)
			record(out)
			return out
		end,
		step = function(dt: number): MatchSession.StepOutput
			local out = MatchSession.step(session, dt)
			record(out)
			return out
		end,
	}
end

test.suite("MatchSession", function()
	test.case(
		"routes commands cleanly, ignores failed dispatches, and keeps snapshot and query in sync",
		function()
			local adapter = createMemoryAdapter({
				classId = "Tactician",
				rng = makeConstRng(0.0),
			})
			local initialSnapCount = #adapter.snapshots
			local initialFrameCount = #adapter.enemyFrames

			local q0 = MatchSession.query(adapter.session)
			check.equal(q0.status, "Active")
			check.equal(q0.dice, GameConfig.STARTING_DICE)
			check.equal(q0.avatarClassId, "Tactician")
			check.equal(q0.avatarTileIndex, GameConfig.AVATAR_DEFAULT_TILE)
			check.is_true(q0.canSummon)
			check.is_false(q0.rewardsCredited)

			-- Failed move from empty tile must NOT dirty snapshot or enemies
			local badMove = adapter.dispatch({
				kind = "MoveOrSwapTile",
				fromTile = 1,
				toTile = 2,
			})
			check.is_false(badMove.result.ok)
			check.is_false(badMove.snapshotDirty)
			check.is_false(badMove.enemiesDirty)
			check.equal(#adapter.snapshots, initialSnapCount)
			check.equal(#adapter.enemyFrames, initialFrameCount)

			-- Valid Summon dirties snapshot (not enemies) and populates snapshot Tiles
			local summonOut = adapter.dispatch({ kind = "Summon" })
			check.is_true(summonOut.result.ok)
			check.is_true(summonOut.snapshotDirty)
			check.is_false(summonOut.enemiesDirty)
			check.equal(#adapter.snapshots, initialSnapCount + 1)

			local latestSnap = adapter.snapshots[#adapter.snapshots]
			check.equal(latestSnap.BoardUnits, 1)
			check.equal(#latestSnap.Tiles, 1)
			check.equal(latestSnap.Tiles[1].UnitId, "C1_Trooper")

			-- PurchaseUpgrade routes cleanly
			local state = MatchSession.getState(adapter.session)
			state.gold = 500
			local upgOut = adapter.dispatch({
				kind = "PurchaseUpgrade",
				track = "BaseDamage",
			})
			check.is_true(upgOut.result.ok)
			check.is_true(upgOut.snapshotDirty)
			check.equal(adapter.snapshots[#adapter.snapshots].BaseDamageLevel, 2)

			-- PeelRerollTile and SellTileUnit update board and dirty auras
			local peelOut = adapter.dispatch({ kind = "PeelRerollTile", tileIndex = 1 })
			check.is_true(peelOut.result.ok)
			check.is_true(state.aurasDirty)

			local sellOut = adapter.dispatch({ kind = "SellTileUnit", tileIndex = 1 })
			check.is_true(sellOut.result.ok)
			check.is_true(state.aurasDirty)
			check.equal(MatchSession.query(adapter.session).boardUnits, 0)
		end
	)

	test.case(
		"TriggerBounty and CastAvatarSkill dirty EnemyFrame immediately via adapter",
		function()
			-- 1. TriggerBounty + Tactician CastAvatarSkill
			local tactAdapter = createMemoryAdapter({
				classId = "Tactician",
				rng = makeConstRng(0.5),
			})
			local tactState = MatchSession.getState(tactAdapter.session)
			tactState.wave = 2
			tactState.nextWaveCountdown = 100

			local bountyOut = tactAdapter.dispatch({ kind = "TriggerBounty" })
			check.is_true(bountyOut.result.ok)
			check.is_true(bountyOut.snapshotDirty)
			check.is_true(bountyOut.enemiesDirty)

			local frame1 = tactAdapter.enemyFrames[#tactAdapter.enemyFrames]
			check.equal(#frame1.Enemies, 1)
			check.is_true(frame1.Enemies[1].IsBoss)
			tactState.enemies[1].totalDistanceTraveled = 25

			local castTact = tactAdapter.dispatch({ kind = "CastAvatarSkill" })
			check.is_true(castTact.result.ok)
			check.is_true(castTact.snapshotDirty)
			check.is_true(castTact.enemiesDirty)

			local frame2 = tactAdapter.enemyFrames[#tactAdapter.enemyFrames]
			check.is_true(frame2.Enemies[1].Distance < 25)
			check.is_true(
				bit32.band(frame2.Enemies[1].DebuffMask, MatchTypes.DebuffFlags.ROOT) ~= 0
			)

			-- 2. Breaker CastAvatarSkill clamps Wounded stacks via DebuffRules
			local breakerAdapter = createMemoryAdapter({ classId = "Breaker" })
			local breakerState = MatchSession.getState(breakerAdapter.session)
			breakerState.wave = 5
			breakerState.nextWaveCountdown = 100
			breakerAdapter.dispatch({ kind = "TriggerBounty" })
			breakerState.enemies[1].debuffs.woundedStacks = GameConfig.WOUNDED_MAX_STACKS
			local castBreaker = breakerAdapter.dispatch({ kind = "CastAvatarSkill" })
			check.is_true(castBreaker.result.ok)
			check.is_true(castBreaker.enemiesDirty)
			check.equal(
				breakerState.enemies[1].debuffs.woundedStacks,
				GameConfig.WOUNDED_MAX_STACKS
			)
			check.is_true(
				bit32.band(
					breakerAdapter.enemyFrames[#breakerAdapter.enemyFrames].Enemies[1].DebuffMask,
					MatchTypes.DebuffFlags.WOUNDED
				) ~= 0
			)
		end
	)

	test.case(
		"centralizes aura dirtying and mission auto-evaluation across dispatch and mid-step placements",
		function()
			-- 1. MoveOrSwapTile combining 2 + 1 -> 3 auto-evaluates triple_stack mission
			local adapter = createMemoryAdapter({ rng = makeConstRng(0.25) })
			local state = MatchSession.getState(adapter.session)
			state.tiles[1] = makeTile("C5_Relay", 2)
			state.tiles[2] = makeTile("C5_Relay", 1)
			state.aurasDirty = false

			local combineOut = adapter.dispatch({
				kind = "MoveOrSwapTile",
				fromTile = 2,
				toTile = 1,
			})
			check.is_true(combineOut.result.ok)
			check.is_true(state.aurasDirty)
			check.is_true(state.completedMissions["triple_stack"] == true)
			check.equal(#combineOut.newlyCompletedMissions, 1)
			check.equal(combineOut.newlyCompletedMissions[1], "triple_stack")

			-- 2. MoveAvatar cleanses tile silence and dirties auras
			CombatLogic.applyTileSilence(state, 5, 5.0)
			state.aurasDirty = false
			local moveAvatarOut = adapter.dispatch({ kind = "MoveAvatar", tileIndex = 5 })
			check.is_true(moveAvatarOut.result.ok)
			check.is_true(state.aurasDirty)
			check.equal(state.tileSilences[5], nil)

			-- 3. Mid-step Mini-Boss enhanced pull & Draft timeout auto-pick auto-evaluate missions and dirty auras
			local stepAdapter = createMemoryAdapter({ rng = makeConstRng(0.5) })
			local stepState = MatchSession.getState(stepAdapter.session)
			stepState.wave = 4
			stepState.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				stepAdapter.step(0.5)
			end
			stepState.tiles[1] = makeTile("C1_Trooper", 1)
			stepState.tiles[2] = makeTile("C3_Collector", 1)
			stepState.tiles[3] = makeTile("C4_Scatter", 1)
			stepState.tiles[4] = makeTile("C5_Relay", 1)
			stepState.tiles[5] = makeTile("C2_Marksman", 1)
			local miniBoss = stepState.enemies[10]
			check.is_true(miniBoss ~= nil and miniBoss.isMiniBoss == true)
			miniBoss.hp = 1
			miniBoss.shield = 0
			CombatLogic.applyBurn(miniBoss, 100, 1.0)
			stepState.aurasDirty = false

			-- Chapter 1 Mini-Boss counter pull grants C2_Marksman (already on tile 5 -> becomes x2),
			-- and C6_Coolant completes collect_all_commons if placed via draft timeout below.
			local miniKillOut = stepAdapter.step(0.1)
			check.is_true(miniKillOut.step ~= nil and miniKillOut.step.miniBossRewardUnitId ~= nil)
			check.is_true(stepState.aurasDirty)

			-- Draft timeout auto-pick places missing C6_Coolant and auto-completes collect_all_commons
			stepState.pendingDraft = {
				chapter = 1,
				choices = { "C6_Coolant", "C1_Trooper", "C4_Scatter" },
				remainingSeconds = 0.2,
				upcomingBossArchetype = "Blitz",
			}
			stepState.aurasDirty = false
			local draftStepOut = stepAdapter.step(0.5)
			check.equal(stepState.pendingDraft, nil)
			check.is_true(stepState.aurasDirty)
			check.is_true(stepState.completedMissions["collect_all_commons"] == true)
			check.equal(#draftStepOut.newlyCompletedMissions, 1)
			check.equal(draftStepOut.newlyCompletedMissions[1], "collect_all_commons")
		end
	)

	test.case(
		"enforces rewardsCredited idempotency on defeat and victory and resets cleanly on RestartMatch",
		function()
			-- 1. Wave 10 BossTimer defeat emits rewards exactly once
			local lossAdapter = createMemoryAdapter({
				classId = "Broker",
				doubleRewards = true,
				rng = makeConstRng(0.5),
			})
			local lossState = MatchSession.getState(lossAdapter.session)
			lossState.wave = 9
			lossState.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				lossAdapter.step(0.5)
			end
			check.equal(lossState.wave, 10)
			lossState.nextWaveCountdown = 999

			local loseStep = lossAdapter.step(GameConfig.CHAPTER_BOSS_TIMER_SECONDS + 1)
			check.is_true(loseStep.step ~= nil and loseStep.step.lostNow)
			check.is_true(loseStep.rewardsToCredit ~= nil)
			check.equal(#lossAdapter.rewards, 1)
			check.equal(lossAdapter.rewards[1].multiplier, 2)
			check.equal(lossAdapter.rewards[1].waveCleared, 10)
			check.is_true(MatchSession.query(lossAdapter.session).rewardsCredited)

			-- Subsequent steps while Lost must NOT double-credit
			local repeatStep = lossAdapter.step(1.0)
			check.equal(repeatStep.rewardsToCredit, nil)
			check.is_false(repeatStep.snapshotDirty)
			check.is_false(repeatStep.enemiesDirty)
			check.equal(#lossAdapter.rewards, 1)

			-- RestartMatch clears rewardsCredited, restores wave 0, and sets both dirty flags
			local restartOut = lossAdapter.dispatch({
				kind = "RestartMatch",
				classId = "Breaker",
			})
			check.is_true(restartOut.result.ok)
			check.is_true(restartOut.snapshotDirty)
			check.is_true(restartOut.enemiesDirty)
			local postRestartQuery = MatchSession.query(lossAdapter.session)
			check.equal(postRestartQuery.status, "Active")
			check.equal(postRestartQuery.wave, 0)
			check.equal(postRestartQuery.avatarClassId, "Breaker")
			check.is_false(postRestartQuery.rewardsCredited)

			-- 2. Wave 50 Victory emits rewards once in restarted session
			local restartState = MatchSession.getState(lossAdapter.session)
			restartState.wave = 49
			restartState.nextWaveCountdown = 0.5
			for _ = 1, 10 do
				lossAdapter.step(0.5)
			end
			for _, enemy in ipairs(restartState.enemies) do
				enemy.hp = 1
				enemy.shield = 0
				CombatLogic.applyBurn(enemy, 100, 1.0)
			end
			local winStep = lossAdapter.step(0.1)
			check.is_true(winStep.step ~= nil and winStep.step.wonNow)
			check.is_true(winStep.rewardsToCredit ~= nil)
			check.equal(#lossAdapter.rewards, 2)
			check.is_true(lossAdapter.rewards[2].isVictory)
			check.equal(lossAdapter.rewards[2].waveCleared, GameConfig.MAX_WAVES)
			check.equal(lossAdapter.step(1.0).rewardsToCredit, nil)
			check.equal(#lossAdapter.rewards, 2)
		end
	)

	test.case(
		"forwards shot batches and throttles periodic snapshot/enemy sync until interval expires",
		function()
			local adapter = createMemoryAdapter({
				snapshotSyncInterval = 0.2,
				enemySyncInterval = 0.2,
				rng = makeConstRng(0.5),
			})
			local state = MatchSession.getState(adapter.session)
			state.tiles[1] = makeTile("C1_Trooper", 1)
			state.wave = 1
			state.nextWaveCountdown = 100
			adapter.dispatch({ kind = "TriggerBounty" })
			local tilePos = TrackGeometry.getTilePosition("Active", 1)
			local nearDist = 0
			local bestDistSq = math.huge
			for d = 0, math.floor(TrackGeometry.getLoopLength()), 1 do
				local p = TrackGeometry.sampleTrackPosition(d)
				local dx = p.x - tilePos.x
				local dz = p.z - tilePos.z
				local dSq = dx * dx + dz * dz
				if dSq < bestDistSq then
					bestDistSq = dSq
					nearDist = d
				end
			end
			state.enemies[1].totalDistanceTraveled = nearDist
			local snapsBefore = #adapter.snapshots
			local framesBefore = #adapter.enemyFrames

			-- Small dt (0.05s) emits shots immediately, while periodic sync stays throttled (< 0.2s)
			local s1 = adapter.step(0.05)
			check.is_true(#s1.shots > 0)
			check.equal(#adapter.shotBatches, 1)
			check.is_false(s1.snapshotDirty)
			check.is_false(s1.enemiesDirty)
			check.equal(#adapter.snapshots, snapsBefore)
			check.equal(#adapter.enemyFrames, framesBefore)

			-- Crossing 0.2s total triggers both Snapshot and EnemyFrame sync
			local s2 = adapter.step(0.16)
			check.is_true(s2.snapshotDirty)
			check.is_true(s2.enemiesDirty)
			check.equal(#adapter.snapshots, snapsBefore + 1)
			check.equal(#adapter.enemyFrames, framesBefore + 1)
		end
	)
end)
