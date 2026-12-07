# L2_Barrage — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `L2_Barrage`
- **Display Name:** TBD
- **Faction:** Vanguard
- **Category:** Defender
- **Rarity\*:** Legendary
- **Champion Role (Champions only):** `none` *(maps 1-to-1 into Carry Champion 2 — Physical)*
- **Primary Specialization:** Boss Killer
- **Secondary Specialization:** Shred
- **Damage Type:** Physical

## Mini-Lore

- **Who They Are:** Vanguard fire-support commander directing heavy mobile missile pods to obliterate armored alien leviathans from the back line.
- **Signature Gear:** Heavy olive-and-gunmetal tactical exo-rig with dual elevated shoulder missile pods, orange targeting visor, and wrist fire-control console.
- **Combat Tie-In:** Fires long-range explosive rockets that inflict **Wounded** and rain devastating **%HP** missile barrages onto locked-down bosses and stalled chokepoints.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `High · Slow · Long` *(exact numbers during balance pass)*
- **Shape:** Splash *(heavy artillery rocket AoE on impact)*
- **Targeting:** Boss-priority *(falls back to Strongest when no Boss, Mini-Boss, or Bounty is in range)*
- **Why this targeting:** Drops heavy Splash rockets directly on Bosses and elites from safe back rows while hitting nearby escort bugs.

## Kit

- **Passive / Proc:** **Target Lock** — Basic rocket impacts inflict **Wounded** (+Physical damage taken) in their splash radius and deal **bonus Physical damage** against **Controlled** enemies *(Chilled, Frozen, Rooted, or Stunned—without breaking Freeze early on basic hits)*.
- **Aura / Buff Scope:** `none`
- **Tech Skill:** **Saturation Salvo** · energy cost `TBD` · energy gain `passive + on-hit (TBD)` · Fires an arcing 6-rocket **Physical** missile barrage onto the priority target's position, dealing heavy **%Max HP** Physical Splash damage *(further amplified against **Controlled** and **Wounded** targets)* and breaking Freeze early for an **amplified Shatter burst** *(leaving baseline **Chill** so `Controlled` bonuses remain active)*.
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Long-range Splash rockets, **Wounded** + **Controlled** bonus damage, and 6-rocket Saturation Salvo work immediately at Lv 1.
- **Lv 6 Spike:** **Saturation Salvo** fires **8 rockets** instead of 6 and widens blast radius so stalled chokepoint packs get erased alongside the boss.
- **Lv 12 Spike:** Final rocket of **Saturation Salvo** is a **Bunker-Buster Warhead** dealing double %HP cap damage to Bosses, Mini-Bosses, and Bounties and extending active **Wounded** duration.
- **Signature Charm Hook (Legendary & Champion only):** **Cluster Suppression** — Lv 1 unlocks **Saturation Salvo** dropping delayed **sub-munition mines** that briefly **Root** surviving enemies *(self-enabling Barrage's Controlled bonus)* and refunding **Energy** per Controlled enemy hit; Charm levels continuously scale sub-munition Root duration/count and Energy refund % *(does not carry over when merged into Carry Champion)*.

## Stacking & Merging

- **x1 / x2 / x3:** `x1` stack only (Legendary Defender).
- **Champion Ingredient For:** `CH2` *(Carry 2 — Physical, TBD)*
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** Colossus *(heavy **%HP** Physical Saturation Salvo + **Wounded**)*, Disruptor *(long back-row reach avoids front-row silence)*
- **Weak Against:** Hyper-fast Blitz sprinters dodging slow rocket travel unless paired with Control (`C6_Coolant`, `R6_Arc`, `E6_Impact`, `L6_Zero`).

## Presentation

- **Model Notes:** Tall blocky Vanguard officer rig in matte olive-and-gunmetal armor with bright orange visor strip, oversized twin angled blocky rocket-pod launchers rising above both shoulders with glowing orange warhead tips.
- **Attack VFX:** High-arcing rocket trail with crisp white smoke tail and fiery orange-gold AoE explosion ring; Saturation Salvo paints a bold orange artillery target ring followed by cascading multi-rocket detonations.
- **SFX Hooks:** Distinct rocket-tube whoosh into punchy explosion thud; rapid sequential pod-launch whooshes into rolling thunder impacts on Saturation Salvo.

## Balance Notes

- Flagship **Physical Tech Skill** Legendary and primary damage payoff for **Chokepoint Control** boards (`C6_Coolant` + `R6_Arc` + `E6_Impact` + `L6_Zero` → `L2_Barrage`).
- Ensure rocket travel/homing tracks locked targets smoothly so fast mobs don't cause frustrating complete whiffs unless un-controlled.
