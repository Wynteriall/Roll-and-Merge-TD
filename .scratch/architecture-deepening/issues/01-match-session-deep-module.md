# 01: Consolidate Match Orchestration Behind One Deep MatchSession Module

**Priority:** Strong (Top Recommendation) · **Dependency Category:** `ports & adapters`

**What to build:** Consolidate `MatchLogic`, `CombatLogic`, `ChapterLogic`, `BountyMissionLogic`, and `AvatarClassLogic` behind one pure-Luau `MatchSession` module with a narrow interface (`create`, `dispatch`, `step`, `getSnapshot`, `getEnemyFrame`, `query`), turning `src/server/Services/MatchService.luau` into a thin Blink and `ProfileService` adapter.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] Define a pure-Luau `MatchSession` interface (`create`, `dispatch`, `step`, `getSnapshot`, `getEnemyFrame`, `query`) that owns `MatchState` and returns structured sync/reward outputs (`snapshotDirty`, `enemiesDirty`, `shots`, `rewardsToCredit`).
- [x] Move shared internal utilities (`EnemyFactory`, `DebuffRules`, Boss CC DR, `sampleRandom01`, `isValidTileIndex`) behind private internal seams so `BountyMissionLogic.createZeroDebuffs`, duplicate Boss CC DR, duplicate `woundedStacks` clamping, and 3 copies of `sampleRandom01` are eliminated.
- [x] Centralize post-mutation hooks (aura dirtying + `BountyMissionLogic.evaluateMissions`) inside `MatchSession.dispatch` / `step`, removing the 8 scattered manual calls in `MatchLogic.luau` and the 1-line `MatchLogic.resetMatchState` pass-through.
- [x] Shrink `src/server/Services/MatchService.luau` into a thin Blink / `Heartbeat` / `ProfileService` adapter using the `MatchSession` seam cleanly.
- [x] Add offline Lune tests covering full session orchestration (`rewardsCredited` idempotency, command routing, Bounty/Avatar `EnemyFrame` dirtying, and mission auto-evaluation) via an in-memory adapter; `bash scripts/verify.sh` passes green.
