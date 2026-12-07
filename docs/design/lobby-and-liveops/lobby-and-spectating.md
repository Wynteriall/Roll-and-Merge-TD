# 3D Lobby, Mothership Skybox & Live Spectating

> **Status:** Draft — Brainstorm Notes (Not Finalized). Captured for a dedicated design session.

## Vision & Lobby Vibes

- **Hybrid 3D + UI Hub:** The lobby should feel like a real **3D space** rather than pure flat UI menus—players walk or tap around 3D stations/zones (matchmaking pads, clan board, recruitment/charm station, tower gate, event booth), blended with clean mobile-friendly UI overlays where quick taps matter.
- **Mothership Skybox:** A massive alien **Mothership** looms in the skybox overhead, visually anchoring the story (alien invasion in Co-op vs. humanity's counter-invasion in [Solo Tower Ascension](../multiplayer/game-modes.md#2-solo-tower-ascension-mothership-invasion)).
- **Visual Direction (WIP):** Rough mood/layout image is still taking shape; lock concrete hub zones, camera feel, and Roblox blocky-tactical proportions in a dedicated lobby session.

## Seeing Live Matches & Spectating

- **Live Spectating Goal:** Players in the lobby should be able to **see other players' matches happening** and jump in to **spectate** them.
- **Technical & UX Approaches to Explore Later:**
  - **Same-Server Live Arenas:** Run small match instances inside the same Roblox place/server (e.g., arenas physically visible below/around an observation deck or in surrounding bays) so lobby players literally watch live boards and tap to spectate.
  - **Observation Screens / Mini-Dioramas:** If matches run in separate sub-places (via `TeleportService`) for performance and server scaling, explore live status boards / hologram previews / `MessagingService` match listings with one-tap "Spectate Server" teleports.
  - **Hybrid Option:** Show same-server matches live on visible arena pads around the hub, plus a global spectate terminal for top Leaderboard / Tower / PvP matches.

## Cross-References

- **World & Premise:** [World, Tone & Factions](../units-and-meta/world-and-factions.md)
- **Modes Launched From Lobby:** [Game Modes & Story Framing](../multiplayer/game-modes.md)
- **Match Controls vs. Lobby Navigation:** [Vision, Layout & Controls](../core/vision-and-controls.md)

## Open Questions for Next Lobby Session

1. **Movement & Camera:** Full Roblox avatar walking in the 3D lobby (with quick-warp HUD shortcuts for mobile), or tap-to-pan 3D diorama camera?
2. **Station Roster:** Which exact 3D stations exist in the hub (Co-op Pads, Tower Gate, PvP Arena, Clan Hall, Event Booth, Unit/Charm Lab, AFK Patrol Bay, Leaderboards)?
3. **Architecture for Live Viewing:** Same-server physical arenas (best live viewing, tighter player/perf cap) vs. sub-place teleports (best match isolation, harder live viewing)?
4. **Spectator UX:** What can spectators see (both boards, DPS meter, unit levels/Charms, live chat/reactions) and can they spectate friends/clanmates directly?
