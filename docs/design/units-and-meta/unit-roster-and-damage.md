# Unit Roster, Damage Model & Progression Breakpoints

## Damage Model (3 Damage Types)

Enemies have **HP** and optional **Shields** (no hidden Armor stat). **Tech Skills** deal their casting unit's own Damage Type unless noted.

- **Physical:** High raw damage against **HP** (hits Shields at `1×`); scales with the **Wounded** debuff (replaces Defense Reduction / Armor Shred).
- **EMP:** Deals **bonus damage to Shields** (lasers, drones, orbital beams, electronic disruptors); scales with **Energy Recharge**.
- **Elemental:** Elemental damage & status engines (**Cryo**, **Shock**, **Acid**, **Thermal**); scales with **Energy Recharge** and status procs. **Elemental DoTs and status bursts (`Burn`, `Acid`, `Shatter`, `Chemical Flare`) CAN Crit**, so Elemental boards scale cleanly with Crit auras (`R5_DroneOp`, `E2_Deadeye`) and `Keen Edge` / `Fatal Edge` without adding extra `%HP` Boss Killers.
- **Zero Hard Immunities:** Boss Chapters remain strictly mechanical with **zero damage-type immunities** (Physical and Elemental still damage Shields at `1×`; EMP simply breaks Shields faster).

## Core Debuffs & Statuses

- **Wounded:** Target takes increased **Physical** damage (stacks across units/co-op boards; replaces Armor Shred).
- **Acid:** Target takes increased **overall damage** (Physical + EMP + Elemental) plus light Corrosive DoT.
- **Burn *(Fire / Thermal)*:** Rapid **Elemental DoT** that **pops/spreads** to nearby enemies on death.
- **Chill → Freeze *(Cryo)*:** **Chill** reduces move speed; heavy Cryo or repeated Chill triggers **Freeze** (full stop + **Shatter** bonus damage when Freeze expires). Heavy Physical skills/procs (`E1_Siege` Shatter Salvo, `E2_Deadeye` Lv 6 crit, `E6_Impact` Breach Shockwave, `L1_Goliath` Heavy Cleave, `L2_Barrage` Saturation Salvo) break Freeze early for an **amplified Shatter burst** (stronger than natural expiry) and **always drop the enemy back to baseline Chill** (preserving slow + `Controlled` state and preventing Co-op Freeze griefing).
- **Stun *(Shock)*:** Short full **interrupt** (halts movement and pauses enemy abilities; chains fast across packs).
- **Root *(Kinetic / Foam)*:** Longer **pin-in-place** (0 move speed; does not interrupt casts, pairs with **Knockback** without sharing Stun diminishing returns).

## Unit Vocabulary, Factions & Launch Roster Size

- **Units** = **Defenders** (base rarity units) + **Champions** (Mythic-tier recipe units).
- **24 Launch Defenders:** 6 Commons, 6 Rares, 6 Epics, 6 Legendaries—distributed across the 4 human factions (**Vanguard**, **Syndicate**, **Field Ops**, **Catalyst**; 6 per faction, with at least 1 in every rarity). See [World, Tone & Factions](./world-and-factions.md).
- **8 Launch Champions (Mythics):** **1 Xeno-Lab Champion** (Champion-only captured alien bug / bio-tech) + **7 human-faction Champions**.

## Champion Recipes (6+2 Split)

- **6 Carry Champions (2 Physical, 2 EMP, 2 Elemental):** The 6 Legendary Defenders map 1-to-1 into the 6 Carry Champions. Includes the **1 Xeno-Lab Launch Champion** (locked as a Carry, tentatively Carry 5 Elemental).
- **2 Support Champions (No Economy):** Dedicated combat/tactical multipliers built purely from Epic, Rare, and Common Defender recipes. Neither Support Champion carries Economy generation (Match Gold and Dice income stay on `C3_Collector`, `R3_Fixer`, Broker, and Bounties).
- **Distinct Playstyles (Not "Upgraded Legendaries"):** Because Legendary Signature Charms do not carry over when merged, each Carry Champion pivots into a distinct, rule-breaking Tower Defense playstyle rather than acting as a linear stat upgrade of its Legendary ingredient.
- **Push-Your-Luck Gambles:** Selected Launch Champions include high-tension push-your-luck gamble mechanics (e.g., ascension, overclock, or risky enhancement rolls). Exact Champion assignments and failure penalties (delete, downgrade, or lockout) are set per Champion during Champion drafting.

## Tier Specialization Distribution & Low-Tier Breakpoints

- **No Champion-Only Mechanics:** Core specializations (**Support**, **Dice/Match Gold Economy**, distinct **Shred** shapes via Wounded/Acid, **Boss Killers**, **Multi-Target**, **Splash AoE**, and **Control**) are spread across **Common, Rare, and Epic Defenders**—not locked exclusively to Champions. Dedicated **Boss Chapter Soft Counters** live on **Epic (≥1 per trait) and Legendary Defenders** (plus Class Actives), keeping Commons and Rares focused on foundational utility.
- **Level 1:** All Defenders have functional core utility kits at Level 1 so Epic/Legendary boss counters and foundational low-tier kits work immediately for new players.
- **Levels 6 & 12:** Unlock multi-tier mechanical utility spikes (faster proc speed, wider stun range, AoE Wounded/Acid). Multi-tier milestone unlocks belong exclusively to Defenders and Champions (while Legendary and Champion Signature Charms unlock a single Lv 1 mechanic upgrade + continuous mechanic scaling).
- **Range-Uptime Budget:** On the oval track, `Mid`-range carries (`L1_Goliath`, `L6_Zero`, `E5_Thermite`) cover less track than `Long`-range backliners (`E1_Siege`, `E2_Deadeye`, `E4_Orbital`). During numeric balancing, `Mid`-range carries receive higher burst DPS while enemies are in range and generous mid-lane reach so `Long` range does not act as a free multiplier.
- **%Max HP Boundary:** Common–Epic Boss Killers (`C2_Marksman`, `E1_Siege`, `E2_Deadeye`, `E4_Orbital`) use **bonus damage multipliers vs. Bosses, Mini-Bosses, and Bounties** (plus Wounded/Acid/Execute scaling); true **%Max HP** scaling is reserved exclusively for **Legendary Defenders** (`L2_Barrage`, `L3_Cipher` Lv 6, `L6_Zero` Lv 12) and **Champions** so `x3` Epic stacks never out-scale `x1` Legendaries.
