# MB_Broodmother — Spore Carrier

**Status:** Draft

## Identity

- **Working ID:** `MB_Broodmother`
- **Display Name:** Spore Carrier *(working)*
- **Slot:** Mini-Boss (wave 5)
- **Chapter Trait:** Swarm

## Stats

- **HP Formula:** `Med` Mini-Boss baseline × chapter/wave curve
- **Speed · Shield:** `Med–Slow` · `none`
- **Timer (seconds):** `35s–45s` *(non-lethal)*
- **Mob Cap Weight:** `0` *(spawned `MOB_Broodling`s count `1` each toward the 60-mob Overflow Cap)*

## Mechanics

- **Phase 1 (Brood Hatch):** Spawns alongside the Wave 5 normal wave. Every `8s`, hatches `4` `MOB_Broodling`s onto the track (plus `4` more on death), testing Splash DPS and 60-mob cap safety.
- **Telegraph:** Glowing green-amber dorsal sacs swell for `1.2s` + wet chittering SFX before releasing Broodlings.
- **Announcement Text:** *"Mid-Chapter Threat: Spore Carrier incoming — bring Splash & Multi-Target AoE!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E5_Thermite` (`L1_Goliath`, `L4_Helios`, `L5_Caustic`, `L6_Zero`, plus foundational `C4_Scatter`, `R5_DroneOp`)
- [x] At least one Class Active counter: `Broker`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Free reroll + active-Chapter-weighted Enhanced Pull + bonus Match Gold & Dice + small Match Gold boost.
- **Fail Result:** Baseline free reroll + active-Chapter-weighted Enhanced Pull; **`B_HiveQueen` starts Wave 10 with `+1` extra Hive Guard wave**.
- **Hell Mode Pairing:** Inherits `MOD_Fission` / secondary trait under Dual-Trait modifiers.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Hunched blocky brood-beetle carrying glowing egg clusters; spore-burst VFX on hatch + chittering swarm sting.

## Balance Notes

- Spawned `MOB_Broodling`s award `0`/minimal gold so stalling the Mini-Boss never becomes a Match Gold exploit.
