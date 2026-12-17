# MB_GoliathBeetle — Goliath Siege Beetle

**Status:** Draft

## Identity

- **Working ID:** `MB_GoliathBeetle`
- **Display Name:** Goliath Siege Beetle *(working)*
- **Slot:** Mini-Boss (wave 5)
- **Chapter Trait:** Colossus

## Stats

- **HP Formula:** `High` Mini-Boss baseline × chapter/wave curve
- **Speed · Shield:** `Slow` · `Med` Aegis Shield (`~35%` of total EHP; takes bonus **EMP** damage; Physical & Elemental hit `1×`)
- **Timer (seconds):** `35s–45s` *(non-lethal)*
- **Mob Cap Weight:** `0` *(timed Mini-Boss never triggers Overflow Countdown)*

## Mechanics

- **Phase 1 (Shell Hardening):** Spawns alongside the Wave 5 normal wave. Every `10s`, triggers a `1.5s` amber glow and refreshes a small Shield pulse (`~15%` max Shield) unless broken/burst down.
- **Telegraph:** Golden-amber carapace pulse + heavy metallic clamp SFX before Shield refresh.
- **Announcement Text:** *"Mid-Chapter Threat: Goliath Siege Beetle incoming — bring Shred or EMP!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E1_Siege`, `E2_Deadeye`, `E4_Orbital` (`L1_Goliath`, `L2_Barrage`, `L3_Cipher`, `L5_Caustic`)
- [x] At least one Class Active counter: `Breaker`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Free reroll + active-Chapter-weighted Enhanced Pull + bonus Match Gold & Dice + small Match Gold boost.
- **Fail Result:** Baseline free reroll + active-Chapter-weighted Enhanced Pull; **`B_Titan` starts Wave 10 with `+25%` Shield capacity**.
- **Hell Mode Pairing:** Inherits `MOD_Overcharge` / secondary trait when Dual-Trait modifiers are active.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Oversized blocky armored rhino-beetle with glowing amber plate seams and translucent cyan Shield rim; heavy stomp dust VFX + low horn sting on spawn.

## Balance Notes

- Serves as a live Wave 5 check for whether the player's board has Shred (`Wounded`/`Acid`) or EMP Shield break before Wave 10 `B_Titan`.
