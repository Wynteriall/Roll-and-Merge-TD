# 02: Decompose CombatLogic Into Data-Driven Unit Kits & Focused Internal Modules

**Priority:** Strong · **Dependency Category:** `in-process`

**What to build:** Decompose the 1,945-line `src/shared/Modules/CombatLogic.luau` (822-line `stepCombat`, 19 exports with 17 test/internal leaks) into a slim 3-function combat interface backed by private internal modules (`UnitBehaviorRegistry` co-located with `UnitCatalog`, `DamageResolver`, `DebuffEngine`, `TargetingShapes`, `WaveDirector`).

**Blocked by:** 01 (or start first if expanding the Unit roster next)

**Status:** todo

- [ ] Co-locate each Unit's combat kit (`basicAttack`, `techSkill`, cadence/proc rules, and unit-specific tuning currently split across `UnitCatalog.luau`, `GameConfig.luau:283–324`, and `CombatLogic.luau`) into a data-driven `UnitBehaviorRegistry`, replacing hardcoded `if unitId ==` ladders.
- [ ] Split `CombatLogic` internals into private `DamageResolver` (using a structured `DamageContext` record instead of 10 positional arguments), `DebuffEngine`, `TargetingShapes`, and `WaveDirector` behind a narrow 3-function combat interface (`step`, `computeDebuffMask`, `getTileStats`).
- [ ] Split shared `procRateBonus` into separate control-proc vs. economy-proc bonuses (and honor control boost on Frost Pocket) so Tactician and Broker Tile Captain auras no longer bleed across roles; wire live `energyRechargeBonus` sources where designed.
- [ ] Eliminate per-frame 60 Hz scratch allocations in `stepCombat` (`preEnemyX`/`preEnemyZ` when unused and per-hit/DoT option tables).
- [ ] Migrate `tests/unit/combat_logic.spec.luau` and `energy_shapes_auras.spec.luau` off 10-arg internal helpers onto behavioral `step` tests; `bash scripts/verify.sh` passes green.
