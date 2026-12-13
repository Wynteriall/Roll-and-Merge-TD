# Content: Units, Enemies & Bosses

One Markdown file per entity, all following a shared template.

## Workflow

1. Check [World, Tone & Factions](../units-and-meta/world-and-factions.md) and [Roster Coverage](./roster-coverage.md) for faction fit and gaps.
2. Copy the matching template into its folder as `<WorkingID>.md` (delete everything above `---`).
3. Fill in every section (start units with 3-line **Mini-Lore**; write `none`, never delete a section). Use qualitative bands (`Low/Med/High`, `Short/Mid/Long`, `TBD`) while `Draft` and lock exact numbers during the balance pass.
4. Update [Roster Coverage](./roster-coverage.md).

## Templates

- [Unit](./templates/unit.md) *(Defenders & Champions)*
- [Enemy](./templates/enemy.md)
- [Boss](./templates/boss.md)

## Entities

- **Units** (`units/`):
  - **Common (6 / 6 Draft):** [C1_Trooper](./units/C1_Trooper.md) · [C2_Marksman](./units/C2_Marksman.md) · [C3_Collector](./units/C3_Collector.md) · [C4_Scatter](./units/C4_Scatter.md) · [C5_Relay](./units/C5_Relay.md) · [C6_Coolant](./units/C6_Coolant.md)
  - **Rare (6 / 6 Draft):** [R1_Gunner](./units/R1_Gunner.md) · [R2_Viper](./units/R2_Viper.md) · [R3_Fixer](./units/R3_Fixer.md) · [R4_Capacitor](./units/R4_Capacitor.md) · [R5_DroneOp](./units/R5_DroneOp.md) · [R6_Arc](./units/R6_Arc.md)
  - **Epic (6 / 6 Draft):** [E1_Siege](./units/E1_Siege.md) · [E2_Deadeye](./units/E2_Deadeye.md) · [E3_StimTech](./units/E3_StimTech.md) · [E4_Orbital](./units/E4_Orbital.md) · [E5_Thermite](./units/E5_Thermite.md) · [E6_Impact](./units/E6_Impact.md)
  - **Legendary (6 / 6 Draft):** [L1_Goliath](./units/L1_Goliath.md) · [L2_Barrage](./units/L2_Barrage.md) · [L3_Cipher](./units/L3_Cipher.md) · [L4_Helios](./units/L4_Helios.md) · [L5_Caustic](./units/L5_Caustic.md) · [L6_Zero](./units/L6_Zero.md)
- **Enemies** (`enemies/` · `8 / 8` Core Chassis Draft): [MOB_Drone](./enemies/MOB_Drone.md) · [MOB_Beetle](./enemies/MOB_Beetle.md) · [MOB_Skitter](./enemies/MOB_Skitter.md) · [MOB_Broodling](./enemies/MOB_Broodling.md) · [MOB_Pod](./enemies/MOB_Pod.md) · [MOB_Aegis](./enemies/MOB_Aegis.md) · [MOB_Jammer](./enemies/MOB_Jammer.md) · [MOB_Bounty](./enemies/MOB_Bounty.md)
- **Bosses** (`bosses/` · `8 / 8` Draft):
  - **Mini-Bosses (4 / 4):** [MB_GoliathBeetle](./bosses/MB_GoliathBeetle.md) · [MB_Locust](./bosses/MB_Locust.md) · [MB_Broodmother](./bosses/MB_Broodmother.md) · [MB_Siren](./bosses/MB_Siren.md)
  - **Chapter Bosses (4 / 4):** [B_Titan](./bosses/B_Titan.md) · [B_Raptor](./bosses/B_Raptor.md) · [B_HiveQueen](./bosses/B_HiveQueen.md) · [B_NullWeaver](./bosses/B_NullWeaver.md)

## Naming

- **Working ID:** stable, short key used across design docs and config:
  - **Units:** `C1_...` (Common), `R1_...` (Rare), `E1_...` (Epic), `L1_...` (Legendary), `CH1_...` (Champion) — e.g. `C1_Stunner`, `CH1_Overlord`
  - **Enemies:** `MOB_...` — e.g. `MOB_Runner`
  - **Bosses:** `B_...` — e.g. `B_Colossus`
- **Display Name:** player-facing character or bug name (write `TBD` while drafting).
