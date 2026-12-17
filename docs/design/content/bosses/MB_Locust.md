# MB_Locust — Phase-Dart Locust

**Status:** Draft

## Identity

- **Working ID:** `MB_Locust`
- **Display Name:** Phase-Dart Locust *(working)*
- **Slot:** Mini-Boss (wave 5)
- **Chapter Trait:** Blitz

## Stats

- **HP Formula:** `Med` Mini-Boss baseline × chapter/wave curve
- **Speed · Shield:** `High` · `none` *(can receive Shield via `MOD_Overcharge`)*
- **Timer (seconds):** `35s–45s` *(non-lethal)*
- **Mob Cap Weight:** `0`

## Mechanics

- **Phase 1 (Surge Dash):** Spawns alongside the Wave 5 normal wave. Every `8s`, charges for `1s` then triggers a `2s` **Surge Dash** (burst speed around the track); `Stun` or `Freeze` cancels the dash early.
- **Telegraph:** Bright cyan thruster flare + rising high-pitched whirr `1s` before dashing.
- **Announcement Text:** *"Mid-Chapter Threat: Phase-Dart Locust incoming — bring Slows, Stuns, or Root!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E6_Impact` (`L6_Zero`, plus foundational `C6_Coolant`, `R6_Arc`)
- [x] At least one Class Active counter: `Tactician`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Free reroll + active-Chapter-weighted Enhanced Pull + bonus Match Gold & Dice + small Match Gold boost.
- **Fail Result:** Baseline free reroll + active-Chapter-weighted Enhanced Pull; **`B_Raptor` starts Wave 10 with shorter Sprint cooldowns**.
- **Hell Mode Pairing:** Inherits `MOD_Frenzy` / secondary trait under Dual-Trait modifiers.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Sleek winged blocky alien locust with glowing cyan rear jets; motion-streak trail during Surge Dash + sharp jet-whoosh SFX.

## Balance Notes

- Enhanced Pull on Wave 5 guarantees a Blitz soft-counter option (`E6_Impact` / Control) so Solo runs never get RNG-locked out of slows before `B_Raptor`.
