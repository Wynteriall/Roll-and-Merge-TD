# Roll and Merge TD

A co-op Roblox tower defense remix of *Lucky Defense*: players summon, merge, and position units on a 6x3 grid to defend a shared oval track.

## Board & Units

**Unit**:
Umbrella term for all summonable fighters on a player's grid: **Defenders** (base rarity units) + **Champions** (Mythic-tier recipe units).
_Avoid_: Troop, guardian, tower, hero

**Defender**:
A base-rarity **Unit** (Common, Rare, Epic, or Legendary) summoned directly with **Dice** or drafted post-boss. Common–Epic Defenders stack up to `x3`; Legendary Defenders occupy `x1` stacks.
_Avoid_: Base troop, guardian

**Champion**:
A Mythic-tier **Unit** built from a Defender recipe (6 Carry Champions from Legendary Defenders 1-to-1, plus 2 Support Champions from Common–Epic recipes). Occupies a `x1` stack.
_Avoid_: Mythic (alone, when referring to the unit tier name)

**Tile**:
One of the 18 grid slots on a player's board, holding one **Stack**.
_Avoid_: Slot, cell

**Stack**:
Up to three identical Common, Rare, or Epic **Defenders** sharing one **Tile** while acting independently—attacks, procs, **Energy**, and auras scale per unit (Legendary Defenders and **Champions** occupy `x1` stacks).
_Avoid_: Group, pile

**Board Unit Cap**:
The maximum number of total **Units** allowed on a player's board (starts at 20, separate from the 18 **Tiles**; expandable via the **Expanded Barracks** Utility Charm).

**Specialization**:
The combat job a **Unit** or enemy is designed around, such as Control or Shred. Every **Unit** has one primary and at most one secondary.
_Avoid_: Role, class (reserved for avatar Classes)

**Faction**:
The narrative and visual group a **Unit** belongs to: four regular Defender factions (**Vanguard**, **Syndicate**, **Field Ops**, **Catalyst**) plus the Champion-only **Xeno-Lab** division.

**Physical**:
One of the three combat damage types alongside **EMP** and **Elemental**. Deals high raw damage against HP (hits Shields at `1×`) and scales with the **Wounded** debuff (which increases Physical damage taken).

**EMP**:
One of the three combat damage types alongside **Physical** and **Elemental**. Deals bonus damage against **Shields** (lasers, drones, orbital beams, electronic weapons) and scales with **Energy Recharge**.
_Avoid_: Magic, Tech (as a damage type)

**Elemental**:
One of the three combat damage types alongside **Physical** and **EMP**. Covers weaponized elemental damage and debuffs (**Cryo**, **Shock**, **Acid**, **Thermal**) and scales with **Energy Recharge** and status procs.

**Energy**:
The resource bar a **Unit** fills to cast its **Tech Skill**.
_Avoid_: Mana, MP

**Energy Recharge**:
The rate at which a **Unit** builds **Energy** (scales **EMP**, **Elemental**, and any **Physical** unit with a **Tech Skill**).
_Avoid_: MP Regen, mana regen, mana regeneration

**Tech Skill**:
An active ability a **Unit** casts when its **Energy** fills. Optional for any **Unit** regardless of rarity or Damage Type; deals the unit's own Damage Type unless noted.
_Avoid_: Mana Skill, ultimate, special

**Working ID**:
The stable, short identifier key of a **Unit**, enemy, or boss used in design docs and config (`C1_`–`L1_` Defenders, `CH1_` Champions, `MOB_` enemies, `B_` bosses — e.g. `C1_Stunner`, `CH1_Overlord`, `MOB_Runner`, `B_Colossus`), paired with a player-facing Display Name.
_Avoid_: Codename, placeholder name

## Economy & Meta

**Match Gold**:
The in-match macro currency spent only on upgrades (Dice Generator, Summon Odds, Base Damage), never on summoning **Defenders** directly. Distinct from persistent **Lobby Gold**.

**Lobby Gold**:
Persistent out-of-match currency spent on **Defender**/**Champion** upgrades (with Scrolls) and Utility **Charm** Draft-3 rolls.

**Dice**:
The in-match action currency spent on summoning **Defenders**, peel rerolling, and High-Tier (Legendary/Champion) upgrades.
_Avoid_: Lucky Stones, stones, gems

**Dice Generator**:
The upgradeable passive that pays **Dice** every second.

**Charms**:
Permanent, account-wide passive meta progression organized into 3 sheets (Utility, Core, and Champion Charms). Replaces *Lucky Defense*'s Artifacts.
_Avoid_: Artifacts (in remix design docs)

## Match Flow

**Chapter**:
A block of 10 waves sharing one boss trait, ending in a **Chapter Boss**.

**Mini-Boss**:
The timed boss at wave 5 of a **Chapter**. Failing its timer is non-lethal.

**Chapter Boss**:
The timed boss at wave 10 of a **Chapter**. Failing its timer ends the run.
_Avoid_: Final boss, wave boss

**Mob Cap**:
The maximum number of enemies allowed on the track before the **Overflow Countdown** starts.
_Avoid_: Enemy limit, wave limit

**Overflow Countdown**:
The 10-second timer that runs while the **Mob Cap** is reached. The run ends if it reaches 0.

**Soft Counter**:
A **Unit** or Class Active that makes a boss trait easier without being required to beat it.
_Avoid_: Hard counter, check

**Mothership Breach**:
The solo TD counter-invasion climb up the alien **Mothership**'s Decks/Sectors, awarding solo leaderboard rank and server-wide milestone buffs.
_Avoid_: Tower Ascension, Solo Tower

## Knowledge, Sandbox & Telemetry

**Field Manual**:
The in-game **Codex** and on-demand tutorial documenting every keyword, damage type, debuff, **Enemy & Boss** mechanic, **Champion** recipe, gamble, and pull rate. Paired with inline tap-to-explain keyword popovers across all UI cards.
_Avoid_: External wiki dependency

**Unit Skill Preview**:
The instant live 3D mini-stage inside the **Units** inspector that lets players preview any owned or locked **Unit**'s Basic Attack, **Tech Skill**, and `Lv 1` / `Lv 6` / `Lv 12` / Signature **Charm** upgrades without loading a match.

**Testing Sandbox**:
The unrestricted private `6×3` testing arena (entered from the **Units** menu or HUD) where players can place any owned or locked **Unit**, change levels (`1–12`), stacks, **Charms**, and **Classes**, and test synergies against custom dummies or real **Chapter Boss** / Wave presets with zero reward payouts.

**Combat Telemetry**:
The multi-role analytics system tracking per-unit Damage/DPS, Boss & Shield damage, debuff/control/support uptime, and **Match Gold**/**Dice** generated across Live Matches and the **Testing Sandbox**. Surfaced to players as **`Battle Stats`** (collapsible live drawer) and **`Match Report`** (end-of-match breakdown).

