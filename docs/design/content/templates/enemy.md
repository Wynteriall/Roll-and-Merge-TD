# Enemy Template

Copy this file to `../enemies/<WorkingID>.md` and fill in every section. Write `none` instead of deleting a section. After saving, update [Roster Coverage](../roster-coverage.md).

Fields marked `*` map to an existing `GameConfig` field.

---

# <Working ID> — <Display Name or TBD>

**Status:** Draft · Locked · Implemented

## Identity

- **Working ID:** `<e.g. E_Runner>`
- **Display Name:** TBD
- **Category:** Normal · Elite · Chapter Add · Bounty
- **Specialization:** see [Roster Coverage](../roster-coverage.md#enemy-specializations)

## Stats

- **HP Formula\*:** base × growth^wave
- **Speed\*:**
- **Armor:** reduced by Defense Reduction
- **Mob Cap Weight:** slots it fills (default 1)
- **Match Gold on Kill\*:**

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
