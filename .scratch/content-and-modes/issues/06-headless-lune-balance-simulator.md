# 06: Headless Lune Wave 1–50 & Breach Balance Simulator

**What to build:** Build an offline **Lune headless combat & economy balance simulator** (`scripts/perf/sim_balance.luau` or `tests/sim/`) that runs real `MatchSession` / `CombatLogic` ticks across scripted starter boards to tune Wave `1–50` HP/Shield curves, Mothership Breach pacing, and resolve the two open balance watch-items before Studio playtests.

**Blocked by:** 01 (Remaining `18` Launch Defenders), 02 (`8` Core Enemies & Modular Enemy Engine), 03 (`4` Mini-Bosses & `4` Chapter Bosses)

**Status:** ready-for-agent

**Design Refs:** `docs/design/open-decisions.md` *(numeric balance watch-items)*, `docs/design/match-flow/wave-structure.md`, `docs/design/units-and-meta/unit-roster-and-damage.md`

- [ ] Implement a deterministic seeded Lune simulation runner executing real `MatchSession` / `CombatLogic` logic (zero mocked combat math) for full `50`-wave Co-op runs and `20–30`-wave Breach Chapters.
- [ ] Verify Watch-Item 1: utility-heavy Common openers (`C3_Collector`, `C5_Relay`, `C6_Coolant`) survive Waves `1–5` without bricking early economy.
- [ ] Verify Watch-Item 2: `L2_Barrage` **Cluster Suppression** Root timing does not pin enemies outside front-row `Short`/`Mid` kill zones.
- [ ] Output compact per-wave telemetry (clear time, peak mob count, Overflow risk, DPS by rarity/damage type, Boss clear margin) and apply first-pass curve tuning in `GameConfig.luau` / `EnemyCatalog.luau`.
- [ ] Add a fast deterministic smoke assertion in `tests/unit/` so future balance edits cannot silently break Wave `1–5` survivability; `bash scripts/verify.sh` passes green.
