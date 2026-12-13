# 01: Remaining 18 Launch Defenders (R1–R6, E1–E6, L1–L6)

**What to build:** Wire all remaining `18` drafted Launch Defenders (`6` Rare, `6` Epic, `6` Legendary) alongside the existing `6` Commons into `UnitCatalog.luau`, `UnitBehaviorRegistry.luau`, `MatchTypes.luau` / `GameConfig.luau` (and `blink.blink` if unit IDs/enums change), and `UnitVisualRegistry.luau` so full Wave `1–50` builds, Epic/Legendary Boss soft counters, and `Lv 1/6/12` milestone hooks run end-to-end.

**Blocked by:** None *(uses `UnitBehaviorRegistry` shipped in Architecture Deepening `02`)*

**Status:** ready-for-agent

**Design Refs:** `docs/design/content/roster-coverage.md`, `docs/design/content/units/R1_Gunner.md`–`L6_Zero.md`, `docs/design/units-and-meta/unit-roster-and-damage.md`

- [ ] Register all `18` Defenders (`R1_Gunner`–`R6_Arc`, `E1_Siege`–`E6_Impact`, `L1_Goliath`–`L6_Zero`) in `src/shared/Modules/UnitCatalog.luau` with accurate faction, rarity, damage type (`Physical`/`EMP`/`Elemental`), range band, boss-priority flag, and `Lv 1/6/12` milestone metadata.
- [ ] Implement each Defender's basic attack, passive/aura, and Tech Skill inside `src/shared/Modules/UnitBehaviorRegistry.luau` (preserving `%Max HP` scaling exclusively on Legendaries, early-Shatter Freeze→Chill dropback, Crit-able Elemental DoTs, and Silence immunity on `L1_Goliath`).
- [ ] Update `MatchTypes.luau`, `GameConfig.luau`, `UnitVisualRegistry.luau`, and `blink.blink` (re-run `blink blink.blink --yes` if changed) so summon pools, Enhanced Pulls, Post-Boss Drafts, and visuals recognize all `24` Launch Defenders.
- [ ] Add offline Lune unit tests covering every rarity's signature behaviors (Shred, EMP Shield break, Crit/Crit-Dmg auras, Freeze→Shatter, Root/Stun, Economy procs, and Boss soft-counter tags); `bash scripts/verify.sh` passes green.
