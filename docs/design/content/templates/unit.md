# Unit Template

Copy this file to `../units/<WorkingID>.md`, delete everything above `---`, and fill in every section. Write `none` instead of deleting a section. After saving, update [Roster Coverage](../roster-coverage.md).

Fields marked `*` map to an existing `GameConfig` field. While `Status` is `Draft`, use qualitative bands (`Low/Med/High`, `Melee/Short/Mid/Long/Global`, or `TBD`) and assign exact numbers during the balance pass.

---

# <Working ID> — <Display Name or TBD>

**Status:** Draft · Locked · Implemented

## Identity

- **Working ID\*:** `<C1_ / R1_ / E1_ / L1_ / CH1_ + Role, e.g. C1_Stunner>`
- **Display Name:** `<character name or TBD>`
- **Faction:** Vanguard · Syndicate · Field Ops · Catalyst · Xeno-Lab *(Champions only)*
- **Category:** Defender (Common–Legendary) · Champion (Mythic-tier)
- **Rarity\*:** Common · Rare · Epic · Legendary · Champion
- **Champion Role (Champions only):** `none` or Carry *(1-to-1 from Legendary)* · Support *(Common–Epic recipe)*
- **Primary Specialization:** see [Roster Coverage](../roster-coverage.md#specializations)
- **Secondary Specialization:** `none` or one
- **Damage Type:** Physical · EMP · Elemental

## Mini-Lore

Write 3 short lines before stats so character story drives the kit.

- **Who They Are:** 1 line on their role before or during the alien bug invasion
- **Signature Gear:** 1 bold blocky Roblox prop/silhouette readable on a zoomed-out phone grid
- **Combat Tie-In:** 1 line explaining how their gear creates their Specialization

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `<Draft: Low/Med/High · Slow/Med/Fast · Melee/Short/Mid/Long/Global | Locked: exact numbers>`
- **Shape:** Single · Multi-Target · Splash · Chain · Line · None *(Pure Support)*
- **Targeting:** First · Strongest · Boss-priority · Lowest HP · Closest · Random
- **Why this targeting:** 1 line

## Kit

Tech Skills are a per-unit design choice for **Physical**, **EMP**, and **Elemental** units (not a rarity or damage-type rule); some units specialize purely in normal attacks and passives.

- **Passive / Proc:** `none` or 1–2 lines (trigger → effect)
- **Aura / Buff Scope:** `none` or Self · Adjacent · In-Range · Own Board · Co-op Shared
- **Tech Skill:** `none` or name · energy cost *(or `TBD`)* · energy gain *(passive / on-hit / `TBD`)* · effect *(uses unit's Damage Type unless noted)*
- **Push-Your-Luck Gamble (Champions only):** `none` or trigger · cost *(Free · Match Gold · Dice)* · odds · success vs. failure outcome
- **Lv 1 Baseline:** core kit and any Boss Chapter soft-counter must work at Lv 1
- **Lv 6 Spike:** mechanical change, not just +stats
- **Lv 12 Spike:** mechanical change, not just +stats
- **Signature Charm Hook (Legendary & Champion only):** `none` or Lv 1 signature mechanic upgrade + continuous mechanic scaling hook *(not flat damage; Legendary Charms do not carry over to Carry Champions)*

## Stacking & Merging

- **x1 / x2 / x3:** Stacked Common–Epic Defenders act **independently** per unit (independent attacks, procs, Energy/Tech Skills, and auras; `x1` only for Legendary Defenders and Champions). Note any exception.
- **Champion Ingredient For:** `none` or Champion Working ID(s)
- **Built From (Champions only):** recipe list *(Carry: 1 Legendary + Defenders; Support: Common–Epic Defenders only; multi-faction allowed)*

## Counters

- **Soft-Counters:** `none` *(Commons/Rares focus on foundational utility)* or Colossus · Blitz · Swarm · Disruptor *(dedicated soft counters live on Epic & Legendary)*
- **Weak Against:** 1 line

## Presentation

- **Model Notes:**
- **Attack VFX:**
- **SFX Hooks:**

## Balance Notes

- Free-form tuning notes and open questions.
