# Spec: Floating Sky-Carrier 3D Lobby HQ

**Status:** Initial lobby built. The [carrier redesign and twilight study](../../docs/design/lobby-and-liveops/lobby-and-spectating.md#carrier-redesign) define the next art pass. Tickets 01–09 record the original build.

## Problem Statement

The original lobby connected station visits and mode selection in one walkable hub. In wide views the shallow deck still looks like a floating platform. The armor and rails pick up too little of the surrounding sky color.

## Solution

Prototype a larger ship around the existing three-tier deck. Extend the bow and stern, deepen the keel and connect the four thruster mounts to the hull. Check the silhouette from the side before adding hangars, window rows and armor seams. Carry the western afterglow and eastern moonlight onto the ship above a continuous sea of clouds.

The entire hub is driven by a **pure-Luau layout & palette manifest** (`LobbyLayoutConfig`) and implemented in three gated stages:
1. **Stage 1 (Greybox Scale Prototype):** Walkable basic-shape 3-tier Sky-Carrier, stairs, sky/lighting, clouds, and forced-perspective Mothership so scale, walking feel, and the elevated **Spawn Photo** view are verified before detailing.
2. **Stage 2 (Production-Standard Modules & World Polish):** Design and construct each grouped wing and centerpiece with signature 3D silhouette props + bounded overhead signs, audited per module against the repo's `WorldAuditCore` and `PerfBudget` rules.
3. **Stage 3 (Hybrid 3D Triggers + Mobile GUI HUD + Release Gate):** Wire walk-on launch pads, `ProximityPrompt` interactables, a compact Vide 0.4.1 Mobile HUD shortcut bar, and a full automated QA tour + release build verification.

## User Stories

1. As a player joining the lobby, I want to spawn on a wide, uncluttered elevated South Arrival Balcony (`Y = +8`) facing north, so that my first view frames the tiered Sky-Carrier, **Command Tablet**, **North Launch Apron** and **Mothership** between the western afterglow and the moon.
2. As a player exploring the hub, I want broad, walkable staircases connecting all three deck tiers (`Y = +8`, `Y = +4`, `Y = 0`), so that moving between Spawn, the centerpiece Command Dais, and every wing feels fluid and natural.
3. As a player looking over any deck rim, I want glass/cable safety railings, underside corner hover-thrusters, and a layered cloud sea drifting below, so that the headquarters unmistakably feels suspended above the clouds.
4. As a player wanting to spectate or create/join a custom lobby, I want an oversized angled **Command Tablet** in the center of the `Y = +4` Dais with a floating holographic mini-arena, so that the social/spectate hub is always the visual anchor.
5. As a player looking to start a PvE run, I want **Mothership Breach** centered on the raised `Y = +4` North Pier directly beneath the Mothership's breach beam, flanked immediately by **2P Co-op** (2 separate 2-player drop-pods) on the left and **4P Co-op** (2 separate 4-player squad drop-pods) on the right, so that all PvE play modes live on one intuitive Launch Apron.
6. As a player tracking community progress, I want a slim **Server Buffs** hologram pillar on the North Launch Apron, so that active **Mothership Breach** server-wide milestone buffs are visible at a glance.
7. As a player upgrading my loadout, I want **Units**, **Classes**, and **Charms** grouped together along the West Loadout Wing with unmistakable 3D visuals (3 Defender/Champion turntable pedestals, 3 Avatar Class holo-pods, and a hex containment ring with 3 orbiting Charm cores), so that all pre-match build prep lives in one wing.
8. As a player seeking PvP or passive income, I want **PvP Arena** (NE cantilevered pier holo-duel ring + `VS` beacon + 2 duel pads) paired directly beside **AFK Patrol** (East cloud-edge balcony where deployed **Units** aim over the rim at holo-bugs beside a stacked **Gold Vault**), so that active sparring and live idle combat share the East wing.
9. As a player visiting live-ops rewards, I want **Shop** (open Syndicate supply drop-crate counter) paired beside **Battlepass** (stepped progression track rising to a spotlighted grand-reward pedestal) on the SE wing/terrace well away from HQ Spawn, so that monetization booths never clutter the Arrival Photo Deck.
10. As a clan member, I want a dedicated **Clan Hall** pavilion on the SW outer terrace (tall holographic **Clan Banner** totem, Expedition war-table, and Clan Shop counter) symmetrically balancing the SE terrace, so that guild identity feels substantial.
11. As a competitive player, I want a cantilevered **NW Sunset Pier** housing **Leaderboards** (curved translucent holo-glass panels + Top-3 3D Avatar Podiums silhouetted against the coral horizon), so that top **Mothership Breach**, **PvP**, and **Clan** commanders have a trophy overlook without blocking the Mothership sightline.
12. As a mobile player on a small screen, I want every 3D station to carry a distinct accent color and a clear overhead sign alongside a compact Vide **Mobile GUI HUD** shortcut bar, so that I can identify zones immediately or tap straight into menus without mandatory walking.
13. As a player on a low-end phone (Roblox Graphics Quality 1–3), I want the **Mothership**, skybox, and modules to stay visible and run smoothly without streaming out, fog washout, or dynamic light lag.
14. As a developer iterating with AI, I want every deck tier, module transform, color swatch, and lighting value defined in one pure-Luau manifest, so that layout tweaks and module upgrades happen cleanly in code and pass automated offline tests.

## Implementation Decisions

- **Playable deck.** Preserve the `192 × 184` stud walking area for the first hull study (`+X` east, `+Y` up, `-Z` north, `+Z` south). Tier 1 (`Y = 0`) holds the wings, corner piers and outer terraces. Tier 2 (`Y = +4`) holds the Command Dais and North Breach Pier. Tier 3 (`Y = +8`) holds the South Arrival & Photo Deck. Measure the exterior hull separately.
- **Locked Palette A (Complementary HQ vs. Mothership + Distinct Module Colors):**
  - **HQ Sky-Carrier:** Light Slate Alloy deck (`#CBD5E1`), Mid/Stairs (`#94A3B8`), Hull Trim (`#3B485E`), Tactical Cyan primary accent (`#06B6D4`), Sky-Blue hover-thruster glow (`#38BDF8`).
  - **Mothership:** Deep Obsidian hull (`#141620`), Gunmetal ribs (`#242838`), Molten Crimson-Ember lights & breach beam (`#FF453A`), Warm Ember secondary vents (`#FF8A3D`).
  - **Per-Module Accents:** Command Tablet `#00E5FF`, Mothership Breach `#FF453A`, 2P Co-op `#38BDF8`, 4P Co-op `#FB923C`, Server Buffs `#34D399`, Leaderboards `#FDE047`, PvP Arena `#F43F5E`, Units `#3B82F6`, Classes `#2DD4BF`, Charms `#22C55E`, AFK Patrol `#FACC15`, Shop `#EC4899`, Battlepass `#F59E0B`, Clan Hall `#8B5CF6`, HQ Spawn `#06B6D4`.
- **Prototype-Locked Coordinate Snapshot (from HTML v4 Prototype, Roblox Studs):**

```text
Mothership (client-local): pos=(0, 112, -182)  wingspan=260  pitch=12deg  (~264s from Spawn)

Tier 3 (Y=+8): HQ Spawn (0, 8, 76) [20x1x14, rot 0]
Tier 2 (Y=+4): Command Tablet (0, 4, 4) [28x6x18, rot 0]
               Mothership Breach (0, 4, -70) [26x25x18, rot 0]
Tier 1 (Y=0):  2P Co-op (-38, 0, -66) [32x7x18, rot -15]   | 4P Co-op (38, 0, -66) [34x7x18, rot 15]
               Leaderboards (-72, 0, -46) [28x14x16, -45]  | PvP Arena (72, 0, -46) [26x10x18, rot 45]
               Units (-78, 0, -12) [22x12x16, rot -90]     | AFK Patrol (80, 0, -6) [24x8x26, rot 90]
               Classes (-80, 0, 12) [22x13x16, rot -90]    | Shop (78, 0, 26) [22x11x16, rot 90]
               Charms (-78, 0, 36) [22x12x16, rot -90]     | Battlepass (64, 0, 58) [28x14x18, rot 145]
               Clan Hall (-64, 0, 58) [30x18x22, rot -145] | Server Buffs (20, 0, -46) [7x15x7, rot 0]
```

- **Low-end rendering and streaming.** Keep the Mothership and cloud sea local to the client. Disable shadows, collisions, queries and touch on decorative parts. Keep the Mothership within 280 studs of spawn and test its silhouette against the new sky at graphics levels 1–3. Tune the lobby's `DUSK` preset independently of the arena.
- **Production Audit Standards:** Every built module must pass `WorldAuditCore` and `PerfBudget` budgets: `0` CSG `UnionOperations`, `<= 180` parts per module (`<= 300` fail), `<= 12` semi-transparent parts (`<= 25` fail), `0` dynamic point-light spam (selective `Neon` + directional Sunset/Moon lighting), `<= 5%` decor shadow/query/touch ratio, and bounded `SurfaceGui` signage (`MaxDistance <= 60`, `PixelsPerStud <= 30`).
- **Safe Coexistence With Active Match Arena:** Keep the existing playable match arena controller untouched and expose a clean Studio/runtime mode boundary so greybox and lobby modules can be verified without regressing the match loop.
- **Trove & Studio Dev Guards:** Track all spawned instances, connections, and tasks in `Trove`; wrap any Studio-only bridge or perf triggers with `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then`.

## Testing Decisions

- **Carrier art review.** Compare matching side, stern and three-quarter views before and after the hull study. Check thruster clearance, walk both rails and verify that the light stays warm on the west and cool on the east. Check for one softly glowing moon, no visible sun and uninterrupted clouds after a round trip to a match. Update the [layout test](../../tests/unit/lobby_layout.spec.luau) that currently expects both discs when retiring the sun.
- **Pure Manifest Unit Tests (Offline Lune / frktest):** Test external invariants of the layout manifest—all 15 canonical modules present, deck footprint mirror symmetry across `X = 0`, non-overlapping module bounding footprints, Battlepass clearance from HQ Spawn (`>= 60` studs), exact tier elevation matching (`base=0`, `mid=4`, `top=8`), and Mothership distance from Spawn within low-end render safety (`<= 280` studs). Follows existing offline spec prior art in `tests/unit/`.
- **Static World & Module Production Audits:** Run `WorldAuditCore` (via offline `audit_rbxl.luau` on `.rbxm`/`.rbxl` snapshots and live `audit_world_studio.luau` in Studio) on every production module and on the assembled lobby to assert `overallVerdict ~= "FAIL"` and zero CSG unions / unbounded SurfaceGuis / decor leaks.
- **Verification & Release Gates:** Every implementation ticket passes offline `verify.ps1` (UTF-8 BOM, Studio dev guards, Rojo sourcemap, Selene, StyLua, Luau-LSP, Lune unit tests, hot-loop audit, RBXL audit), with `build-release.ps1` verified on the final release gate.

## Out of Scope

- Live Spectating server backend (`TeleportService` vs. same-server match streaming) — tracked separately as a draft open decision.
- Matchmaking backend, persistent Clan/Battlepass/Shop economy data schemas, and full UI modal internals beyond the compact Lobby HUD shell and station interaction hooks.
- High-poly custom Blender meshes (may later drop into the manifest's modular override slots without changing layout or triggers).

## Further Notes

- Interactive visual reference prototype (v4) was validated across Spawn Photo, Hero 3/4, Tier Profile, NW Pier, West Wing, and East Wing angles prior to locking this spec.
- Ticket 02 is an explicit **scale-feel checkpoint** in Roblox Studio before Stage 2 production detailing begins.
