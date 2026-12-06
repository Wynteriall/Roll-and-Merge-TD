# R5_DroneOp — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `R5_DroneOp`
- **Display Name:** TBD
- **Faction:** Field Ops
- **Category:** Defender
- **Rarity\*:** Rare
- **Champion Role (Champions only):** `none`
- **Primary Specialization:** Splash DPS
- **Secondary Specialization:** Support
- **Damage Type:** EMP

## Mini-Lore

- **Who They Are:** Field Ops autonomous-flight specialist coordinating miniature **EMP** laser-defense and recon-targeting drones across crowded lanes.
- **Signature Gear:** Sleek navy-and-white flight-control rig, glowing cyan wrist flight-pad, boxy backpack docking rack, and twin blocky hovering micro-drones flanking the shoulders.
- **Combat Tie-In:** Twin hovering drones lock onto multiple targets at once with **Multi-Target EMP** fire while painting enemy weak spots to boost nearby allies' **Crit Chance**.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `Med · Med · Long` *(exact numbers during balance pass)*
- **Shape:** Multi-Target *(hits up to 2 distinct targets simultaneously per attack; falls back to hitting 1 target once if only 1 is in range)*
- **Targeting:** First *(locks onto the 2 furthest-along enemies in range)*
- **Why this targeting:** Clips multiple lead bugs and strips shields simultaneously across long range without waiting for enemies to clump for Splash.

## Kit

- **Passive / Proc:** **Recon Lock** — Hovering targeting drones relay weak-spot telemetry, granting a passive **+Crit Chance** aura to nearby allies at Lv 1 *(separate from **Crit Damage** buffs like `E2_Deadeye`)*.
- **Aura / Buff Scope:** Adjacent *(Lv 1; expands to a fixed **2-tile aura radius** at Lv 6)*
- **Tech Skill:** **Overdrive Volley** · energy cost `TBD` · energy gain `passive + on-hit (TBD)` · Both drones flare bright cyan and fire a rapid sweeping laser volley hitting up to **4 targets** in range for amplified **EMP** damage *(if fewer than 4 enemies are present, extra beams focus-fire onto remaining targets for reduced repeat damage)*.
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Long-range 2-target Multi-Target basics, Adjacent **+Crit Chance** aura, and 4-target Overdrive Volley Tech Skill all work immediately at Lv 1.
- **Lv 6 Spike:** Deploys a **3rd micro-drone** (upgrading basic attacks from 2 to **3 targets**) and expands **Recon Lock** aura scope from **Adjacent** to a **fixed 2-tile aura radius** *(distinct from `Long` attack range, preserving `L4_Helios` Lv 12 Own-Board exclusivity)*.
- **Lv 12 Spike:** Overdrive Volley fires an additional micro-pulse burst at each locked target, adding small **EMP Splash** around every hit bug.
- **Signature Charm Hook (Legendary & Champion only):** `none`

## Stacking & Merging

- **x1 / x2 / x3:** Standard independent stacking—each Drone Operator fires its own Multi-Target drone salvos, casts Overdrive Volley, and contributes its **+Crit Chance** aura independently.
- **Champion Ingredient For:** `TBD`
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** `none` *(foundational Rare Multi-Target **EMP** DPS; strips multi-mob shields cleanly while dedicated Swarm soft counters live on Epic & Legendary)*
- **Weak Against:** Lone massive-HP Colossus bosses where Multi-Target spread gives lower single-target burst than dedicated Boss Killers.

## Presentation

- **Model Notes:** Clean blocky Field Ops navy-and-white operator with dual glowing cyan flight-goggles, boxy backpack drone bay, and 2 tiny blocky hovering white-and-cyan quad-drones bobbing above the shoulders *(3 at Lv 6 if visually represented)*.
- **Attack VFX:** Twin simultaneous crisp cyan micro-laser beams from the drones to distinct enemies; Overdrive Volley fires a bright synchronized 4-beam cyan lattice.
- **SFX Hooks:** Rapid twin-laser pew-pew hum; crisp ascending drone-lock beep into synchronized multi-beam sweep on Overdrive Volley.

## Balance Notes

- First **Multi-Target** attack shape in the roster—contrasts cleanly with `C4_Scatter`'s clumped **Splash** AoE by hitting spread-out enemies reliably.
- Tune repeat-target focus scaling on Overdrive Volley so `R5_DroneOp` doesn't accidentally out-burst dedicated single-target Boss Killers when only 1 boss is alive.
