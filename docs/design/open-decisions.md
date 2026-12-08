# Open Decisions for Upcoming Sessions

## Active Focus Tracks (Separate Draft Notes — Pick One Per Session)

Champions are **paused** for now to keep momentum high on the broader game vision. Each brainstorm topic below has its own note ready for a focused follow-up session:

- **[Live Spectating Architecture](./lobby-and-liveops/lobby-and-spectating.md#seeing-live-matches--spectating-draft--open-follow-up):** 3D Sky-Carrier HQ layout, tiers, Palette A, and module roster are **locked**; remaining open question is same-server arenas vs. sub-place `TeleportService` spectating.
- **[Game Modes, Story Framing & Leaderboards](./multiplayer/game-modes.md):** 2P & 4P Co-op (main alien-defense grind), **Mothership Breach** (solo counter-invasion, extra rewards, highest-player leaderboard, and server-wide milestone celebration buffs), and PvP sparring (MMR + leaderboard rewards).
- **[Clans & Rotating Weekly Events](./lobby-and-liveops/clans-and-events.md):** *Survivor.io*-inspired Clans, Clan Shop, Clan vs. Clan Expeditions, and rotating weekly ticket/chest events (see [Survivor.io reference](../reference/meta-and-analysis/survivor-io-liveops.md)).

## Paused / Resume Later: Champion Design (Breadth-First, 5 Passes)

Design all 8 Champions together from broad synergies down to unit sheets (Pass 1 Synergies → Pass 2 Factions & Gambles → Pass 3 Recipes & Ingredient Load → Pass 4 Kits/Spikes/Charms → Pass 5 Unit Sheets). Use pure Tower Defense / *Roll and Merge TD* framing (avoid MOBA character references).

### Pass 1 Status (5 / 8 Concepts Slotted · 3 Open)

- **Slotted Pass 1 Concepts:**
  - **`CH1` (Physical · from `L1_Goliath`):** **Melee Crit-Splash Blademaster** — melee basic attacks trigger **Splash AoE** whenever a Critical Hit lands; passive kill-stack increases **Crit Damage + Attack Speed**; Tech Skill scales directly with **Attack Speed** (rapid multi-slash flurry).
  - **`CH5` (Elemental · Xeno-Lab · from `L5_Caustic`):** **Evolving Bio-Apex** — captured alien specimen that mutates mid-match and scales off total enemy debuff density + Crit-able Elemental DoTs.
  - **`CH6` (Elemental · from `L6_Zero`):** **Elemental Reaction Conductor** — combines mixed statuses (`Cryo`, `Shock`, `Burn`, `Acid`) into explosive cross-elemental chain reactions.
  - **`CH7` (Support 1 · Common–Epic · No Economy):** **Ally-Side Echo Synchronizer** — links 6×3 grid tiles to echo ally attacks/Tech Skills, share buff uptime, and resist Disruptor locks.
  - **`CH8` (Support 2 · Common–Epic · No Economy):** **Enemy-Side Vortex & Damage-Link** — pulls/clumps enemies on the shared track and splashes Boss/Elite damage + debuffs across both Co-op boards.
- **Open Discussion When Resuming (`CH2`–`CH4`):** Lock playstyles for the final 3 Carry slots to cover remaining roster gaps (**dedicated Wave 40–50 Boss Killers**, **back-row/global Disruptor safety**, **at least one Zero-Energy / Silence-immune Carry**, and **distinct TD toys**):
  - **`CH2` (Physical · Back-Row Boss Killer · from `L2_Barrage`):** Candidates — **Bounty-Hunter Executioner** *(Zero-Energy, Silence-immune, permanently scales from Bounty/Mini-Boss/Boss kills)* vs. **Overclocked Siege Walker** *(push-your-luck heavy artillery mode)* vs. **Track Minefield Trapper** / **Loaded-Dice Gambler** / **Dual-Mode Stance**.
  - **`CH3` (EMP · Boss Killer · from `L3_Cipher`):** Candidates — **Orbital Sky-Laser** *(Global continuous EMP beam locking Bosses across the shared track)* vs. **Merge-Powered Rail Mech** *(permanently upgrades EMP array on every 3-stack Merge / Defender Sell)*.
  - **`CH4` (EMP · Mob Clearer · from `L4_Helios`):** Candidates — **Drone-Swarm Carrier** *(Summoner launching autonomous EMP drone squads over the track)* vs. **Domino EMP Chain-Bomber** *(unstable EMP charges that chain-detonate on Shield-break or kill)*.
- **Follow-On Passes (After `CH2`–`CH4` Lock):**
  - **Pass 2:** Assign the 7 human-faction slots (`2/2/2/1` across Vanguard, Syndicate, Field Ops, Catalyst alongside Xeno-Lab) and assign **Push-Your-Luck Gambles** + failure penalties (delete, downgrade, or lockout).
  - **Pass 3:** Map all 18 Common–Epic Defenders across the 8 Champion recipes with balanced ingredient load (1–2 recipes each, zero orphans).
  - **Pass 4–5:** Flesh out Lv 1/6/12 spikes, Boss soft counters, Champion Signature Charms, and write `CH1`–`CH8` unit sheets.

## Other Open Decisions

- **Champion gamble details:** Push-your-luck gambles are **confirmed** for Champions; finalize *which* Champions carry gambles and each gamble's failure penalty (delete, downgrade, or lockout) during Champion Pass 2.
- **Concrete unit roster mapping:** 24 / 24 Launch Defenders drafted; finish 8 / 8 Champions (Pass 1–5 above), then enemies and bosses. Track progress in [Roster Coverage](./content/roster-coverage.md).
- **Hard Mode Side Dungeon and Avatar rules:** How the Avatar and unit swapping interact with secondary Hard Mode objectives.
- **Lobby economy and monetization:** Finalizing how Class/Commander Mastery, Defender & Champion upgrades (Scrolls + Lobby Gold), 3-sheet Charms (Lobby Gold Utility Draft-3; Charm Dust + Gems for Rare/Epic/Legendary/Champion pulls), the locked **Permanent Coalition Pass (Gems)** + **Tactical AFK Patrol** (see [QoL Benefits, Tactical AFK Patrol & Quests](./lobby-and-liveops/retention-and-benefits.md)), **Clan Shop / Weekly Events** (see [Clans & Rotating Weekly Events](./lobby-and-liveops/clans-and-events.md)), and Roblox cosmetics coexist without pay-to-win friction.
- **Charm tuning & drop tables:** Finalizing Utility tuning (Lobby Gold curve, per-charm caps, Utility Focus count, Profile-Level Luck), 4-tier Charm drop/pity rates, 1/2/3-slot Champion Wishlist weights, overflow Dust rates, and exact Legendary/Champion Charm tuning once Champions are mapped.
- **Numeric balance pass watch-items (from roster simulation):** (1) tune Wave 1–5 HP gently so utility-heavy Common openers (`C3_Collector`, `C5_Relay`, `C6_Coolant`) don't brick early waves; (2) verify `L2_Barrage` **Cluster Suppression** Root timing/placement so enemies aren't pinned outside front-row `Short`/`Mid` kill zones.

## Resolved

- **QoL Benefits, Permanent Gem Pass & Tactical Sandbox AFK Patrol:** Locked free weekends + `3` weekday combined 2x Match Tickets, Co-op opt-in 2x Speed vote (`1x` PvP), **Roblox Premium** unlimited weekday 2x + `+1` Quick Patrol + `+10%` Patrol rewards, **Permanent Coalition Pass** (buyable strictly with **Gems**, one-time permanent unlock, `+2` Quick Patrols + `+20%` Patrol rewards, stacks with Premium), owned-units `6×3` **Tactical Sandbox AFK Patrol** with level-grown Rarity Slot Limits & live Calibration benchmark (`24h` offline cap; Lobby Gold + Scrolls + Charm Dust + XP), richer **Quick Patrol** (`1` free + Rewarded Video Ad + pass bonuses, zero Gem buys), and Quick Patrol **Event Quests** awarding Event Tickets. See [QoL Benefits, Tactical AFK Patrol & Quests](./lobby-and-liveops/retention-and-benefits.md).
- **Enemy Specializations (6 tags):** Locked the 6 base Enemy Specializations (`Basic`, `Tank`, `Runner`, `Splitter`, `Shielded`, `Disruptor`), keeping `Shielded` strictly as a **Shield** pool (bonus EMP damage; zero hard damage-type immunities). See [Roster Coverage](./content/roster-coverage.md#enemy-specializations).
- **Sheet 1–2 Charm mechanics & Rare Crit Damage addition:** Locked all 6 previously TBD Charm mechanics—**Discount Token** (Dice refund chance on Peel-Reroll), **Sundering Blade** (flat % bonus damage vs. any debuffed enemy, non-stacking per debuff, shared in Co-op), **Power Cell** (global Energy Recharge), **Keen Edge** (global Crit Chance), **Merge Spark** (chance on 3-stack merge to skip a rarity tier: `Common → Epic`, `Rare → Legendary`, capped at Legendary), and **Vanguard Crest** (higher Post-Boss Draft rarity weighting)—and added **Fatal Edge** (global Crit Damage) for a `6 Rare · 6 Epic · 6 Legendary` Core sheet. See [Charms](./units-and-meta/charms.md).
- **3D Lobby Architecture, Palette & Mode Rename:** Locked the **Symmetrical 3-Tier Floating Sky-Carrier HQ** above clouds (`Y=0 / +4 / +8` with open South Arrival Photo Deck), **Palette A** (Light-Alloy + Cyan HQ ↔ Obsidian + Ember-Red Mothership), **15 color-coded modules** with NW Sunset Pier Leaderboards (Placement A) and Battlepass relocated to SE terrace, low-end forced-perspective Mothership render budget, and the rename **Solo Tower Ascension → Mothership Breach**. See [3D Lobby — Floating Sky-Carrier HQ](./lobby-and-liveops/lobby-and-spectating.md).
- **Champion guardrails (Pass 1):** **Xeno-Lab** is locked as a **Carry Champion** (tentatively `CH5` Elemental); **Support Champions (`CH7`, `CH8`) carry no Economy**; Champions must be **distinct rule-breaking playstyles** (not linear upgrades of their Legendary ingredients). See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#champion-recipes-62-split) and [Roster Coverage](./content/roster-coverage.md#champion-tracker).
- **World theme, tone & factions:** Modern tactical + *Lucky Defense* blocky Roblox charm vs. alien bugs; 4 regular Defender factions (**Vanguard**, **Syndicate**, **Field Ops**, **Catalyst**) + Champion-only **Xeno-Lab** (1 Launch Champion). See [World, Tone & Factions](./units-and-meta/world-and-factions.md).
- **Damage types & debuffs:** **Physical** (HP; scales with **Wounded**), **EMP** (bonus vs. Shields; Energy Recharge), and **Elemental** (debuffs/DoTs: **Acid**, **Burn**, **Chill → Freeze**, **Stun**, **Root**). Carry Champions split `2 Physical · 2 EMP · 2 Elemental`. See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#damage-model-3-damage-types).
- **Unit specializations & tier spread:** 7 unit specializations locked (+ `Multi-Target` attack shape), distributed across Common–Epic Defenders rather than locked to Champions. See [Roster Coverage](./content/roster-coverage.md#specializations).
- **Champion push-your-luck gambles:** Confirmed for Launch Champions (per-Champion odds/failure penalties decided during Champion drafting). See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#champion-recipes-62-split).
- **Dice Generator payout trigger:** Per second. See [Core Economy](./core/economy.md).
- **Loss conditions:** Mob Cap Overflow Countdown (10s) or Chapter Boss timer. See [Wave Structure](./match-flow/wave-structure.md#loss-conditions).
- **Entity documentation format:** One file per unit, enemy, and boss from shared templates. See [Content](./content/README.md).
- **`%Max HP` scaling reserved for Legendaries & Champions:** Common–Epic Boss Killers use bonus Boss-damage multipliers rather than `%Max HP`, preventing `x3` Epic stacks from out-scaling `x1` Legendaries while keeping Wave 20 Colossus fair. See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#tier-specialization-distribution--low-tier-breakpoints).
