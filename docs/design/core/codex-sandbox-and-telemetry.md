# Field Manual (Codex), Testing Sandbox & Combat Telemetry

> **Status:** **Locked** (Core Transparency Rule, Feature Pillars, Entry Points & Multi-Role Telemetry Scope) · *Detailed Vide UI wireframes and network snapshot schemas follow during `P2 · Vertical Slice` build.*

## 1. Core Philosophy — Zero Guesswork ("Strategy Requires Knowledge")

A strategy game breaks when players have to guess what a stat, debuff, or locked upgrade actually does. Every system in *Roll and Merge TD* obeys two non-negotiable player-first rules:

- **Total Clarity:** Never show a keyword (such as `Wounded`, `Acid`, `Shield`, `EMP`, `Peel-Reroll`, or `Disruptor`) without giving players an instant, exact in-game explanation of what it does and how it scales.
- **Try Before You Unlock:** Never force players to gamble Scrolls, Lobby Gold, or Charm Dust blind. Every **Defender** and **Champion**—including **locked units** and **locked `Lv 6` / `Lv 12` milestones & Signature Charms**—can be previewed and freely tested before spending a single resource.

---

## 2. In-Game Field Manual (Codex) & Tap-to-Explain Keywords

The **Field Manual** is both the game's canonical reference guide and an always-available, self-paced tutorial accessible from the Lobby HUD and non-blocking mid-match HUD.

### Inline Tap-to-Explain Keywords (Everywhere)
- Every highlighted term on a **Unit Card**, **Charm Card**, **Boss Warning**, **Post-Boss Draft**, or **Tutorial** is tappable.
- Tapping a keyword opens a lightweight popover card showing:
  1. **Plain-English Rule** (1–2 lines, mobile-readable).
  2. **Exact Mechanical Formula / Effect** (e.g., `Wounded: +X% Physical damage taken; stacks up to Y%`).
  3. **Related Counters / Units** (optional quick link to units or bosses using that term).
- **Single Source of Truth (Code Rule):** Keyword popovers and Field Manual entries read directly from shared Luau definition/glossary data so in-game numbers never drift out of sync with live balance tuning.

### Field Manual (Codex) Sections
1. **How to Play (On-Demand Tutorial):** Core loop walkthrough—**Match Gold** vs. **Dice**, `6×3` grid, 3-stacking (**Merge 3**), **Peel-Reroll**, **Board Unit Cap**, Active **Avatar**, **Boss Chapters**, **Bounties**, and **Overflow Countdown**.
2. **Keywords, Damage & Debuffs:** Full keyword table covering `Physical`, `EMP`, `Elemental`, `Shield`, `Energy` / `Energy Recharge`, `Tech Skill`, Attack Shapes (`Single`, `Splash`, `Line`, `Chain`, `Multi-Target`), and all 6 debuffs (`Wounded`, `Acid`, `Burn`, `Chill → Freeze`, `Stun`, `Root`).
3. **Enemy & Boss Intel Index (Bestiary):** Complete directory of every normal bug, Elite, **Mini-Boss**, and **Chapter Boss** (`Colossus`, `Blitz`, `Swarm`, `Disruptor`) listing traits, exact abilities, Shield/Disruptor rules, and recommended **Soft Counters**.
4. **Recipes, Gambles & Odds:** Exact **Champion** recipes, Push-Your-Luck gamble odds and failure penalties, Summon Odds per level, and Charm / Unit pull drop rates & pity rules.

---

## 3. Quick Unit Skill Preview (In-Card Live 3D Mini-Stage)

Fast, zero-loading inspection built directly into the **Units** station / Unit Inspector UI so players can check any unit's feel in seconds:

- **Universal Access:** Available for **every Defender and Champion**, whether **owned or locked**.
- **Live 3D Mini-Stage:** Inspecting a unit displays a compact live 3D preview stage (`ViewportFrame` or lightweight mini-turntable) running real attack/skill visuals against a mini target dummy—so previews automatically stay accurate whenever balance or VFX change.
- **Instant Milestone & Charm Toggles:** Tap `Lv 1` · `Lv 6` · `Lv 12` (and `Signature Charm` for Legendaries/Champions) right on the card to immediately preview locked milestone upgrades, extra attack shapes, and passive triggers.
- **Action Triggers:** Tap **Basic Attack** or **Cast Tech Skill** to watch the exact animation, targeting shape, and debuff icon in action.
- **1-Tap Sandbox Handoff:** Includes an **"Open in Sandbox"** button that carries that unit and its currently previewed Level/Charm straight into the full `6×3` Testing Sandbox.

---

## 4. Testing Sandbox (Full `6×3` Strategy Lab)

A separate, unrestricted private testing arena where players experiment freely with team synergies, debuff layering, positioning, and Boss counters.

### Lobby Entry (Preserves Locked Sky-Carrier Layout)
- Accessed from inside the **Units** station, any Unit Card's **"Test in Sandbox"** button, and the mobile HUD shortcut bar.
- Does **not** add a 16th 3D building to the locked symmetrical 15-module [Floating Sky-Carrier HQ](../lobby-and-liveops/lobby-and-spectating.md).

### Unrestricted Player Controls
- **Full Roster Access:** Place any **Defender** or **Champion** (including **locked** units) onto a full `6×3` grid to test real range overlap, buffs, auras, and cross-element reactions.
- **Per-Unit & Global Tuning:**
  - Set any placed unit's **Level (`1–12`)** freely to test locked `Lv 6` and `Lv 12` breakpoints.
  - Toggle **Stack Size (`x1` / `x2` / `x3`)** for Common–Epic Defenders.
  - Toggle **Utility / Core / Champion Charms** (any level) and switch **Avatar Class** (`Tactician` / `Breaker` / `Broker`) + **In-Match Upgrade Tiers** (`Base Damage`, `High-Tier Damage`).
  - Infinite **Dice** and **Match Gold**, instant **Clear Board**, **Reset Metrics**, **Pause**, and **`1×` / `2×` Speed**.
- **Custom Targets & Real Boss/Wave Presets:**
  - **Custom Dummy Spawner:** Spawn `Basic`, `Tank`, `Shielded`, `Swarm` pack, `Disruptor`, or `Infinite-HP Boss` dummies with configurable HP, Shield, and Speed.
  - **Real Chapter Presets:** Spawn actual **Mini-Bosses**, **Chapter Bosses** (`Colossus`, `Blitz`, `Swarm`, `Disruptor`), or test **Wave `10–50`** encounters to validate real counter-builds.
- **Economy Guardrail:** Sandbox grants **zero** Match rewards, Lobby Gold, Scrolls, Charm Dust, Quest progress, or Leaderboard credit.

---

## 5. Combat Telemetry (`Battle Stats` & `Match Report`)

Real-time and post-match performance analytics available in **both Live Matches and the Testing Sandbox** so players can verify which units, debuffs, and builds actually carry.

### Naming Convention
- **System Name (Design/Code):** **Combat Telemetry**
- **Live In-Match / Sandbox Drawer:** **`Battle Stats`** (compact collapsible mobile drawer so it never obscures the `6×3` grid during waves)
- **End-of-Match Summary:** **`Match Report`** (full breakdown shown on Victory or Defeat alongside itemized rewards)

### Multi-Role Metrics (Not Raw Damage Only)
Because *Roll and Merge TD* relies heavily on Support auras, Shreds, Control, Shield-breaking, and Economy units, `Battle Stats` surfaces four role-aware views:

- **Damage & DPS:** Total Damage dealt, live DPS, and `%` share of board damage per unit type (or per tile).
- **Boss & Shield Impact:** Damage dealt specifically to **Bosses / Mini-Bosses / Bounties** and **Shields** (spotlights Boss Killers & **EMP** carries).
- **Support, Debuff & Control Value:** Active uptime / hits assisted for `Wounded`, `Acid`, `Burn`, `Chill/Freeze`, `Stun`, `Root`, Energy granted, and buff aura uptime (proves why `C2_Marksman`, `C5_Relay`, `C6_Coolant`, `R4_Capacitor`, and `E3_StimTech` win runs).
- **Economy & Utility:** Total **Match Gold** and **Dice** generated by Economy Defenders (`C3_Collector`, `R3_Fixer`) and **Broker** actives, plus kills and **Tech Skill** casts.

### Filters & Co-op Comparison
- **Time Window Toggle:** `Current Wave` · `Current Boss` · `Full Match` (plus `Reset` button in Sandbox).
- **Co-op Toggle:** Switch between **My Board**, **Teammate Board**, or **Combined Team** to see who handled Shields, Mob Clear, and Boss DPS.

### Performance Guardrail (Mobile & Server Safe)
- All telemetry counters aggregate server-side in `O(1)` per-unit accumulators inside `CombatLogic` / `MatchService`—**zero** per-hit network packets.
- Syncs to clients only when the player opens `Battle Stats` (throttled ~`1 Hz`) and once on match end for `Match Report`.
