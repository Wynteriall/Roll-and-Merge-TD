# Wave Structure & Difficulty Scaling

## Standard Match Length

- **50 waves** (10 to 12 minutes).
- **Waves 1–10:** Standard economy opener.
- **Waves 11–50:** Four randomized Boss Chapters culminating at Waves 20, 30, 40, and 50.
- **Guaranteed Legendary Pivot:** Moved up to **Wave 30**.

## 10-Wave Chapter Cadence

| Chapter Waves | Encounter / Behavior | Notes |
| :--- | :--- | :--- |
| **Waves 1–4** | Standard waves | Preparation and economy building for the announced chapter trait. |
| **Wave 5** | Mid-Chapter Mini-Boss | Timed Mini-Boss carrying the Chapter's trait spawns alongside a normal wave. Non-lethal on failure. |
| **Waves 6–9** | Trait-infused normal waves | Normal waves inherit a lighter version of the Chapter's trait, acting as a live stress test so both players can adapt their boards. |
| **Wave 10** | Chapter Boss | Solo-spawn timed boss. Failing the timer ends the run. |

### Mid-Chapter Mini-Boss (Wave 5) Outcomes

- **Baseline Reward (Pass or Fail):** Free reroll plus Enhanced Pull *(weights/guarantees at least 1 active-Chapter soft-counter Defender choice so single-Epic traits like Swarm and Blitz stay reliable in Solo mode)*.
- **Clear Bonus:** Instant Match Gold and Dice payout plus a small Match Gold boost.
- **Fail Penalty:** Buffs the Wave 10 Boss.

## Loss Conditions

A run ends on either of these:

1. **Overflow Countdown expires.** Reaching the Mob Cap (60 enemies on the track) starts a **10-second Overflow Countdown** instead of ending the run immediately.
   - Waves keep spawning during the countdown.
   - Dropping below the Mob Cap cancels the countdown.
   - The run ends if the countdown reaches 0.
2. **Chapter Boss timer expires.** Failing a wave 10 Chapter Boss timer ends the run. (A wave 5 Mini-Boss timer is non-lethal.)

## Difficulty Scaling (3-Layer Modular Enemy Engine)

Instead of endless wave inflation or separate side-board objectives (Hard Mode **Side Dungeon** is dropped to keep mobile focus clean on the `6×3` board), all modes share one **3-Layer Modular Enemy Engine**:

1. **Layer 1 — Lean Core Roster:** `6–8` readable alien bug chassis (built on the 6 locked Enemy Specializations) + `4` Mini-Bosses + `4` Chapter Bosses.
2. **Layer 2 — Scaling Curves (Math Knobs):** Mode-driven curve multipliers (`HP`, `Shield %`, `Move Speed`, `Spawn Density`, `Boss Timer`) that scale smoothly across early Chapters, high Breach Chapters, Custom Co-op, and future Boss Rush.
3. **Layer 3 — Composable Modifiers (Mix-and-Match Rules):** Shared gameplay mutators (e.g., *Shielded Waves*, *Combo Elites*, *Dual-Trait Bosses*, *Enrage*, *Fast Spawns*) applied in two ways:
   - **Co-op (Customizable Grind · `50` Waves):** Players select/stack **Difficulty & Trait Modifiers** before launch to raise Lobby Gold, Charm, and Unit Scroll multipliers (no fixed Side Dungeon).
   - **Mothership Breach (Solo Main Campaign · `20–30` Waves / `5–7` min):** Curated fixed-difficulty Chapters built from `(Curve + Modifiers + Featured Boss)` with accelerated early Dice/economy pacing so Champions still come online inside shorter, bingeable runs.
   - **Boss Rush (Future Mode):** Reuses the same Chapter Bosses on an escalating HP/phase curve for damage/clear-speed leaderboards.
