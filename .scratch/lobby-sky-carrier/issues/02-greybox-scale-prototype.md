# 02: Walkable Greybox Sky-Carrier, Lighting, Clouds & Mothership Scale Prototype

**What to build:** A playable **basic-shape greybox prototype** of the Floating Sky-Carrier HQ in Roblox driven directly by the layout manifest from Ticket 01, so the user can spawn onto the elevated `Y = +8` Arrival Photo Deck in Roblox Studio, walk across all 3 tiers and staircases, inspect basic color-coded blockout footprints for all 15 stations, and lock in real avatar scale feel, sightlines, twilight lighting, cloud sea depth, and Mothership framing before detailed module production begins.

**Blocked by:** 01 (Sky-Carrier Layout Manifest & Geometry Validation Tests)

**Status:** awaiting-human-checkpoint

- [x] Spawns the symmetrical 3-tier Sky-Carrier deck (`Y = 0`, `Y = +4` Command Dais & North Breach Pier, `Y = +8` open South Arrival & Photo Deck) with walkable stepped staircases connecting every tier and perimeter safety rails.
- [x] Applies twilight sunset-to-dark Lighting (`PrioritizeLightingQuality = true`, low `Atmosphere.Density ≈ 0.18`, warm Sunset key + cool Moon ambient fill, subtle Bloom, zero dynamic point-light spam) alongside basic-shape low Sunset Sun, Bright Moon, layered blocky Cloud Sea below (`Y = -44`), 4 corner underside hover-thrusters, and the client-local forced-perspective Ember-lit Mothership greybox.
- [x] Places clean, color-coded basic-shape greybox footprints with readable placeholder sign labels for all 15 stations without altering or breaking the existing playable match arena (isolated cleanly via a Studio/runtime scene mode seam).
- [x] Allows normal Roblox avatar walking on the Sky-Carrier deck starting at HQ Spawn (`0, 8, 76`) facing north so the entry camera reproduces the approved Spawn Photo composition.
- [x] Registers `PerfBudget` benchmark camera stations (`spawn_photo`, `hero`, `nw_pier`, `west_loadout`, `east_patrol`, `clan_hall`), tracks all created instances in `Trove`, passes `WorldAuditCore` without FAIL, and passes `verify.ps1`.
- [ ] **Human Checkpoint:** Scale feel, walking travel times, stair heights, and Mothership visibility at low graphics quality are signed off before Stage 2 tickets start.
