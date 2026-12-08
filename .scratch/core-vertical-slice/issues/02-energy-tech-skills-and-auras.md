# 02: Unit Energy, Tech Skills, Attack Shapes & Independent Stack Procs

**What to build:** Give placed units full **Energy / Energy Recharge** accumulation, automatic **Tech Skill** casting at max Energy, distinct attack targeting shapes (**Single**, **Splash**, **Line**, **Chain**, **Multi-Target**), independent per-unit skill/proc rolls inside 3-stacks (instead of a single collapsed roll), and tile-neighbor buff auras so real Defender roles (`Carry`, `Shred`, `Control`, `Aura`, `Economy`) function end-to-end in combat.

**Blocked by:** 01 (Damage Types, Enemy Shields & 6 Core Debuffs)

**Status:** ready-for-agent

- [ ] Units accumulate Energy via basic attacks and **Energy Recharge** bonuses (including EMP/aura recharge effects) and trigger their **Tech Skill** deterministically at full Energy; Zero-Energy units remain immune to Energy-drain/Silence effects.
- [ ] Combat supports all 5 locked attack shapes (`Single`, `Splash`, `Line`, `Chain`, `Multi-Target`) with deterministic target selection along the shared enemy track.
- [ ] Stacked Common–Epic tiles (`x2` / `x3`) roll independent per-unit proc/skill chances while keeping unified tile positioning and `BoardUnitCap` intact.
- [ ] Adjacent/radius tile buff auras (Attack, Attack Speed, Crit Chance/Damage, Energy Recharge) recompute cleanly whenever tiles are summoned, moved, swapped, merged, peeled, or sold—zero per-frame full-board allocations.
- [ ] Client visuals differentiate basic shots vs. Tech Skill bursts while honoring `PlayerSettings.vfxDensity` (`Full` / `Reduced` / `Minimal`).
- [ ] Offline Lune unit tests verify Energy gain, Tech Skill triggering, all 5 attack shapes, independent stack procs, and aura recalculation; `bash scripts/verify.sh` passes green.
