# E2_Deadeye — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `E2_Deadeye`
- **Display Name:** TBD
- **Faction:** Syndicate
- **Category:** Defender
- **Rarity\*:** Epic
- **Champion Role (Champions only):** `none`
- **Primary Specialization:** Boss Killer
- **Secondary Specialization:** Single DPS
- **Damage Type:** Physical

## Mini-Lore

- **Who They Are:** Syndicate master marksman hired exclusively to terminate apex alien threats from extreme standoff distance.
- **Signature Gear:** Sleek dark-charcoal longcoat with crisp gold shoulder piping, dual-lens crimson sniper visor, and a long-barrel custom gold-trimmed precision rifle.
- **Combat Tie-In:** Fires relentless back-row high-multiplier **bonus Boss-damage** precision rounds that exploit **Wounded** and **Acid** targets for lethal critical executions—no Tech Skill required.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `High · Med-Slow · Long` *(exact numbers during balance pass)*
- **Shape:** Single
- **Targeting:** Boss-priority *(falls back to Strongest when no Boss, Mini-Boss, or Bounty is in range)*
- **Why this targeting:** Snipes Bosses, Mini-Bosses, Bounties, and tanky elites cleanly from safe back-row tiles out of front-row Disruptor pressure.

## Kit

- **Passive / Proc:** **Apex Execution & Weakpoint Callout** — Basic shots deal **bonus Physical damage against Bosses, Mini-Bosses, and Bounties** with boosted crits against **Wounded** or **Acid** targets *(plus execute bonus below 40% HP)*; additionally radiates a **+Crit Damage** aura to nearby allies at Lv 1 *(separate from **Crit Chance** buffs like `R5_DroneOp`)*.
- **Aura / Buff Scope:** Adjacent *(Lv 1; expands to a fixed **2-tile aura radius** at Lv 6)*
- **Tech Skill:** `none` *(pure normal-attack and passive specialist)*
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Long-range back-row reach, Boss-priority bonus-Boss rounds, **Wounded/Acid** crit scaling, and Adjacent **+Crit Damage** aura all work immediately at Lv 1.
- **Lv 6 Spike:** Every **3rd consecutive shot** on the same target guarantees a **Critical Strike** (breaking Freeze early for an **amplified Shatter burst** and leaving baseline **Chill**), and **Weakpoint Callout** expands from **Adjacent** to a **fixed 2-tile aura radius** *(distinct from `Long` attack range)*.
- **Lv 12 Spike:** Scoring a kill on any Elite, Mini-Boss, Boss, or Bounty immediately resets attack cooldown and triggers a short **Kill-Chain Sight** Attack Speed surge.
- **Signature Charm Hook (Legendary & Champion only):** `none`

## Stacking & Merging

- **x1 / x2 / x3:** Standard independent stacking—each Deadeye tracks its own 3-shot lock-on counter, fires bonus-Boss precision shots, and contributes its **+Crit Damage** aura independently.
- **Champion Ingredient For:** `TBD`
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** Colossus *(high bonus-Boss Physical execution bursts amplified by **Wounded** / **Acid**)*, Disruptor *(long range sits safely in back rows away from front-row silence)*
- **Weak Against:** Dense Swarm waves with dozens of tiny adds and heavy Shield bars without **EMP** support.

## Presentation

- **Model Notes:** Tall sleek Syndicate silhouette in charcoal tactical coat with bright gold trim, crimson rangefinder monocle visor, long gold-inlaid custom sniper rifle braced cleanly.
- **Attack VFX:** Crisp crimson-gold laser sight line snapping onto the target before a razor-bright gold kinetic tracer streak; bold crimson-gold crosshair flash on Apex Execution crits.
- **SFX Hooks:** Sharp crisp suppressed high-caliber rifle snap; resonant precision kill-confirm chime on guaranteed crit / Lv 12 Kill-Chain reset.

## Balance Notes

- Economy payout intentionally removed so Economy stays strictly on `C3_Collector` (Match Gold) and `R3_Fixer` (Dice); replaced with pure **Wounded/Acid** execution scaling so `E2_Deadeye` carries Hard Mode without needing Champions.
- Pairs tightly with `C2_Marksman` / `E1_Siege` (**Wounded**), `R2_Viper` (**Acid**), `C5_Relay` (Attack Speed), and `E3_StimTech` (Damage/Range).
- Uses bonus Boss-damage multipliers + `<40%` execute rather than `%Max HP` (reserved for Legendary Defenders and Champions) so an `x3` stack stays strong at Wave 20 without eclipsing `x1` Legendaries on Wave 40–50 Colossus.
