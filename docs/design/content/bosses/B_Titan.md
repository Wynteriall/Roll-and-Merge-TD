# B_Titan — Siege Dreadnought

**Status:** Draft

## Identity

- **Working ID:** `B_Titan`
- **Display Name:** Siege Dreadnought *(working)*
- **Slot:** Chapter Boss (wave 10)
- **Chapter Trait:** Colossus

## Stats

- **HP Formula:** `Very High` Colossus Boss curve × chapter/mode multiplier
- **Speed · Shield:** `Slow` (Phase 1) → `Med-Slow` (Phase 2) · `High` Aegis Shield (`~40%` of total EHP; takes bonus **EMP** damage; Physical & Elemental hit `1×`)
- **Timer (seconds):** `60s` *(lethal on expiry)*
- **Mob Cap Weight:** `0` *(solo-spawn timed boss)*

## Mechanics

- **Phase 1 (`100%–50%` HP — Aegis Carapace):** Marches steadily around the oval track behind a massive HP pool and heavy Energy Shield, punishing un-shredded low-tier flat damage.
- **Phase 2 (`<50%` HP — Molten Carapace):** Sheds outer armor plates with a dramatic roar, gaining a permanent **`+25%` move speed push** and triggering **one fresh Shield bar** (`~30%` max Shield) to force a final burst finish.
- **Telegraph:** `2s` glowing amber crack + screen-edge warning pulse + deep insectoid roar at `50%` HP before shedding plates and activating the Phase 2 Shield.
- **Announcement Text:** *"COLOSSUS CHAPTER: Siege Dreadnought — massive HP & Shields. Draft Shred, EMP, and Boss Killers!"*

## Counter Guardrails

All three must pass before the status can be `Locked`.

- [x] At least one Epic Defender soft counter (plus Legendary soft counter(s)): `E1_Siege`, `E2_Deadeye`, `E4_Orbital` (`L1_Goliath`, `L2_Barrage`, `L3_Cipher`, `L5_Caustic`)
- [x] At least one Class Active counter: `Breaker`
- [x] No Champion-only hard check

## Outcomes

- **Clear Reward:** Match Gold + Dice + Defender-only Post-Boss Draft (Co-op) or Chapter Clear rewards (Mothership Breach).
- **Fail Result:** Run ends immediately when Boss timer expires.
- **Hell Mode Pairing:** Cleanly pairs with `Disruptor` (tile locks during DPS race), `Blitz` (faster Phase 2 rush), or `Swarm` (adds pressure during Shield break) under `MOD_DualTrait`.

## Presentation

- **Model Notes · Arena VFX · Music Sting:** Towering blocky obsidian-and-ember dreadnought beetle with glowing furnace core exposed in Phase 2; heavy shield-shatter shockwave VFX + deep brass/percussion boss loop.

## Balance Notes

- Primary benchmark boss for Boss Rush and `%Max HP` Legendary/Champion scaling (`L2_Barrage`, `L3_Cipher`, `CH2`, `CH3`).
