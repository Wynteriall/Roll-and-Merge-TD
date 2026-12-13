# MB_Siren — Static Siren

**Status:** Draft

## Identity

- **Working ID:** `MB_Siren`
- **Display Name:** Static Siren *(working)*
- **Slot:** Mini-Boss (wave 5)
- **Chapter Trait:** Disruptor

## Stats

- **HP Formula:** `Med` Mini-Boss baseline × chapter/wave curve
- **Speed · Shield:** `Med` · `Light` (`~25%` EHP; takes bonus **EMP** damage)
- **Timer (seconds):** `35s–45s` *(non-lethal)*
- **Mob Cap Weight:** `0`

## Mechanics

- **Phase 1 (Static Lock):** Spawns alongside the Wave 5 normal wave. Every `9s`, telegraphs (`1.5s` purple tile reticle) then **Silences/Locks `2` random occupied tiles** for `4s`. Dragging your **Player Avatar** onto a locked tile instantly cleanses it (and grants brief cleanse immunity).
- **Telegraph:** Purple targeting reticle + static crackle on the `2` chosen grid tiles `1.5s` before lock lands.
- **Announcement Text:** *"Mid-Chapter Threat: Static Siren incoming — spread DPS and drag your Avatar to cleanse!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E3_StimTech`, `E2_Deadeye`, `E4_Orbital` (`L1_Goliath` Silence-immune, `L2_Barrage`, `L3_Cipher`, `L4_Helios`)
- [x] At least one Class Active counter: Any (`Avatar Cleanse` on tile drag)
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Free reroll + active-Chapter-weighted Enhanced Pull + bonus Match Gold & Dice + small Match Gold boost.
- **Fail Result:** Baseline free reroll + active-Chapter-weighted Enhanced Pull; **`B_NullWeaver` locks `+1` extra tile per cast**.
- **Hell Mode Pairing:** Inherits `MOD_Static` / secondary trait under Dual-Trait modifiers.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Winged bio-emitter moth with glowing violet static coils; crisp purple grid reticles + zap SFX + satisfying cyan chime when cleansed by Avatar.

## Balance Notes

- Teaches Avatar drag-to-cleanse and unit swap-dodging early so players know how to counter `B_NullWeaver` on Wave 10.
