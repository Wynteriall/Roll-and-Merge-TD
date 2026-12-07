# Enemy Template

Copy this file to `../enemies/<WorkingID>.md`, delete everything above `---`, and fill in every section. Write `none` instead of deleting a section. After saving, update [Roster Coverage](../roster-coverage.md).

Fields marked `*` map to an existing `GameConfig` field. While `Status` is `Draft`, use qualitative bands (`Low/Med/High` or `TBD`) and lock exact numbers during the balance pass.

---

# <Working ID> — <Display Name or TBD>

**Status:** Draft · Locked · Implemented

## Identity

- **Working ID:** `<e.g. MOB_Runner>`
- **Display Name:** TBD
- **Category:** Normal · Elite · Chapter Add · Bounty
- **Specialization:** see [Roster Coverage](../roster-coverage.md#enemy-specializations)

## Stats

- **HP Formula\*:** base × growth^wave *(or `Low/Med/High` while Draft)*
- **Speed\*:**
- **Shield:** `none` or shield pool *(takes bonus **EMP** damage; Physical & Elemental hit at `1×`)*
- **Mob Cap Weight:** slots it fills (default 1)
- **Match Gold on Kill\*:**
- **Bounty Fields (Bounty only):** `none` or timer (seconds) · payout (Match Gold / Dice)

## Behavior

- **Ability:** `none` or 1 line (trigger → effect)
- **Chapter Trait Variant:** how it changes in waves 6–9 of each trait, or `none`

## Spawning

- **Waves:**
- **Group Size · Spawn Interval\*:**

## Counters

- **Countered By:** Specializations that handle it well

## Presentation

- **Model Notes · Death VFX · SFX:**

## Balance Notes

- Free-form tuning notes and open questions.
