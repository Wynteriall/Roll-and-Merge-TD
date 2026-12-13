# B_NullWeaver — Bio-EMP Overseer

**Status:** Draft

## Identity

- **Working ID:** `B_NullWeaver`
- **Display Name:** Bio-EMP Overseer *(working)*
- **Slot:** Chapter Boss (wave 10)
- **Chapter Trait:** Disruptor

## Stats

- **HP Formula:** `Med–High` Disruptor Boss curve × chapter/mode multiplier
- **Speed · Shield:** `Med` · `Med` (`~30%` EHP; takes bonus **EMP** damage)
- **Timer (seconds):** `60s` *(lethal on expiry)*
- **Mob Cap Weight:** `0` *(solo-spawn timed boss)*

## Mechanics

- **Phase 1 (`100%–50%` HP — Grid Lockdown):** Every `10s`, paints a clear **`2s` purple target reticle** on `3` random occupied tiles, then **Stuns/Freezes those tiles for `5s`**. Players can **swap a unit out of the tile during the `2s` wind-up to dodge**, or **drag their Player Avatar across locked tiles to cleanse them immediately** (granting a brief `3s` cleanse-immunity buffer).
- **Phase 2 (`<50%` HP — Blackout Pulse):** Prioritizes locking the player's **highest-tier occupied stack** among its targets and drains a burst of Energy from locked tiles, rewarding spread-out DPS, Silence-immune carries (`L1_Goliath`, `CH2`), and active Avatar micro.
- **Telegraph:** `2s` bright purple crosshair reticles + rising static siren on targeted tiles (with visual/accessibility shape cues for colorblind settings).
- **Announcement Text:** *"DISRUPTOR CHAPTER: Bio-EMP Overseer — locks grid tiles. Spread DPS, swap to dodge, and cleanse with Avatar!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E3_StimTech`, `E2_Deadeye`, `E4_Orbital` (`L1_Goliath` Silence-immune, `L2_Barrage`, `L3_Cipher`, `L4_Helios`)
- [x] At least one Class Active counter: Any (`Avatar Cleanse` on tile drag)
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Match Gold + Dice + Defender-only Post-Boss Draft (Co-op) or Chapter Clear rewards (Mothership Breach).
- **Fail Result:** Run ends immediately when Boss timer expires.
- **Hell Mode Pairing:** Pairs cleanly with `Colossus` (shielded lock pressure), `Blitz` (locks control tiles), or `Swarm` (locks Splash tiles) under `MOD_DualTrait`.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Hovering blocky spider-orb weaver ringed by crackling violet EMP pylons; distinct arc-beams to locked tiles + eerie pulsing electronic boss track.

## Balance Notes

- Always enforce a `3s` post-cleanse immunity window and never target more than half a player's active occupied tiles so low-unit boards stay fair on mobile touch controls.
