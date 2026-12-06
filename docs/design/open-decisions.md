# Open Decisions for Next Session

- **Champion gamble details:** Push-your-luck gambles are **confirmed** for Champions; finalize *which* Champions carry gambles and each gamble's failure penalty (delete, downgrade, or lockout) during Champion drafting.
- **Concrete unit roster mapping:** Assigning exact Mini-Lore, faction slots, specializations, Boss Chapter soft-counters, and recipes across the 24 Defenders and 8 Champions. Track progress in [Roster Coverage](./content/roster-coverage.md).
- **Enemy specialization list:** Unit specializations are locked; sign off on the draft enemy specializations in [Roster Coverage](./content/roster-coverage.md#enemy-specializations).
- **Hard Mode Side Dungeon and Avatar rules:** How the Avatar and unit swapping interact with secondary Hard Mode objectives.
- **Lobby economy and monetization:** Finalizing how Class/Commander Mastery, Defender & Champion upgrades (Scrolls + Lobby Gold), 3-sheet Charms (Lobby Gold Utility Draft-3; Charm Dust + Gems for Rare/Epic/Legendary/Champion pulls), and Roblox cosmetics coexist without pay-to-win friction.
- **Charm tuning & drop tables:** Finalizing Utility tuning (Lobby Gold curve, per-charm caps, Utility Focus count, Profile-Level Luck), 4-tier Charm drop/pity rates, 1/2/3-slot Champion Wishlist weights, overflow Dust rates, 6 `"A or B"` charm mechanics, and exact Legendary/Champion Charm effects once units are mapped.
- **Numeric balance pass watch-items (from roster simulation):** (1) tune Wave 1–5 HP gently so utility-heavy Common openers (`C3_Collector`, `C5_Relay`, `C6_Coolant`) don't brick early waves; (2) verify `L2_Barrage` **Cluster Suppression** Root timing/placement so enemies aren't pinned outside front-row `Short`/`Mid` kill zones.

## Resolved

- **World theme, tone & factions:** Modern tactical + *Lucky Defense* blocky Roblox charm vs. alien bugs; 4 regular Defender factions (**Vanguard**, **Syndicate**, **Field Ops**, **Catalyst**) + Champion-only **Xeno-Lab** (1 Launch Champion). See [World, Tone & Factions](./units-and-meta/world-and-factions.md).
- **Damage types & debuffs:** **Physical** (HP; scales with **Wounded**), **EMP** (bonus vs. Shields; Energy Recharge), and **Elemental** (debuffs/DoTs: **Acid**, **Burn**, **Chill → Freeze**, **Stun**, **Root**). Carry Champions split `2 Physical · 2 EMP · 2 Elemental`. See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#damage-model-3-damage-types).
- **Unit specializations & tier spread:** 7 unit specializations locked (+ `Multi-Target` attack shape), distributed across Common–Epic Defenders rather than locked to Champions. See [Roster Coverage](./content/roster-coverage.md#specializations).
- **Champion push-your-luck gambles:** Confirmed for Launch Champions (per-Champion odds/failure penalties decided during Champion drafting). See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#champion-recipes-62-split).
- **Dice Generator payout trigger:** Per second. See [Core Economy](./core/economy.md).
- **Loss conditions:** Mob Cap Overflow Countdown (10s) or Chapter Boss timer. See [Wave Structure](./match-flow/wave-structure.md#loss-conditions).
- **Entity documentation format:** One file per unit, enemy, and boss from shared templates. See [Content](./content/README.md).
- **`%Max HP` scaling reserved for Legendaries & Champions:** Common–Epic Boss Killers use bonus Boss-damage multipliers rather than `%Max HP`, preventing `x3` Epic stacks from out-scaling `x1` Legendaries while keeping Wave 20 Colossus fair. See [Unit Roster](./units-and-meta/unit-roster-and-damage.md#tier-specialization-distribution--low-tier-breakpoints).
