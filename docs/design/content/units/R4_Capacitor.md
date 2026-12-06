# R4_Capacitor — TBD

**Status:** Draft

## Identity

- **Working ID\*:** `R4_Capacitor`
- **Display Name:** TBD
- **Faction:** Field Ops
- **Category:** Defender
- **Rarity\*:** Rare
- **Champion Role (Champions only):** `none`
- **Primary Specialization:** Support
- **Secondary Specialization:** `none`
- **Damage Type:** EMP

## Mini-Lore

- **Who They Are:** Field Ops power-grid technician hauling portable fusion-cell arrays to keep frontline **Tech Skill** weapons running at full charge.
- **Signature Gear:** Crisp navy-and-white armored utility rig with an oversized glowing cyan-blue twin-core **Energy Cell** backpack and a compact power-arc baton.
- **Combat Tie-In:** Continuously channels passive **Energy Recharge** to neighboring allies and discharges burst **Energy** surges so EMP, Elemental, and Tech-Skill carries cast far more often.

## Basic Attack

- **Damage\* · Attack Rate\* · Range\*:** `Low · Med · Mid` *(exact numbers during balance pass)*
- **Shape:** Single
- **Targeting:** First
- **Why this targeting:** Maintains steady combat uptime to chip shields and feed Energy into Surge Transfer casts.

## Kit

- **Passive / Proc:** **Power Conduit** — Radiates a passive **Energy Recharge** aura boosting Energy gain for nearby allies *(stacks per unit in an `x3` stack; the Energy counterpart to `C5_Relay`'s Attack Speed aura)*.
- **Aura / Buff Scope:** Adjacent *(expands to In-Range at Lv 6)*
- **Tech Skill:** **Surge Transfer** · energy cost `TBD` · energy gain `passive + on-hit (TBD)` · Discharges an energy wave that grants an instant chunk of **Energy** to all allies within aura scope *(cannot trigger infinite self-loops; does not refund Energy to other `R4_Capacitor` units beyond a cap or self)*.
- **Push-Your-Luck Gamble (Champions only):** `none`
- **Lv 1 Baseline:** Passive Adjacent Energy Recharge aura and Surge Transfer Tech Skill work immediately at Lv 1.
- **Lv 6 Spike:** Aura scope expands from **Adjacent** tiles to **In-Range** tiles, letting one Capacitor stack power multiple carries or `R3_Fixer` units at once.
- **Lv 12 Spike:** Allies receiving **Surge Transfer** also gain a short **Tech Skill Damage** boost on their next Tech Skill cast.
- **Signature Charm Hook (Legendary & Champion only):** `none`

## Stacking & Merging

- **x1 / x2 / x3:** Standard independent stacking—each Capacitor radiates its own Energy Recharge aura and casts Surge Transfer independently, making unmerged `x3` holds a staple of every Energy-driven late-game board.
- **Champion Ingredient For:** `TBD`
- **Built From (Champions only):** `none`

## Counters

- **Soft-Counters:** `none` *(foundational **Energy Recharge** Support; multiplies every Tech Skill unit through Wave 50)*
- **Weak Against:** Boards composed strictly of Attack/Passive-only Physical units with no Tech Skills, or solo placement with very low personal damage.

## Presentation

- **Model Notes:** Clean blocky Field Ops navy-and-white armor, heavy glowing cyan-blue twin cylindrical **Energy Cell** battery pack with bright charge bars on the back, short glowing arc-emitter baton.
- **Attack VFX:** Crisp electric-blue EMP bolt; Surge Transfer emits bright cyan-white tethered energy arcs from the backpack directly into buffed ally tiles.
- **SFX Hooks:** Clean humming energy zap on attack; resonant power-up capacitor discharge chime when Surge Transfer fires.

## Balance Notes

- Core Energy/Tech-Skill battery (counterpart to `C5_Relay` for Attack Speed and `Wounded` units for Physical comps).
- Enforce a clear anti-loop rule during implementation (Surge Transfer skips self and either skips or caps grants to other `R4_Capacitor` units) so double Capacitor boards can't go infinite.
