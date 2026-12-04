# Roll and Merge TD

A co-op Roblox tower defense remix of *Lucky Defense*: players summon, merge, and position troops on a 6x3 grid to defend a shared oval track.

## Board & Troops

**Troop**:
A summonable fighter that occupies a **Tile** on a player's grid.
_Avoid_: Unit (in design docs), tower, hero

**Tile**:
One of the 18 grid slots on a player's board, holding one **Stack**.
_Avoid_: Slot, cell

**Stack**:
Up to three identical **Troops** on one **Tile** that attack as one.
_Avoid_: Group, pile

**Specialization**:
The combat job a **Troop** or enemy is designed around, such as Control or Shred. Every **Troop** has one primary and at most one secondary.
_Avoid_: Role, class (reserved for avatar Classes)

**Mana Skill**:
An active ability a **Troop** casts when its mana fills. Optional for any **Troop**, regardless of rarity.
_Avoid_: Ultimate, special

**Working ID**:
The stable, theme-free name of a **Troop**, enemy, or boss used in design docs until a Display Name is chosen.
_Avoid_: Codename, placeholder name

## Economy

**Gold**:
The macro currency spent only on upgrades, never on summoning **Troops**.

**Lucky Stones**:
The action currency spent on summoning, peel rerolling, and Mythic upgrades.
_Avoid_: Stones (alone), gems

**Stone Generator**:
The upgradeable passive that pays **Lucky Stones** every second.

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
A **Troop** or Class Active that makes a boss trait easier without being required to beat it.
_Avoid_: Hard counter, check
