# 07: QoL Benefits, Gem Coalition Pass & Tactical Sandbox AFK Patrol

**What to build:** Implement the locked **QoL Benefits** (`2x` Match Speed/Rewards weekday/weekend tickets, Roblox Premium perks, one-time **Gems-only Permanent Coalition Pass**) and **Tactical Sandbox AFK Patrol** (owned-units `6×3` patrol loadout with Profile-Level rarity slot limits, `24h` offline accumulation cap, and richer Quick Patrol).

**Blocked by:** Core Vertical Slice `09` (Profile Wallet/Progression RPCs)

**Status:** ready-for-agent

**Design Refs:** `docs/design/lobby-and-liveops/retention-and-benefits.md`, `docs/design/core/save-schema-and-persistence.md`

- [ ] Implement pure Luau `RetentionLogic.luau` handling free-weekend `2x` detection, `3` daily weekday combined `2x` tickets, Roblox Premium unlimited weekday `2x` + `+1` Quick Patrol + `+10%` Patrol yield, and one-time **Gem-only Permanent Coalition Pass** purchase (`+2` Quick Patrols + `+20%` Patrol yield, stacks with Premium).
- [ ] Implement pure Luau `AfkPatrolLogic.luau` validating owned-unit `6×3` patrol loadouts against Profile-Level Rarity Slot Limits, computing Calibration power score, capping offline accrual at `24h` (Lobby Gold, Scrolls, Charm Dust, Profile XP), and enforcing Quick Patrol limits (free + Rewarded Video hook + pass perks, **zero Gem buys**).
- [ ] Wire server RPCs in `ProfileService.luau` / `LobbyService.luau` (`blink.blink` updated via `blink blink.blink --yes`) and connect the Sky-Carrier HQ **AFK Patrol** & **Benefits** station panels with companion UI Stories.
- [ ] Add offline Lune unit tests covering weekday/weekend `2x` rules, Coalition Pass idempotent Gem purchase, Premium stacking, `24h` accrual clamping, slot-limit validation, and zero-Gem Quick Patrol guardrails; `bash scripts/verify.sh` passes green.
