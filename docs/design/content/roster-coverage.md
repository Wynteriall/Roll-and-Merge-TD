# Roster Coverage

One page showing what the roster covers and what it lacks. Read this before designing a new unit, enemy, or boss. Update it whenever an entity file is added, changed, or deleted.

**Rule:** entity files hold the details. This page holds only Working IDs, tags, and gaps.

> [!NOTE]
> **Unit Specializations** and **Enemy Specializations** are locked.

---

## Specializations

Every unit has one **Primary** and an optional **Secondary** specialization. Core utility specializations (Support, Economy, varied Shreds, Boss Killers, Multi-Target, Splash AoE, and Control) must appear across Common, Rare, and Epic Defenders—not only Champions.

- **Single DPS:** high damage on one target
- **Splash DPS:** damage spread across groups (AoE splash or Multi-Target bursts)
- **Boss Killer:** bonus damage vs. Bosses/Mini-Bosses/Bounties and boss-priority targeting (`%Max HP` scaling is reserved exclusively for Legendary Defenders and Champions)
- **Control:** stun, slow, freeze, knockback, or root
- **Shred:** **Wounded** (+Physical damage) or **Acid** (+Overall damage + DoT); vary shapes across tiers (e.g. single-target sniper vs. piercing Line vs. Acid AoE)
- **Support:** buffs allies (Damage, Attack Speed, Range), **Energy Recharge** (boosts Tech Skills, EMP & Elemental carries)
- **Economy:** generates Match Gold or Dice

## Enemy Specializations

- **Basic:** no ability
- **Tank:** inflated HP
- **Runner:** high speed
- **Splitter:** spawns smaller enemies on death
- **Shielded:** carries a **Shield** pool (takes bonus **EMP** damage; zero hard damage-type immunities)
- **Disruptor:** silences or slows units

---

## Roster Targets

From [Unit Roster](../units-and-meta/unit-roster-and-damage.md) and [World, Tone & Factions](../units-and-meta/world-and-factions.md).

- **Launch Defenders:** 24 (6 per rarity, 6 per human faction, ≥1 per rarity per faction) — **24 / 24 designed (Draft)**
- **Carry Champions:** 6 (2 Physical, 2 EMP, 2 Elemental) — **0 / 6 designed**
- **Support Champions:** 2 — **0 / 2 designed**
- **Xeno-Lab Champions (Champions-only):** 1 of 8 Launch Champions — **0 / 1 designed**
- **Chapter Bosses:** 4 (one per trait) — **4 / 4 designed (Draft)**
- **Mini-Bosses:** 4 (one per trait) — **4 / 4 designed (Draft)**

---

## Defenders by Faction

Target: 6 Defenders per human faction (24 total), with **at least 1 Defender in every rarity**. **Xeno-Lab** is Champions-only.

| Faction | Common | Rare | Epic | Legendary | Total |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Vanguard | `C1_Trooper`, `C2_Marksman` | `R1_Gunner` | `E1_Siege` | `L1_Goliath`, `L2_Barrage` | 6 / 6 |
| Syndicate | `C3_Collector`, `C4_Scatter` | `R2_Viper`, `R3_Fixer` | `E2_Deadeye` | `L3_Cipher` | 6 / 6 |
| Field Ops | `C5_Relay` | `R4_Capacitor`, `R5_DroneOp` | `E3_StimTech`, `E4_Orbital` | `L4_Helios` | 6 / 6 |
| Catalyst | `C6_Coolant` | `R6_Arc` | `E5_Thermite`, `E6_Impact` | `L5_Caustic`, `L6_Zero` | 6 / 6 |

## Defenders by Specialization

List Working IDs in each cell. Primary specialization only; mark secondary with `(2)`.

| Spec | Common | Rare | Epic | Legendary |
| :--- | :--- | :--- | :--- | :--- |
| Single DPS | `C1_Trooper` | `R1_Gunner`, `R2_Viper (2)` | `E2_Deadeye (2)`, `E4_Orbital (2)` | `L1_Goliath`, `L3_Cipher (2)` |
| Splash DPS | `C4_Scatter` | `R5_DroneOp` | `E5_Thermite`, `E6_Impact (2)` | `L4_Helios`, `L1_Goliath (2)`, `L5_Caustic (2)`, `L6_Zero (2)` |
| Boss Killer | `C2_Marksman (2)` | | `E2_Deadeye`, `E4_Orbital`, `E1_Siege (2)` | `L2_Barrage`, `L3_Cipher` |
| Control | `C6_Coolant` | `R6_Arc` | `E6_Impact` | `L6_Zero` |
| Shred | `C2_Marksman` | `R2_Viper` | `E1_Siege` | `L5_Caustic`, `L2_Barrage (2)` |
| Support | `C5_Relay` | `R4_Capacitor`, `R5_DroneOp (2)` | `E3_StimTech` | `L4_Helios (2)` |
| Economy | `C3_Collector` | `R3_Fixer` | | |

## Damage Type Split

| Rarity | Physical | EMP | Elemental |
| :--- | :--- | :--- | :--- |
| Common | 4 | 1 | 1 |
| Rare | 1 | 3 | 2 |
| Epic | 3 | 2 | 1 |
| Legendary | 2 | 2 | 2 |
| **Defender Total** | **10** | **8** | **6** |
| Champion | 0 | 0 | 0 |

## Tech Skills & Targeting

- **Units with a Tech Skill (18):** `C1_Trooper`, `C4_Scatter`, `C5_Relay`, `C6_Coolant`, `R3_Fixer`, `R4_Capacitor`, `R5_DroneOp`, `R6_Arc`, `E1_Siege`, `E3_StimTech`, `E4_Orbital`, `E5_Thermite`, `E6_Impact`, `L2_Barrage`, `L3_Cipher`, `L4_Helios`, `L5_Caustic`, `L6_Zero`
- **Attack / Passive-only units (no Tech Skill, 6):** `C2_Marksman`, `C3_Collector`, `R1_Gunner`, `R2_Viper`, `E2_Deadeye`, `L1_Goliath`
- **Boss-priority targeters (7):** `C2_Marksman`, `R2_Viper`, `E1_Siege`, `E2_Deadeye`, `E4_Orbital`, `L2_Barrage`, `L3_Cipher`
- **Splash / Multi-Target / Chain / Line shapes:** `C4_Scatter` *(Splash)*, `C5_Relay` *(Splash)*, `R5_DroneOp` *(Multi-Target)*, `R6_Arc` *(Chain)*, `R1_Gunner` *(Line at Lv 12)*, `E1_Siege` *(Line)*, `E5_Thermite` *(Splash)*, `E6_Impact` *(Splash)*, `L1_Goliath` *(Cleave Splash)*, `L2_Barrage` *(Splash)*, `L3_Cipher` *(Multi-Target Skill)*, `L4_Helios` *(Chain)*, `L5_Caustic` *(Splash)*, `L6_Zero` *(Splash)*
- **Passive / Buff Auras (all Lv 1 accessible):**
  - **Attack (Damage):** `E3_StimTech` *(Adjacent → In-Range + Range Lv 6; +active Attack/Speed surge)*, `L4_Helios` *(EMP & Tech Skill Dmg, In-Range → Own Board Lv 12)*
  - **Attack Speed:** `C5_Relay` *(Adjacent → In-Range Lv 6; +active surge)*, `E3_StimTech` *(active surge)*
  - **Crit Chance (separate):** `R5_DroneOp` *(Adjacent → 2-tile radius Lv 6)*
  - **Crit Damage (separate):** `E2_Deadeye` *(Adjacent → 2-tile radius Lv 6)*
  - **Energy / Recharge:** `R4_Capacitor` *(Adjacent → In-Range Lv 6; +active Energy)*, `L4_Helios` *(active Energy; +Lv 12 Recharge aura)*
- **Debuffs Covered (6 / 6, all Lv 1 accessible):** **Wounded (3)** (`C2_Marksman`, `E1_Siege`, `L2_Barrage`) · **Acid (2)** (`R2_Viper`, `L5_Caustic`) · **Burn (2)** (`E5_Thermite`, `L5_Caustic`) · **Chill/Freeze (2)** (`C6_Coolant`, `L6_Zero`) · **Stun (2)** (`R6_Arc`, `E6_Impact`) · **Root/Knockback (1 + Tactician)** (`E6_Impact`)

---

## Champion Tracker

One card per Champion slot. Carry Champions come 1-to-1 from a Legendary Defender (`2 Physical · 2 EMP · 2 Elemental`), including the **1 Xeno-Lab Carry Champion**. Support Champions use only Common, Rare, and Epic Defender ingredients with **no Economy**. Selected Champions carry a **Push-Your-Luck Gamble** (assigned in Pass 2).

- **Carry 1 (`CH1` · Physical):** faction `TBD` · from `L1_Goliath` · recipe `—` · concept `Melee Crit-Splash Blademaster (kill-stack Crit Dmg/AS + AS-scaling flurry)` · gamble `TBD` · Pass 1 Concept
- **Carry 2 (`CH2` · Physical):** faction `TBD` · from `L2_Barrage` · recipe `—` · concept `Bounty-Hunter Executioner (Zero-Energy / Silence-immune back-row Boss Killer, permanent Boss/Bounty kill stacks, Controlled %HP execute)` · gamble `TBD (Contract candidate)` · Pass 1 Concept
- **Carry 3 (`CH3` · EMP):** faction `TBD` · from `L3_Cipher` · recipe `—` · concept `Orbital Sky-Laser (Global ramping single-target EMP Boss beam, Shield melter)` · gamble `TBD` · Pass 1 Concept
- **Carry 4 (`CH4` · EMP):** faction `TBD` · from `L4_Helios` · recipe `—` · concept `Drone-Hangar Carrier (merge-fed EMP drone squadrons, 8→16→32 Hangar Expansion into 1 Flagship Drone + 16 upgraded escorts, Overclock Hunt full-track chase)` · gamble `Hangar Expansion (cooldown lockout on pass/fail, no drone loss)` · Pass 1 Concept
- **Carry 5 (`CH5` · Elemental):** faction `Xeno-Lab` *(tentative)* · from `L5_Caustic` · recipe `—` · concept `Evolving Bio-Apex (single-target/Boss-focused mutating alien DoT specimen, Crit-able Elemental DoTs)` · gamble `TBD (Mutation candidate)` · Pass 1 Concept
- **Carry 6 (`CH6` · Elemental):** faction `TBD` · from `L6_Zero` · recipe `—` · concept `Elemental Reaction Conductor (AoE/Control cross-element status chain combos)` · gamble `TBD` · Pass 1 Concept
- **Support 1 (`CH7` · No Economy):** faction `TBD` · recipe `—` · concept `Ally-Side Echo Synchronizer (6×3 tile-link & echo)` · gamble `TBD` · Pass 1 Concept
- **Support 2 (`CH8` · No Economy):** faction `TBD` · recipe `—` · concept `Enemy-Side Vortex & Damage-Link (track clump & splash)` · gamble `TBD` · Pass 1 Concept

## Ingredient Load

Which Defenders appear in Champion recipes. Flags Defenders that are in too many recipes or in none.

- **In 3+ recipes:** none yet
- **In 0 recipes:** all 18 Common–Epic Defenders *(recipes assigned during Champion pass; `L1`–`L6` map 1-to-1 into Carry Champions 1–6)*

---

## Boss Counter Coverage

Guardrail from [Boss Chapters](../match-flow/boss-chapters.md): dedicated soft counters live on **Epic and Legendary Defenders**, with **at least one Epic Defender soft counter per boss trait** (plus Class Active). Wave 5 Mid-Chapter Mini-Boss **Enhanced Pull** guarantees at least one active-Chapter soft-counter option for Solo reliability on single-Epic traits.

| Trait | Epic (≥1 required) | Legendary | Class Active |
| :--- | :--- | :--- | :--- |
| Colossus | `E1_Siege`, `E2_Deadeye`, `E4_Orbital` | `L1_Goliath`, `L2_Barrage`, `L3_Cipher`, `L5_Caustic` | Breaker |
| Blitz | `E6_Impact` | `L6_Zero` | Tactician |
| Swarm | `E5_Thermite` | `L1_Goliath`, `L4_Helios`, `L5_Caustic`, `L6_Zero` | Broker |
| Disruptor | `E3_StimTech`, `E2_Deadeye`, `E4_Orbital` | `L1_Goliath` *(Silence-immune)*, `L2_Barrage`, `L3_Cipher`, `L4_Helios` | Any (Avatar cleanse) |

## Enemies by Chapter

Base chassis (`MOB_Drone` Basic, `MOB_Aegis` Shielded, and `MOB_Bounty` Bounty) appear across all Chapters and scale via [Modular Enemy Modifiers](../match-flow/enemy-modifiers.md).

| Trait | Normal | Elite | Chapter Add | Mini-Boss | Boss |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Colossus | `MOB_Drone`, `MOB_Beetle` | `MOB_Beetle`, `MOB_Aegis` | `none` | `MB_GoliathBeetle` | `B_Titan` |
| Blitz | `MOB_Drone`, `MOB_Skitter` | `MOB_Aegis` | `none` | `MB_Locust` | `B_Raptor` |
| Swarm | `MOB_Drone`, `MOB_Pod` | `MOB_Pod` | `MOB_Broodling` | `MB_Broodmother` | `B_HiveQueen` |
| Disruptor | `MOB_Drone`, `MOB_Aegis` | `MOB_Jammer` | `none` | `MB_Siren` | `B_NullWeaver` |

---

## Known Gaps

Update this list by hand after each design pass.

- **Launch Defenders (24 / 24 Draft):** All 4 factions (6/6 each, ≥1 per rarity), all 3 Damage Types (10 Physical / 8 EMP / 6 Elemental), all 6 Debuffs, and all 4 Boss traits (Epic ≥1 & Legendary) are covered!
- **Champions (0 / 8 unit sheets · Pass 1 complete — 8 / 8 concepts slotted):** Ready for **Pass 2** (assign 7 human factions + finalize Push-Your-Luck Gambles, including at least one high-stakes risk/reward gamble alongside `CH4`'s cooldown-lockout Hangar Expansion), then **Pass 3** (balanced 18-Defender recipes), **Pass 4** (kits, Lv 1/6/12 spikes, Signature Charms), and **Pass 5** (`CH1`–`CH8` files). See [Open Decisions](../open-decisions.md).
- **Enemies (8 / 8 Core Chassis Draft) & Bosses (8 / 8 Draft — `4` Mini-Bosses + `4` Chapter Bosses):** Complete modular core roster (`MOB_Drone`–`MOB_Bounty`, `MB_*`, `B_*`) + `6` extensible modifiers (`enemy-modifiers.md`) drafted; ready for Mothership Breach Chapter presets and the numeric balance pass.
