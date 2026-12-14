# 3D Lobby — Floating Sky-Carrier HQ & Live Spectating

> **Status:** **Locked** (Layout, 3-Tier Architecture, Palette A, Module Roster & Production Perf Budgets) · *Live Spectating server architecture remains Draft.*

## Vision & Art Direction (Locked)

- **Setting:** An **open-sky Floating Sky-Carrier Platform** hovering **above a layered drifting cloud sea** under an **permanent starry twilight sky**—low **Sunset Sun** glowing on the NW cloud horizon, **Bright Moon** perched high in the dark NE upper sky, and the **Thanos-style (*Sanctuary II* silhouette) alien Mothership** looming directly north overhead with glowing window banks and underside breach core.
- **Art Tone:** Lightweight, high-contrast blocky Roblox (`Concrete` walking surfaces, `SmoothPlastic` hardware and selective `Neon` trims, aligned with [World, Tone & Factions](../units-and-meta/world-and-factions.md)). Zero heavy PBR bloat, zero CSG `UnionOperations`, zero dynamic point-light spam.
- **Hybrid 3D + Mobile GUI HUD:** Every hub function exists as an unmistakable **3D station** (distinct silhouette prop + bounded overhead 3D sign) AND pairs with a compact mobile-first **Vide GUI HUD** shortcut bar so phone players can tap straight into menus or walk/warp onto launch pads.
- **Code-Driven Reference Architecture:** All coordinates, deck tiers, colors, and lighting presets live in a single pure-Luau config (`LobbyLayoutConfig.luau`) so layout, scale, and visuals stay 100% AI-modifiable and unit-testable, with clean slots for production module models.

---

## Lobby floor study and handoff (2026-12-14)

**Art target.** The carrier sees heavy daily foot traffic. Use fine concrete grain across the deck, broad variations in grey and slightly darker patches where players step off stairs. Keep the cyan route readable. Avoid obvious repeating stains, deep cracks, rubble or raised bumps that catch the avatar.

**Second pass.** The first overhead review showed a repeating stain grid and three elevations that looked almost identical in twilight. [LobbyLayoutConfig.FLOOR](../../../src/shared/Modules/LobbyLayoutConfig.luau) now gives the lower deck slate concrete (`#808B98`, outer edges `#737E87`), the command level warm stone (`#BCA995`), and the arrival deck pale grey (`#D6D8D2`). Treads and the spawn pad use `#9B9D9F`. The layout test checks at least 24 points of separation in weighted RGB brightness between tiers before lighting.

**Surface wear.** [LobbyCarrierShell](../../../src/shared/Modules/Lobby/LobbyCarrierShell.luau) keeps the native concrete grain. `addDeckWear` scatters individual `smoke_main.dds` decals on invisible, non-colliding supports. Each decal stretches once. Seed `71349` fixes the layout across sessions. Position, size, rotation and opacity vary, with extra wear at stair exits. Change `wearSeed` to try another arrangement. Avoid returning to a tiled stain mask.

**Light cues.** Follow the cyan chevrons on dark inlays toward the command tablet and breach pier. Paired amber markers highlight the first and last treads. Lobby bloom uses intensity 0.18, size 12 and threshold 1.25. The match has separate bloom settings. No new dynamic lights or frame updates.

**Geometry.** The mid-tier `SouthArrivalPromenade` is one solid 76-stud-wide slab at Y=4, covering X=-38 to +38 and Z=29 to 92. It meets the command dais, continues beneath the central stairs (Z=42 to 54) and supports the full arrival deck. Keep both flanks walkable. The base terraces meet its sides at X=-38 and X=+38. [Layout tests](../../../tests/unit/lobby_layout.spec.luau) guard the joins and same-tier slab overlap.

**Next session.** Review this pass in Studio before modeling the arrival pylons. Start at HQ spawn, walk down the cyan line, then turn back from the command dais. Check the same overhead angle as the first review for repeated marks, then walk both sides of the grand stairs. Confirm the cyan chevrons point north, amber markers remain distinct and all three elevations read clearly. Compare graphics quality 1 to 3 and high from avatar height. Look for visible grain without a grid of dark patches. Capture a reverse view and a close-up for the next material decision.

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

Coordinate convention: `+X` = East, `+Y` = Up, `-Z` = North (toward the **Mothership**), `+Z` = South (Arrival Photo Deck). Overall deck footprint: **`192 × 184` studs** with 4 symmetrical corner underside hover-thrusters (`Y = -9` to `-18`), perimeter glass/cable safety rails, and drifting cloud banks centered below (`Y = -44` to `-64`).

- **Tier 3 (`Y = +8`) — South Arrival & Photo Deck (`X: -38..+38, Z: +54..+92`):**
  - Generous, uncluttered elevated arrival balcony holding **HQ Spawn** (`[0, 8, 76]`) with twin wide side framing pylons and clear sightlines so entry screenshots/thumbnails frame the entire terraced HQ, **Command Tablet**, **North Launch Apron**, **Mothership**, **Sunset Sun**, and **Bright Moon**.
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

### Skybox Anchors (Forced-Perspective · Low-End Render Safe)

- **Mothership:** Center `(0, 112, -182)`, Wingspan `260` studs, Pitch `12°` nose-down toward HQ (~`264` studs from Spawn so Roblox Quality 1–3 never clips or fades it out). Built as a **client-local visual Model** (~30 anchored `SmoothPlastic` + `Neon` parts, `CastShadow/CanCollide/CanQuery/CanTouch = false`) so `StreamingEnabled` never drops it.
- The golden sun at `(-195, 56, -305)` and cratered blue moon at `(211, 190, -302)` use world-sized billboards with soft halos. Both sit behind the deck and foreground silhouettes.
- Four floating outposts, two flight carriers and five scout ships frame the north approach. Keep the central beam clear. These silhouettes are decorative and have no collision or interaction.
- Eighteen banks of overlapping rounded forms drift below HQ at a 20 Hz update cap. A ring of softer, tinted clouds sits behind the skyline. The client detaches the entire backdrop and pauses drift during matches.
- In Studio Play, face north from spawn and check the sun above the leaderboard pier, the moon above the scouts, and clear space around the command tower. Orbit to the east rail to inspect the cloud layers. Repeat after a match and check low graphics for lost silhouettes or doubled discs.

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
