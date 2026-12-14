# 3D Lobby — Floating Sky-Carrier HQ & Live Spectating

> The three playable tiers, 15 modules, Palette A and performance budgets are **locked**. The [Studio migration](#studio-migration) comes before the [larger carrier and new twilight artwork](#carrier-redesign). Live spectating remains a draft.

## Vision & Art Direction

- **Setting.** Players arrive on the open flight deck of a Coalition command ship above a sea of clouds. The bow points north toward the alien Mothership. Its red breach beam connects the two ships and draws the eye from the Command Tablet to the launch pier.
- **Art Tone:** Lightweight, high-contrast blocky Roblox (`Concrete` walking surfaces, `SmoothPlastic` hardware and selective `Neon` trims, aligned with [World, Tone & Factions](../units-and-meta/world-and-factions.md)). Zero heavy PBR bloat, zero CSG `UnionOperations`, zero dynamic point-light spam.
- **Hybrid 3D + Mobile GUI HUD:** Every hub function exists as an unmistakable **3D station** (distinct silhouette prop + bounded overhead 3D sign) AND pairs with a compact mobile-first **Vide GUI HUD** shortcut bar so phone players can tap straight into menus or walk/warp onto launch pads.

## Studio migration

**Approved plan, 2026-12-14.** [Six implementation tickets](../../../.scratch/lobby-studio-migration/spec.md#ticket-map) move HQ from runtime generation to a saved, editable environment. Today, Play constructs the ship and client backdrop. The existing builder replaces any root named `SkyCarrierLobby`. Complete the preservation work in ticket 01 before converting the ship in a local copy.

| After migration | Owner | What a designer can change |
| --- | --- | --- |
| Shared ship | Studio Edit mode | Hull, deck, stairs, rails, engines, signs, spawn and station groups. Move the prompt or trigger with the group. |
| Environment | Studio assets and lighting preset | Mothership, fleet, outposts, cloud placement and twilight colors. Preview the saved arrangement before Play. |
| Player behavior | Luau services and controllers | The server interprets spawn and launch IDs. Clients manage camera, HUD, feedback, cloud movement and the transition between HQ and the arena. |
| Reproducible builds | Reviewed exports in Git | Save and export intentional edits. Live Rojo sync updates scripts and packages. Clean place builds include the exported ship and environment. |

**Acceptance example.** Rotate the Mothership Breach pad, move a station and recolor a rail in an isolated copy. Reopen the place and verify all three changes. Launch from the rotated pad, return to HQ and use the station at its new location. Repeat in a clean build. Leave the larger hull, new moon and cloud art for the next pass so any differences during conversion are easy to diagnose.

---

## Carrier redesign

**Art direction agreed on 2026-12-14. Implementation pending.** Make HQ larger and visibly thicker. A player looking back at the ship from outside should be able to point out the bow, engine section and decks below the flight deck. A player walking between stations should see the same sunset colors on the ship that they see in the sky.

![Twilight concept showing coral light from the west, a blue moon over the eastern fleet and rolling clouds beneath HQ](./sky-carrier-twilight-concept.png)

*Concept made from the lobby screenshot. Use it for the sky, light direction and cloud depth. The thin deck in this image is the part to redesign.*

### Ship silhouette and scale

The current [carrier shell](../../../src/shared/Modules/Lobby/LobbyCarrierShell.luau) puts armor beneath individual deck slabs. For the first scale study, join those sections into one hull. Extend it fore and aft beyond the walkable deck and deepen it below the wings. Keep the existing `192 × 184` playable area, station positions and travel distances for this comparison. Choose the exterior dimensions after reviewing the silhouette in Studio.

| View | What should be visible |
| --- | --- |
| North bow | A tapered armored prow extending beneath the Breach Pier. Leave the launch gantry and beam unobstructed. |
| Broadside | A continuous keel, stepped armor and a recessed hangar with lit window rows that give the hull a human scale. Leave gaps between armor sections for depth. |
| South stern | A substantial engine section beneath the arrival deck. Tie all four hover pods into the hull with visible supports and leave their exhausts clear. |
| Avatar height | Beveled rail bases, panel seams, service markings and a few exposed mechanical joints. Keep the worn concrete, clear walking routes and sightlines to station signs. |

### How twilight lights the ship

- **West and northwest.** Keep the sun below the horizon. Carry the coral and apricot afterglow across west-facing armor edges, glass rails and the leaderboard pier. Use a softer, broader patch of color on worn concrete.
- **East and northeast.** Place a larger, distant moon clear of the Mothership and Guide button. Use subtle lunar texture and a diffuse blue-white halo that fades smoothly into thin cloud. Pick up that cool light on the opposite rails and armor. Keep recessed areas violet with enough detail to see faces and stairs.
- **Under the ship.** Let cyan thruster light catch the mounting collars and nearby hull panels. Keep it local so the cyan route and amber stair markers stay distinct. Prefer material color and selective emission before adding lights.
- **At the horizon.** Replace the separate oval clouds with a continuous, gently drifting cloud sea. Vary the height of nearby banks, light their crests peach and let distant detail fade into violet haze. Keep stars overhead. Give the distant outposts docking bays and antenna silhouettes, with less contrast than HQ. Preserve the red beam and use restrained edge highlights to reveal the Mothership's armor.

### Studio review

1. Compare the current and proposed hulls from the same side, stern and three-quarter cameras. Check the silhouette before adding windows or seams. The keel should remain visible above the clouds and the engine mounts should meet the hull.
2. Walk from spawn through the Command Dais to both outer rails. Check that warm and cool highlights stay on the correct sides as the camera turns. Confirm stair edges, faces, station colors and the north launch route remain legible.
3. Compare phone and desktop framing at graphics levels 1–3 and high. Look for cloud gaps, visible halo rings, a second celestial disc or a clipped moon. Enter a match and return. Confirm the arena retains its own lighting and HQ restores twilight once. Run the [existing performance checks](#production-standard-quality--performance-gate-locked).

---

## Lobby floor study and handoff (2026-12-14)

**Art target.** The carrier sees heavy daily foot traffic. Use fine concrete grain across the deck, broad variations in grey and slightly darker patches where players step off stairs. Keep the cyan route readable. Avoid obvious repeating stains, deep cracks, rubble or raised bumps that catch the avatar.

**Second pass.** The first overhead review showed a repeating stain grid and three elevations that looked almost identical in twilight. [LobbyLayoutConfig.FLOOR](../../../src/shared/Modules/LobbyLayoutConfig.luau) now gives the lower deck slate concrete (`#808B98`, outer edges `#737E87`), the command level warm stone (`#BCA995`), and the arrival deck pale grey (`#D6D8D2`). Treads and the spawn pad use `#9B9D9F`. The layout test checks at least 24 points of separation in weighted RGB brightness between tiers before lighting.

**Surface wear.** [LobbyCarrierShell](../../../src/shared/Modules/Lobby/LobbyCarrierShell.luau) keeps the native concrete grain. `addDeckWear` scatters individual `smoke_main.dds` decals on invisible, non-colliding supports. Each decal stretches once. Seed `71349` fixes the layout across sessions. Position, size, rotation and opacity vary, with extra wear at stair exits. Change `wearSeed` to try another arrangement. Avoid returning to a tiled stain mask.

**Light cues.** Follow the cyan chevrons on dark inlays toward the command tablet and breach pier. Paired amber markers highlight the first and last treads. The lobby uses the `DUSK` bloom settings in [LobbyLayoutConfig](../../../src/shared/Modules/LobbyLayoutConfig.luau). The match has separate bloom settings.

**Geometry.** The mid-tier `SouthArrivalPromenade` is one solid 76-stud-wide slab at Y=4, covering X=-38 to +38 and Z=29 to 92. It meets the command dais, continues beneath the central stairs (Z=42 to 54) and supports the full arrival deck. Keep both flanks walkable. The base terraces meet its sides at X=-38 and X=+38. [Layout tests](../../../tests/unit/lobby_layout.spec.luau) guard the joins and same-tier slab overlap.

**Floor review during the hull study.** Start at HQ spawn, walk down the cyan line, then turn back from the command dais. Check the overhead view for repeated marks and walk both sides of the grand stairs. Confirm all three elevations remain distinct under the revised lighting. Capture a reverse view and a close-up before detailing the arrival pylons.

---

## Locked Complementary Color Palette & Lighting (Palette A)

The **Human Coalition Sky-Carrier HQ** and **Alien Mothership** use true **180° complementary accents** plus **Light vs. Dark value contrast**, while each playable/meta station uses a **distinct accent color** for instant mobile wayfinding:

- **HQ Sky-Carrier (Light Tactical Alloy + Cyan):**
  - Station Alloy Base: `#CBD5E1` (Light Slate Alloy — catches warm sunset bounce & cool moon fill)
  - Station Alloy Mid / Rail Cables: `#94A3B8`
  - Deck Trim / Hull Underside: `#3B485E`
  - Primary HQ Accent: `#06B6D4` (Tactical Cyan — railings, sightline runway, stairs trim)
  - Supporting HQ Glow: `#38BDF8` (Hover-thruster rings & arrival pads)
- **Mothership (Obsidian Dreadnought + Molten Ember-Red):**
  - Primary Hull: `#141620` (Deep Obsidian)
  - Supporting Armor Ribs: `#242838` (Gunmetal)
  - Primary Light Accent: `#FF453A` (Molten Crimson-Ember window banks, core ring & breach beam)
  - Supporting Vent Glow: `#FF8A3D` (Warm secondary vents)
- **Permanent cinematic twilight** is locked for HQ. A peach horizon fades into violet and indigo above the deck. The native starfield stays visible over the mothership. There is no day/night cycle.
  - The client applies `LobbyLayoutConfig.DUSK` at 18.45 game hours with cool outdoor fill (`#7883B1`), warm highlights and restrained bloom. Keep avatar faces, stairs and route arrows legible.
  - The lobby zeroes native sun and moon sizes while keeping stars enabled. Match entry restores the original Sky and the arena uses the existing `LIGHTING` preset. Returning to HQ reapplies dusk.

---

## Locked Symmetrical 3-Tier Deck Architecture (Roblox Studs)

Coordinate convention: `+X` = East, `+Y` = Up, `-Z` = North (toward the **Mothership**), `+Z` = South (Arrival Photo Deck). The playable deck measures **`192 × 184` studs**. The current build places four corner hover-thrusters below it (`Y = -9` to `-18`) and cloud banks farther down (`Y = -44` to `-64`). Recheck these clearances as the hull deepens.

- **Tier 3 (`Y = +8`) — South Arrival & Photo Deck (`X: -38..+38, Z: +54..+92`):**
  - Generous, uncluttered elevated arrival balcony holding **HQ Spawn** (`[0, 8, 76]`) with twin wide side framing pylons. Frame the terraced HQ, **Command Tablet**, **North Launch Apron** and **Mothership** between the western afterglow and the **moon**.
  - Connects via grand central stairs (`Y=+8 → +4`) to the Command Dais and twin SW/SE stairs (`Y=+8 → 0`) down to the outer terraces.
- **Tier 2 (`Y = +4`) — Center Command Dais & Raised North Breach Pier:**
  - **Center Command Dais (`X: -31..+31, Z: -21..+29`):** Houses the centerpiece **Command Tablet** (`[0, 4, 4]`), stepped down on North, East, and West sides to Tier 1.
  - **North Breach Pier (`X: -21..+21, Z: -88..-54`):** Elevated central launch prow holding **Mothership Breach** (`[0, 4, -70]`) directly underneath the Mothership's breach beam.
- **Tier 1 (`Y = 0`) — Symmetrical Main Wing Decks & Cantilevered Overlook Piers:**
  - Mirror-symmetrical West/East wings, NW/NE cantilevered cloud piers, and SW/SE outer terraces—keeping **Battlepass** ~70 studs away from Spawn.

---

## Locked Module Roster, 3D Visuals & Stud Reference Map

Every station combines a **signature 3D silhouette prop** with a **color-coded overhead 3D sign board**:

| Zone & Tier | Module | Accent | Pos `(X, Y, Z)` | Footprint `(W×H×D)` | Rot | Signature 3D Display |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier 3 · South Photo Deck** | **HQ Spawn** | `#06B6D4` | `(0, 8, 76)` | `20×1×14` | `0°` | Low recessed drop-pad + wide side photo-framing pylons |
| **Tier 2 · Center Dais** | **Command Tablet** | `#00E5FF` | `(0, 4, 4)` | `28×6×18` | `0°` | Massive angled holo-desk + floating wireframe mini-arena (**Spectate** + **Create/Join Lobbies**) |
| **Tier 2 · North Prow** | **Mothership Breach** | `#FF453A` | `(0, 4, -70)` | `26×25×18` | `0°` | Tall twin-pylon vertical launch gantry + circular drop-pod lift linked to Mothership beam |
| **Tier 1 · North Launch** | **2P Co-op** | `#38BDF8` | `(-38, 0, -66)` | `32×7×18` | `-15°` | **2 separate 2-player drop-pods** (`Pod 1`, `Pod 2`) immediately west of Breach |
| **Tier 1 · North Launch** | **4P Co-op** | `#FB923C` | `(38, 0, -66)` | `34×7×18` | `15°` | **2 separate 4-player squad drop-pods** (`Squad A`, `Squad B`) immediately east of Breach |
| **Tier 1 · North Launch** | **Server Buffs** | `#34D399` | `(20, 0, -46)` | `7×15×7` | `0°` | Slim holographic milestone pillar displaying active **Mothership Breach** server-wide buffs |
| **Tier 1 · NW Pier** | **Leaderboards** *(Placement A)* | `#FDE047` | `(-72, 0, -46)` | `28×14×16` | `-45°` | Cantilevered sunset trophy pier: translucent holo-glass arc + **Top-3 3D Avatar Podiums** (Breach / PvP / Clans) |
| **Tier 1 · NE Pier** | **PvP Arena** | `#F43F5E` | `(72, 0, -46)` | `26×10×18` | `45°` | Mirrors NW Pier: 3D holo-duel ring + 2 opposing fighter statues + floating `VS` emblem + 2 duel pads |
| **Tier 1 · West Loadout** | **Units** | `#3B82F6` | `(-78, 0, -12)` | `22×12×16` | `-90°` | 3 spotlighted turntable pedestals showcasing blocky **Defenders** & **Champions** + gear rack |
| **Tier 1 · West Loadout** | **Classes** | `#2DD4BF` | `(-80, 0, 12)` | `22×13×16` | `-90°` | 3 vertical Avatar **Class** holo-pods (Tactician / Breaker / Broker) + glowing scanner arch |
| **Tier 1 · West Loadout** | **Charms** | `#22C55E` | `(-78, 0, 36)` | `22×12×16` | `-90°` | Hex containment pedestal with vertical energy ring cradling **3 orbiting Charm cores** |
| **Tier 1 · East Patrol** | **AFK Patrol** | `#FACC15` | `(80, 0, -6)` | `24×8×26` | `90°` | Cloud-edge balcony beside PvP: deployed **Units** aim over the rim at holo-bugs beside a stacked **Gold Vault** |
| **Tier 1 · SE Supply** | **Shop** | `#EC4899` | `(78, 0, 26)` | `22×11×16` | `90°` | Open armored Syndicate supply drop-crate counter + floating featured item hologram |
| **Tier 1 · SE Rewards** | **Battlepass** | `#F59E0B` | `(64, 0, 58)` | `28×14×18` | `145°` | Far off Spawn (~70s): 3D stepped milestone track rising to spotlighted grand-reward pedestal |
| **Tier 1 · SW Clan Zone** | **Clan Hall** | `#8B5CF6` | `(-64, 0, 58)` | `30×18×22` | `-145°` | Dedicated guild pavilion mirroring SE terrace: tall holographic **Clan Banner** totem, Expedition table & Clan Shop |

### Current skybox implementation

These values describe the existing build. The [carrier redesign](#carrier-redesign) replaces the visible sun, moon artwork and oval clouds.

- **Mothership:** Center `(0, 112, -182)`, Wingspan `260` studs, Pitch `12°` nose-down toward HQ (~`264` studs from Spawn so Roblox Quality 1–3 never clips or fades it out). Built as a **client-local visual Model** (~30 anchored `SmoothPlastic` + `Neon` parts, `CastShadow/CanCollide/CanQuery/CanTouch = false`) so `StreamingEnabled` never drops it.
- The golden sun at `(-195, 56, -305)` and cratered blue moon at `(211, 190, -302)` use world-sized billboards with soft halos. Both sit behind the deck and foreground silhouettes.
- Four floating outposts, two flight carriers and five scout ships frame the north approach. Keep the central beam clear. These silhouettes are decorative and have no collision or interaction.
- Eighteen banks of overlapping rounded forms drift below HQ at a 20 Hz update cap. A ring of softer, tinted clouds sits behind the skyline. The client detaches the entire backdrop and pauses drift during matches.

---

## Production-Standard Quality & Performance Gate (Locked)

Every lobby module and the assembled sky-carrier must pass the repo's `WorldAuditCore` (`src/shared/Devkit/WorldAuditCore.luau`) and `PerfBudget` (`src/shared/Devkit/PerfBudget.luau`) rules:

- **Zero CSG `UnionOperations`** (`UnionOperationsFail = 0`) — build from clean anchored block/wedge/cylinder `Part`s or audited meshes.
- **Per-module budgets:** `<= 180` parts (hard fail `300`), `<= 12` semi-transparent parts (hard fail `25`), `0` unnecessary dynamic lights (`Neon` + directional Sunset/Moon lighting first).
- **Decor hygiene:** Non-collidable decor parts must set `CastShadow = false`, `CanQuery = false`, `CanTouch = false` (`<= 5%` ratio).
- **Bounded 3D Signage:** All `SurfaceGui` signs must enforce `MaxDistance <= 60` studs and `PixelsPerStud <= 30`.
- **Two-Stage Build Gate:** Build a **basic-shape greybox scale prototype first** to verify walking distances, stair feel, and Spawn Photo framing in Roblox Studio before detailing each module to production standard.

---

## Seeing Live Matches & Spectating *(Draft — Open Follow-Up)*

- **Live Spectating Goal:** Players use the centerpiece **Command Tablet** to browse active matches, create/join custom lobbies, and spectate live runs.
- **Architecture Options Still Open:**
  - **Same-Server Live Arenas:** Run small match instances inside the same server (e.g., far below/out-of-sight) so spectating is an instant camera switch.
  - **Sub-Place Teleports (`TeleportService` + `MessagingService`):** Best match isolation and mobile FPS scaling, with live status previews on the Command Tablet and one-tap "Spectate Server" teleports.
  - **Hybrid Option:** Same-server matches visible on instant camera cut + global spectate browser for top **Mothership Breach** / **PvP** matches.
- **Spectator UX Open Question:** Confirm what spectators see (both boards, DPS meter, unit levels/Charms, live reactions) and direct friend/clanmate spectating.

## Cross-References

- **World & Premise:** [World, Tone & Factions](../units-and-meta/world-and-factions.md)
- **Modes Launched From Lobby:** [Game Modes, Story Framing & Leaderboards](../multiplayer/game-modes.md)
- **Clans & Events:** [Clans & Rotating Weekly Events](./clans-and-events.md)
- **AFK Patrol & Quests:** [QoL Benefits, AFK Unit Farm & Quests](./retention-and-benefits.md)
- **Match Controls vs. Lobby Navigation:** [Vision, Layout & Controls](../core/vision-and-controls.md)
