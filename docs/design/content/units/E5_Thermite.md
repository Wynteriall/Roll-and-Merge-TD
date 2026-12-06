# E5_Thermite — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `E5_Thermite`
- **Display Name:** TBD
- **Faction:** Catalyst
- **Category:** Defender
- **Rarity\*:** Epic
- **Champion Role (Champions only):** `none`
- **Primary Specialization:** Splash DPS
- **Secondary Specialization:** `none`
- **Damage Type:** Elemental *(Thermal)*

## Mini-Lore

- **Who They Are:** Catalyst thermal-warfare specialist engineered to vaporize dense alien swarms before splitter cascades overrun the track.
- **Signature Gear:** Sleek matte-charcoal and crisp-white Catalyst armor with glowing bright-amber thermal core tanks on the back and a chunky plasma-thermite projector.
- **Combat Tie-In:** Launches wide thermite charges that ignite enemies with **Burn**—a fiery Elemental DoT that pops and spreads across neighboring bugs whenever a burning target dies.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `Med · Med · Mid` *(exact numbers during balance pass)*
- **Shape:** Splash *(wide Thermal AoE burst on impact)*
- **Targeting:** First
- **Why this targeting:** Ignites the front of packed waves so **Burn** triggers chain-spread pops straight back through oncoming Swarm adds.

## Kit

- **Passive / Proc:** **Chain Ignition** — Basic Splash hits apply **Burn** *(rapid Elemental DoT)*; when any burning bug dies, it **pops** in a small fiery burst that deals **Elemental (Thermal)** damage and spreads **Burn** to nearby bugs.
- **Aura / Buff Scope:** `none`
- **Tech Skill:** **Thermal Blanket** · energy cost `TBD` · energy gain `passive + on-hit (TBD)` · Launches an overcharged thermite barrage blanketing a wide track zone in molten fire for several seconds, dealing steady **Elemental (Thermal)** AoE damage and continuously applying **Burn** to every bug crossing through.
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Wide Thermal Splash basics, spreading **Burn** on death, and Thermal Blanket Tech Skill work immediately at Lv 1.
- **Lv 6 Spike:** **Burn** pops on death have a wider blast radius and refresh **Burn** stacks on surviving enemies inside the pop.
- **Lv 12 Spike:** Enemies burning inside **Thermal Blanket** take escalating **Burn** tick damage every second they remain in the zone, letting `E5_Thermite` contribute real DPS against slow bosses too.
- **Signature Charm Hook (Legendary & Champion only):** `none`

## Stacking & Merging

- **x1 / x2 / x3:** Standard independent stacking—each Thermite operator fires its own wide Splash rounds and deploys Thermal Blankets independently (overlapping zones multiply area coverage and Burn uptime).
- **Champion Ingredient For:** `TBD`
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** Swarm *(wide **Splash** + death-spreading **Burn** deletes splitters and boss invulnerability adds immediately)*
- **Weak Against:** Lone hyper-fast Blitz sprinters that dash out of Thermal Blanket before Burn ticks down.

## Presentation

- **Model Notes:** Sleek blocky Catalyst matte-charcoal and crisp-white tactical plate armor, dark polarized visor with warm amber HUD glow, twin glowing bright-amber cylindrical thermite core tanks on back, boxy plasma-thermite launcher.
- **Attack VFX:** Bright amber-orange molten plasma burst ring with lingering ember sparks on burning bugs; Thermal Blanket paints a clean glowing cracked-amber molten strip across the track.
- **SFX Hooks:** Crisp pressurized ignition thump on shot; roaring crackling thermite flare on Thermal Blanket and crisp fiery pop on Burn spread kills.

## Balance Notes

- Represents Catalyst's **Thermal (Fire)** discipline at Epic tier and serves as the signature Epic **Swarm** soft counter.
- Synergizes directly with `E6_Impact` (knocks enemies back into **Thermal Blanket**) and `R2_Viper` / `L5_Caustic` (**Acid** amplifies Burn pops, and `L5_Caustic` adds a second Burning AoE source).
- Cap Chain Ignition death-pop recursion depth or per-tick rate during implementation so huge Swarm packs stay smooth at 60 FPS on mobile.
