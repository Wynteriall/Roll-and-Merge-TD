# R3_Fixer — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `R3_Fixer`
- **Display Name:** TBD
- **Faction:** Syndicate
- **Category:** Defender
- **Rarity\*:** Rare
- **Champion Role (Champions only):** `none`
- **Primary Specialization:** Economy
- **Secondary Specialization:** `none`
- **Damage Type:** EMP

## Mini-Lore

- **Who They Are:** Syndicate contract broker who tags priority alien targets with live bounty beacons to fund high-tier summons mid-battle.
- **Signature Gear:** Crisp charcoal-and-gold executive tactical jacket, glowing golden holo-visor, wrist contract terminal, and a sleek gold-trimmed target-designator pistol.
- **Combat Tie-In:** Fires precision **EMP** designator pulses that strip shields and paint enemies with live **Contract Marks** paying out **Dice** on elimination—or across **Boss HP chunks** so solo bosses still pay.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `Low · Med · Long` *(exact numbers during balance pass)*
- **Shape:** Single
- **Targeting:** Strongest
- **Why this targeting:** Tags high-value enemies at long range so Contract Marks land on priority bugs and Bosses your team is actively bursting down.

## Kit

- **Passive / Proc:** `none` *(economy power concentrates in active Contract Payout casts)*
- **Aura / Buff Scope:** `none`
- **Tech Skill:** **Contract Payout** · energy cost `TBD` · energy gain `passive + on-hit (TBD)` · Fires a golden **EMP** holo-beam dealing moderate anti-shield **EMP** damage and applying a **Contract Mark** for several seconds: normal enemies award bonus **Dice** if killed before expiry, while **Bosses, Mini-Bosses, and Bounties** also award bonus **Dice** each time they cross a set HP-loss threshold *(e.g., every `25%` Max HP lost while marked)*. Recasting **Contract Payout** on an already-marked Boss, Mini-Boss, or Bounty refreshes mark duration and deals a bonus **EMP** hit *(still non-stacking across standard enemies)*.
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Long-range **EMP** laser shots and Contract Payout **Dice** mark *(kill payout + Boss HP-threshold payout)* work immediately at Lv 1.
- **Lv 6 Spike:** Marked enemies also take slightly increased damage from all sources while Contract Mark is active, making it easier to secure kill payouts and Boss HP chunks.
- **Lv 12 Spike:** Scoring a Contract Payout kill or Boss HP-threshold payout on an Elite, Mini-Boss, Boss, or Bounty pays out **double Dice** and refunds a slice of Energy.
- **Signature Charm Hook (Legendary & Champion only):** `none`

## Stacking & Merging

- **x1 / x2 / x3:** Standard independent stacking—each Fixer generates Energy and casts Contract Payout independently, marking separate unmarked enemies on waves and still contributing recast EMP hits + mark uptime on solo Bosses.
- **Champion Ingredient For:** `TBD`
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** `none` *(foundational Rare **Dice** economy engine; pairs with `C3_Collector`'s Match Gold income through Wave 50)*
- **Weak Against:** Low-DPS boards that fail to finish marked targets or push Boss HP thresholds before Contract Mark expires.

## Presentation

- **Model Notes:** Sleek blocky Syndicate charcoal jacket with bright gold lapels and crimson tie/stripe detail, glowing gold HUD visor, glowing holographic wrist screen, sleek gold-accented laser pistol.
- **Attack VFX:** Crisp narrow gold-crimson laser pulse; Contract Payout paints a spinning holographic golden bounty reticle above the marked bug that shatters into floating Dice VFX on payout.
- **SFX Hooks:** Clean high-tech laser chirp; crisp digital lock-on ping on Contract Payout and celebratory dice-clatter chime on payout trigger.

## Balance Notes

- Primary non-Champion **Dice** generator—scales heavily with `R4_Capacitor` (**Energy Recharge**) for faster Contract Payout cycles, while Boss HP-threshold payouts prevent Colossus and solo Boss waves from starving Fixer income.
- Tune Energy cost, Boss HP-threshold step (`25%` placeholder), and Dice payout carefully against `Dice Generator` upgrades so `R3_Fixer` rewards active play without invalidating Match Gold investments into `Dice Generator`.
