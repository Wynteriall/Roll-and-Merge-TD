# Charms (Out-of-Match Meta)

Replaces Lucky Defense's single flat Artifact sheet (and Lv 10 Mythic Treasure Altar) with **three separated Charm sheets**, each with its own gameplay role and upgrade curve.

## 3-Sheet Architecture (Locked)

- **Utility Charms:** Upgraded with **Lobby Gold** via Draft-3 Rolls. Keeps essential macro scaling and board comfort off pull RNG while giving Lobby Gold a permanent sink.
- **Core Charms:** Upgraded through **duplicate pulls** across 3 tiers (**Rare Charms**, **Epic Charms**, and **Legendary Charms**). Focuses on combat scaling, tactical triggers, Avatar/Class synergies, and individual Legendary Defenders.
- **Champion Charms:** Upgraded through **duplicate pulls** (Mythic tier). Dedicated to individual **Champions** (Mythics), upgraded separately from Champion unit levels.
- **Equip Model (All 3 Sheets):** **Purely always-active**—zero equip slots and no swappable charms.
- **Progression Boundary:** **Utility**, **Rare**, and **Epic** Charms scale continuously per level with **no milestone ability unlocks** (multi-tier Lv 6 & Lv 12 milestone kits belong strictly to **Defenders** and **Champions**). **Legendary** and **Champion** Signature Charms unlock **1 signature mechanic upgrade at Lv 1** and scale that mechanic's non-flat parameters (proc chance, count, radius, Energy refund, cadence) continuously per level.
- **Co-op Sharing:** Track-wide and team-facing Charms (such as **Fortified Gates** and **Sundering Blade**) are shared across Co-op teammates and balanced directly through numeric tuning.

---

## Sheet 1: Utility Charms (Locked)

### Acquisition & Upgrade Loop

- **Draft-3 Roll (Lobby Gold):** Single Roll button with a rising **Lobby Gold** cost **per roll** (so luck procs genuinely stretch Lobby Gold further). Each roll flips **3 random Utility Charms** and the player **picks 1** to upgrade—keeping mobile UI clean while preserving real choice.
- **Utility Focus (1-Slot Guarantee):** Players mark **1 Focused Utility Charm** (separate from the Champion Charm Wishlist). Every **N rolls** *(placeholder: 10 rolls)*, the Focused Charm automatically receives a guaranteed bonus upgrade. Switching Focus preserves the roll counter.
- **Dual Roll Modifiers (Tactical Excitement):**
  - **Multi-Pick Surge (Wide):** Chance on a roll to pick **2 of 3** or **all 3** charms from a single Lobby Gold spend.
  - **Per-Card Level Multiplier (Tall):** Individual drafted cards can roll a rank multiplier (e.g., `x2` or `x3` levels), creating real tension between picking a preferred `+1` charm or pivoting to a boosted card.
- **Profile-Level Luck Scaling:** Raising **Profile Level** through gameplay permanently increases the odds of triggering Multi-Pick Surges and Level Multipliers.
- **Cap & Late-Game Pool Pruning:** Once a Utility Charm hits its level cap, it drops out of the Draft-3 pool (and clears from Utility Focus); excess levels from multipliers or Focus clamp cleanly at cap. When fewer than 3 unmaxed charms remain, Draft-3 shrinks to Draft-2 / Draft-1 (capping Multi-Pick to available cards) and locks once all 10 are maxed.

### Launch Roster (10 Charms)

#### Economy (Macro Engine)
- **Starter Pouch:** Increases Wave 1 starting Dice.
- **Dice Conduit:** Boosts passive Dice Generator output.
- **Golden Ledger:** Increases Match Gold earned from wave clears and kills (fuels in-match Gold sinks directly without requiring Gold hoarding).
- **Bounty Seal:** Increases Match Gold and Dice payouts from cleared Player-Spawned Bounties.
- **Discount Token:** Chance to refund the Dice cost when Peel-Rerolling a Defender.

#### Board Utility & Safety
- **Expanded Barracks:** Raises maximum unit cap on the board (base cap: 20 units; see [Board Mechanics](../core/board-mechanics.md)).
- **Fortified Gates:** Raises maximum enemy mob cap before game over (shared in Co-op).
- **Lucky Compass:** Slightly improves base Summon Odds for Rare, Epic, and Legendary Defenders.
- **Merchant's Cut:** Increases Dice refund when selling units.
- **Mission Ledger:** Adds bonus Match Gold or Dice on completing static In-Match Missions.

### Guardrail: No Safe Box Chokehold
- Because Roll and Merge TD's Match Gold is built to be **spent** on Dice Generator, Summon Odds, and Base Damage ([Core Economy](../core/economy.md)), Utility Charms reward active spending and macro tempo rather than uncapped Gold-hoarding interest.

---

## Sheet 2: Core Charms (Locked)

- **Equip Model:** Pure always-active—every unlocked Core Charm is permanently active with no equip slots.
- **Pull Model:** Houses 3 of the 4 pullable tiers (**Rare Charms**, **Epic Charms**, **Legendary Charms**) inside the unified Charm pull pool (**Charm Dust** or **Gems** + rotating Daily Shop). Higher tiers require fewer duplicates per level, backed by pity counters.

### Rare Charms — Combat Foundations (6 Charms)
- **Sundering Blade:** Flat percentage bonus damage against any debuffed enemy (`Wounded`, `Acid`, `Burn`, `Chill/Freeze`, `Stun`, or `Root`)—triggers once per target (no double-dipping on stacked debuffs), stacks cleanly with **Crowd Breaker**, and is shared in Co-op.
- **Power Cell:** Boosts global **Energy Recharge** across all units.
- **Keen Edge:** Boosts global **Critical Strike Chance**.
- **Fatal Edge:** Boosts global **Critical Damage** multiplier.
- **Tempo Metronome:** Global Attack Speed / skill proc speed boost.
- **Recruit's Pride:** Boosts Common, Rare, and Epic Defender damage for smoother early-game waves.

### Epic Charms — Tactical Triggers & Avatar Synergy (6 Charms)
- **Giant Slayer:** Bonus damage against Chapter Bosses, Mid-Chapter Mini-Bosses, and Bounties.
- **Crowd Breaker:** Bonus damage against Chilled/Slowed, Frozen, Rooted, or Stunned enemies.
- **Merge Spark:** Chance when merging a 3-stack to skip a rarity tier (`Common x3 → Epic`, `Rare x3 → Legendary`; caps at Legendary so Champions remain recipe-crafted).
- **Vanguard Crest:** Improves **Post-Boss Draft** rarity weighting (higher odds of seeing Epic and Legendary Defenders in draft choices).
- **Captain's Banner:** Amplifies the Avatar's **Tile Captain** passive buff *(names/details subject to Commander rework)*.
- **Tactician's Hourglass:** Reduces the Avatar's **Track Disruptor** Active Skill cooldown *(names/details subject to Commander rework)*.

### Legendary Charms — Legendary Defender Specific (6 Launch Legendaries)
- **1-to-1 Legendary Coverage:** Dedicated signature charm for each of the **6 Launch Legendary Defenders** ([Unit Roster](./unit-roster-and-damage.md)), turning Legendary Defenders into strong standalone carries rather than mere Champion recipe fodder.
- **Signature Mechanic Upgrade:** Each Legendary Charm unlocks **1 signature mechanic upgrade at Lv 1** (rather than a flat damage buff) and scales that mechanic's non-flat parameters—proc chance, count, radius, Energy refund, or cadence—continuously per level.
- **No Carry-Over (Locked for Launch):** Buffs **only** its Legendary Defender and does **not** carry over when merged into a Carry Champion—preserving solo Legendary value and keeping Carry vs. Support Champion scaling balanced.
- **Drafted Launch Roster (details in unit files):**
  - **Twin-Cleave Shredder** (`L1_Goliath`): **Heavy Cleave Salvo** applies **Wounded** in its cone and can immediately trigger a **Cross-Slash Double Cleave**.
  - **Cluster Suppression** (`L2_Barrage`): **Saturation Salvo** drops delayed **sub-munition mines** that briefly **Root** survivors and refunds **Energy** per Controlled enemy hit.
  - **System Hijack** (`L3_Cipher`): **Shield-Break Overcharge** applies **Hacked** (ally hits feed Cipher Energy + pause abilities/shield regen) and **Phantom Protocol** bounces extra **ricochet rail-bolts** off unshielded/Hacked Bosses & Elites.
  - **Relay Resonance** (`L4_Helios`): Whenever an ally inside **Ion Grid** casts a **Tech Skill**, Helios fires a free **linked Ion Arc** at their target and refunds a slice of Energy.
  - **Pressurized Detonation** (`L5_Caustic`): Hitting an enemy at max **Acid** triggers an instant **Chemical Detonation**, cashing out an AoE burst of **Burn** upfront *(without removing Burn)* and **splashing Acid + Burn** onto untouched nearby bugs.
  - **Permafrost Fracture** (`L6_Zero`): **Shatter** upgrades leftover Chill into **Deep Frost** (heavier slow + **2-hit re-freeze**) and launches **homing Cryo Shards** that Chill and chain micro-Shatters.

---

## Sheet 3: Champion Charms (Locked Structure)

- **Separate from Champions:** Champion Charms (Mythic tier) live on their own sheet and upgrade independently from Champion unit levels.
- **1-to-1 Always-Active Coverage:** 1 permanent, non-swappable signature charm per Launch **Champion** (6 Carry Champions, 2 Support Champions).
- **Signature Mechanic Upgrade:** Unlocks **1 signature mechanic upgrade at Lv 1** and scales that mechanic's non-flat parameters continuously per duplicate level (multi-tier Lv 6/12 milestone unlocks remain exclusively on Defenders and Champions).
- **Exact Effects:** Mapped once the 8 Launch Champions are finalized.

---

## Lobby Pull & Currency Model (Locked)

Two core lobby currencies plus two dedicated pull materials—no separate Charm Keys needed:

- **Lobby Gold (Soft Currency):** Earned from matches, quests, and milestones *(distinct from in-match Match Gold)*. Funds **Utility Charm Draft-3 Rolls**, **Unit Recruitment pulls** (alongside Scrolls), and unit upgrades.
- **Gems (Premium / Milestone Currency):** Confirmed display name. Earned from milestones, first clears, and quests, and purchasable via microtransactions. Funds **4-tier Charm pulls** (alongside Charm Dust), Daily Shop pickups, and cosmetics.
- **Scrolls + Lobby Gold → Unit Recruitment:** Pulls **Defenders** (24 base units) and **Champion upgrades** (8 Champions).
- **Charm Dust + Gems → 4-Tier Charm Pulls:** Unified pool covering **Rare Charms**, **Epic Charms**, **Legendary Charms**, and **Champion Charms**, backed by independent **Legendary** and **Champion** pity counters. **Charm Dust is pull-only** (no separate direct-crafting exchange).
- **Champion Charm Wishlist (3 Slots):**
  - Separate system from Utility Focus; applies when a **Champion Charm** drop (or Champion pity) triggers, letting players select up to **3 Champions**.
  - **Open Pool (Includes Locked Champions):** Players can pull and wishlist charms for **any** Champion, including locked ones—pulled charms for locked Champions stay banked until unlocked.
  - **0 slots filled:** Flat equal drop odds across all Champions.
  - **3 slots filled:** Greatly increases drop odds, split **equally** across all 3 chosen Champions *(example placeholder at 8 Champions: 25% each = 75% combined)*.
  - **1–2 slots filled:** Grants a **slight** increase per chosen Champion—strictly above flat odds, never stronger than filling all 3 slots *(example placeholder: 18% for 1 slot, 21% each for 2 slots)* to prevent "leave slots empty to snipe 1 Champion" exploits.
  - **Late-Game Protection:** Once fewer than 3 unmaxed Champions remain, waive the `<3` slot penalty so remaining unmaxed picks keep the full per-slot boost.
- **Maxed Charm Overflow:** Pulling duplicates of any max-level pullable Charm (**Rare**, **Epic**, **Legendary**, or **Champion**) converts directly into bonus **Charm Dust** scaled by tier, feeding straight back into Charm pulls. *(Utility Charms prune at cap instead of overflowing.)*
- **Anti-P2W Guardrail:** Keep **Charm Dust** flowing generously from normal clears, Boss Chapters, Hard/Hell clears, and maxed-charm overflow so F2P players pull Charms continuously while **Gems** handle extra Charm pulls, Daily Shop, and cosmetics.

---

## Open Decisions

- **Utility Charms tuning:** Finalize Lobby Gold cost curve, per-charm level caps, Utility Focus roll count *(placeholder: 10 rolls)*, and Profile-Level Luck scaling table.
- **Pull & duplicate tuning:** Finalize drop rates across the 4 Charm tiers, independent Legendary & Champion pity thresholds, exact 1/2/3-slot Wishlist percentages, overflow Dust conversion rates, Daily Shop tier/currency rules, and per-tier duplicate upgrade curves.
- **Avatar alignment & numeric tuning:** Align **Captain's Banner** / **Tactician's Hourglass** naming after the Commander rework; tune numeric scaling curves across all Sheet 1–2 Charms (including the 6 drafted Legendary Signature Charms) and map **Champion Charms** once the 8 Launch Champions are finalized.
