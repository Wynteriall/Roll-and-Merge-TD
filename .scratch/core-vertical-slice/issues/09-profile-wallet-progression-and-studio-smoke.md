# 09: 2x Rewards Entitlements, Wallet/Class Persistence RPCs & Studio Smoke Check

**What to build:** Complete the playable meta-persistence loop on top of the merged `PlayerProfile` / `ProfileService` foundation: enforce server-authoritative **2x Rewards** eligibility (Weekend Free 2x, weekday `doubleTickets` consumption, Roblox Premium, Permanent Coalition Pass), expose live Profile Level/XP & Wallet display in the End-of-Match overlay, wire Class selection persistence RPCs, and verify the live Roblox Studio Play Solo persistence round-trip.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Server computes **2x Rewards** eligibility authoritatively per match (automatic on UTC weekends, active Roblox Premium membership, or owned Permanent Coalition Pass; otherwise consumes `1` weekday `doubleTickets` if opted in and eligible at Wave 5+) and passes the exact multiplier into `MatchRewards.calculateRewards` and `MatchEndOverlay` display.
- [ ] Weekday `doubleTickets` refresh cleanly to `3` on a new UTC weekday reset without wiping earned bonus tickets above base allowance.
- [ ] Client can switch active starter class (`Tactician` / `Breaker` / `Broker`) via validated Blink RPC, persisting immediately in `PlayerProfile.selectedClassId` and syncing via `ProfileSummary`.
- [ ] `MatchEndOverlay` reflects updated Profile Level/XP progress bar and live persisted Wallet totals from `profileSummaryAtom` (with companion UI Story updates).
- [ ] Offline Lune unit tests verify weekend/weekday ticket rules, Premium + Coalition Pass stacking, Class selection validation, and ProfileSummary updates; `bash scripts/verify.sh` passes green.
- [ ] **Human / Studio Checkpoint:** 10-second Roblox Studio Play Solo smoke test confirms `UserInputService` device bucket detection, settings change + rejoin hydration, and end-of-match reward persistence in `PlayerData_Dev_v1`.
