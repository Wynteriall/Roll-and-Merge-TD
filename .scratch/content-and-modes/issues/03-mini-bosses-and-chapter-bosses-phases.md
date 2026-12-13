# 03: 4 Mini-Bosses & 4 Chapter Bosses (Phase 1 & Phase 2 Mechanics)

**What to build:** Upgrade the prototype boss archetype fixtures in `ChapterLogic.luau` and `CombatLogic.luau` to the full drafted **`4` Mini-Bosses** (`MB_GoliathBeetle`, `MB_Locust`, `MB_Broodmother`, `MB_Siren`) and **`4` Chapter Bosses** (`B_Titan`, `B_Raptor`, `B_HiveQueen`, `B_NullWeaver`), complete with Phase 1/Phase 2 transitions, telegraphs, Mini-Boss fail penalties, and `MOD_DualTrait` composability.

**Blocked by:** 02 (`8` Core Enemies & 3-Layer Modular Enemy Engine)

**Status:** ready-for-agent

**Design Refs:** `docs/design/match-flow/boss-chapters.md`, `docs/design/content/bosses/MB_*.md`, `docs/design/content/bosses/B_*.md`

- [ ] Register all `4` Mini-Bosses and `4` Chapter Bosses in an extensible `BossCatalog.luau` (or section of `EnemyCatalog.luau`) with `MobCapWeight = 0`, Shield ratios, timers, announcement text, and fail-penalty hooks.
- [ ] Implement **Colossus** (`MB_GoliathBeetle` periodic Shield refresh → `B_Titan` Phase 2 `<50%` HP speed push + one-time fresh Shield bar; Mini-Boss fail = `+25%` starting Shield).
- [ ] Implement **Blitz** (`MB_Locust` interruptible Surge Dash → `B_Raptor` Phase 1 interruptible Sprint that Staggers on `Stun`/`Freeze` cancel + Phase 2 `<50%` HP solo-viable **Afterburner Momentum** ramping speed reset to `0` by any hard Control/Knockback; Mini-Boss fail = shorter Sprint cooldown).
- [ ] Implement **Swarm** (`MB_Broodmother` periodic + death Broodling hatches → `B_HiveQueen` Phase 1 Hive Guard summons with pulsing Tether Shield that shatters when Guards die + Phase 2 Hatchery Frenzy; `0`-gold boss adds; Mini-Boss fail = `+1` Guard wave).
- [ ] Implement **Disruptor** (`MB_Siren` 2-tile lock → `B_NullWeaver` `2s` reticle wind-up dodgeable via swap, `3`-tile lock cleansed by Avatar drag with `3s` immunity + Phase 2 highest-tier priority & Energy drain; Mini-Boss fail = `+1` locked tile).
- [ ] Support `MOD_DualTrait` boss composition cleanly and verify all 8 bosses, fail penalties, telegraphs, and Phase 2 transitions via offline Lune unit tests; `bash scripts/verify.sh` passes green.
