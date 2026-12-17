# 05: Mothership Breach Solo Campaign Core (20–30-Wave Chapters)

**What to build:** Implement the **Mothership Breach** solo main progression campaign engine: curated fixed-difficulty `20–30`-wave (`5–7` min) Chapters with accelerated early Dice/economy pacing, first-time clear Gems/unlock crediting, normal replay battle rewards, Profile Level unlock hooks, and server-level First-Clear / Server-Wide Buff event seams.

**Blocked by:** 02 (`8` Core Enemies & 3-Layer Modular Enemy Engine), 03 (`4` Mini-Bosses & `4` Chapter Bosses), Core Vertical Slice `09` (Profile Wallet/Progression RPCs)

**Status:** ready-for-agent

**Design Refs:** `docs/design/multiplayer/game-modes.md`, `docs/design/match-flow/wave-structure.md`, `docs/design/match-flow/enemy-modifiers.md`, `docs/design/core/save-schema-and-persistence.md`

- [ ] Add a data-driven `BreachChapterCatalog.luau` defining starter curated Chapters (`Chapter 1–10` fixtures ready for numeric tuning) with wave count (`20–30`), accelerated economy preset, active `MOD_*` modifiers, featured Mini-Boss/Chapter Boss, and first-time clear reward bundle (Gems + progression mats + unlock tags).
- [ ] Extend `MatchSession.luau` / `SessionService.luau` to launch `MothershipBreach` runs using the selected Chapter's wave cap, accelerated Dice/Gold opener, and fixed Boss cadence without duplicating core combat code.
- [ ] Track `highestBreachChapterCleared` and claimed milestone flags in `PlayerProfile.luau` (safe schema migration if needed) so first-time clears award premium Gem/unlock bundles once while replays grant standard end-of-match rewards.
- [ ] Wire a clean server-side `FirstClearAnnouncement` / `ServerBuffService` hook (local server event now, ready for `MessagingService` later) and connect the Sky-Carrier HQ **North Breach Pier** station UI to launch unlocked Chapters.
- [ ] Add offline Lune unit tests covering Chapter unlock gating, accelerated economy ticks, first-clear vs. replay idempotency, and Profile persistence; `bash scripts/verify.sh` passes green.
