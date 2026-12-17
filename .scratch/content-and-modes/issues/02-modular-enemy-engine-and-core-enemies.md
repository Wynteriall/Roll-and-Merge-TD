# 02: 8 Core Enemies & 3-Layer Modular Enemy Engine

**What to build:** Implement the **3-Layer Modular Enemy Engine** (`EnemyCatalog.luau` + scaling curves + composable `MOD_*` modifier pipeline) powering all `8` core alien bug chassis (`MOB_Drone`, `MOB_Beetle`, `MOB_Skitter`, `MOB_Broodling`, `MOB_Pod`, `MOB_Aegis`, `MOB_Jammer`, `MOB_Bounty`) so waves, elites, Swarm splits, Disruptor tile pulses, and modifiers scale cleanly across Co-op, Mothership Breach, and future Boss Rush.

**Blocked by:** None

**Status:** ready-for-agent

**Design Refs:** `docs/design/match-flow/wave-structure.md`, `docs/design/match-flow/enemy-modifiers.md`, `docs/design/content/enemies/MOB_*.md`, `docs/design/content/roster-coverage.md`

- [ ] Add `src/shared/Modules/EnemyCatalog.luau` defining the `8` core enemy chassis (`HP` factor, speed, Shield ratio, mob-cap weight, gold payout, specialization, and chapter wave pools) with an extensible data-driven registry so future `MOB_*` entries require zero engine rewrites.
- [ ] Implement the `6` composable Modifier Knobs (`MOD_Intensity`, `MOD_Overcharge`, `MOD_Frenzy`, `MOD_Fission`, `MOD_Static`, `MOD_DualTrait`) as a pure Luau modifier pipeline consumed by `ChapterLogic.luau` and `CombatLogic.luau`.
- [ ] Wire concrete enemy mechanics in combat: `MOB_Pod` & `MOD_Fission` on-death `MOB_Broodling` spawns (zero/minimal gold on Boss-summoned adds), `MOB_Aegis` & `MOD_Overcharge` Shield pools, `MOB_Jammer` & `MOD_Static` telegraphed front-row tile Silence/Slow (with Avatar cleanse + cleanse immunity), and `MOB_Bounty` (`MobCapWeight = 0`).
- [ ] Update client visual mapping/telegraphs for the `8` enemy archetypes without adding per-frame allocations.
- [ ] Add offline Lune unit tests covering all `8` enemies, modifier stacking, splitter mob-cap accounting, Jammer pulse/cleanse immunity, and `MOB_Bounty` cap exemption; `bash scripts/verify.sh` passes green.
