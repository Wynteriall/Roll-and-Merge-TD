# 03: Make interactions follow edits

**What to build:** A designer can move and rotate the arrival spawn, a whole station and a launch pad in Studio. Players arrive and interact at those locations without editing coordinate tables.

**Blocked by:** 02 · Make HQ editable

**Status:** ready-for-agent

- [ ] In a test copy, move and rotate the HQ spawn. Joining, respawning and returning from a solo match place the avatar safely above that anchor with the intended facing and a usable entry camera.
- [ ] Move a station and rotate a pad as complete groups. The prompt and ready highlight follow them, activate only at the new positions and clear on exit. The corresponding shortcut still opens the same panel.
- [ ] Validate all 15 module identities, seven launch triggers, ten station prompts and seven HUD shortcuts against their catalogs. Preserve the LobbyLaunchPad, LobbyLaunchPadVisual and LobbyStationPrompt tags, LaunchPadId, StationId and BaseColorHex. Allow multiple visual pieces for one trigger.
- [ ] Test missing and duplicate anchors, unknown IDs and orphaned visual pieces. Report the affected item without binding an unrelated object. Repeated entry and return never double-fire a callback.
- [ ] Complete a Mothership Breach launch and return. Co-op and PvP retain their existing unavailable responses. The server still decides which launches are allowed.
