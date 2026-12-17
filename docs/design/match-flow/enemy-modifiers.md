# Modular Enemy Modifiers & Scaling Knobs

**Status:** Locked (Core Architecture) · Extensible

> **Design Rule:** Every enemy, boss, trait, and modifier plugs into one shared **3-Layer Modular Enemy Engine** (Lean Roster + Scaling Curves + Composable Modifiers). New mobs, bosses, and traits can be added post-launch and immediately applied to **Mothership Breach Chapters**, **Custom Co-op**, and **Boss Rush** without rewriting mode rules.

---

## Launch Modifier Knobs (`6` Core Knobs)

These knobs are authored as curated presets per **Mothership Breach Chapter** and exposed as player-toggled reward multipliers in **2P / 4P Co-op**:

| Modifier ID | Name | Effect | Primary Counter |
| :--- | :--- | :--- | :--- |
| `MOD_Intensity` | **Intensity Curve (`I–X`)** | Scales enemy HP, Shield pool, and Bounty payouts across tiers | Unit Levels (`Lv 1/6/12`), Charms, Champions |
| `MOD_Overcharge` | **Carapace Overcharge** | Grants a `%Max HP` Shield layer to Tanks, Elites, and Bosses (higher tiers add light Shield regen if unbroken) | **EMP** carries & supports, `Acid` Shred |
| `MOD_Frenzy` | **Hyper-Metabolism** | Increases enemy move speed and tightens wave spawn intervals | **Control** (`Chill/Freeze`, `Stun`, `Root`), Tactician Active |
| `MOD_Fission` | **Hive Fission** | Elites burst into `MOB_Broodling`s on death | **Splash / Chain / Multi-Target DPS**, `Burn` spread |
| `MOD_Static` | **Static Surge** | Injects periodic `MOB_Jammer` interference pulses into Elite waves | **Avatar Cleanse micro**, spread DPS, Silence-immune carries |
| `MOD_DualTrait` | **Dual-Trait Bosses** | Chapter Bosses inherit **2 Chapter Traits** simultaneously (e.g., `Colossus + Disruptor`, `Blitz + Swarm`) | Full squad synergy, Co-op role split, Champions |

---

## Extensibility Contract (Post-Launch Growth)

- **Adding a New Mob:** Drop a new `MOB_*.md` sheet and register it in the wave/elite spawner pool; all scaling curves and modifiers apply automatically.
- **Adding a New Trait / Modifier:** Register a new `MOD_*` rule with its telegraph icon, reward multiplier (for Co-op), and counter tag (for the Field Manual) — immediately usable in future Breach Chapters and Custom Co-op.
- **Adding a New Boss:** Drop a new `B_*.md` / `MB_*.md` sheet passing the 3 Counter Guardrails; immediately usable in Co-op Chapters, Mothership Breach milestone Chapters, and Boss Rush.
