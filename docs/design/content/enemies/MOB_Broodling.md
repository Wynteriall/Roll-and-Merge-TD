# MOB_Broodling — Hive Broodling

**Status:** Draft

## Identity

- **Working ID:** `MOB_Broodling`
- **Display Name:** Hive Broodling *(working)*
- **Category:** Chapter Add
- **Specialization:** Basic

## Stats

- **HP Formula\*:** `Very Low` (`0.25×–0.35×` Drone baseline) × chapter/wave curve
- **Speed\*:** `Med–High`
- **Shield:** `none`
- **Mob Cap Weight:** `1` *(pressures the 60-mob Overflow Countdown rapidly)*
- **Match Gold on Kill\*:** `Very Low` (`0` or minimal when spawned by Bosses to prevent infinite farm exploits)
- **Bounty Fields (Bounty only):** `none`

## Behavior

- **Ability:** `none` (spawned mid-track in clusters by `MOB_Pod`, `Hive Fission` Elites, and Swarm Bosses)
- **Chapter Trait Variant:** `Swarm` → primary add spawned on Splitter deaths and during Boss phases

## Spawning

- **Waves:** Spawned on-death by `MOB_Pod` / `Hive Fission` and periodically by Swarm Mini-Boss & Boss
- **Group Size · Spawn Interval\*:** `2–3` per `MOB_Pod`; `4–8` per Boss spawn pulse

## Counters

- **Countered By:** Splash DPS (`C4_Scatter`, `R5_DroneOp`, `E5_Thermite`, `L4_Helios`), `Burn` death-spread

## Presentation

- **Model Notes · Death VFX · SFX:** Tiny blocky glowing grub/mite; crisp mini-pop VFX (pooled/culled aggressively under Reduced/Minimal VFX settings).

## Balance Notes

- Zero/minimal gold on Boss-summoned Broodlings prevents players from intentionally stalling Swarm Bosses for infinite Match Gold.
