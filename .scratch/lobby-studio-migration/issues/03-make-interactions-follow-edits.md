# 03: Make interactions follow edits

**What to build:** A designer can move and rotate the arrival spawn, a whole station and a launch pad in Studio. Players arrive and interact at those locations without editing coordinate tables.

**Blocked by:** 02 · Make HQ editable

**Status:** done

- [x] In a test copy, move and rotate the HQ spawn. Joining, respawning and returning from a solo match place the avatar safely above that anchor with the intended facing and a usable entry camera.
- [x] Move a station and rotate a pad as complete groups. The prompt and ready highlight follow them, activate only at the new positions and clear on exit. The corresponding shortcut still opens the same panel.
- [x] Validate all 15 module identities, seven launch triggers, ten station prompts and seven HUD shortcuts against their catalogs. Preserve the LobbyLaunchPad, LobbyLaunchPadVisual and LobbyStationPrompt tags, LaunchPadId, StationId and BaseColorHex. Allow multiple visual pieces for one trigger.
- [x] Test missing and duplicate anchors, unknown IDs and orphaned visual pieces. Report the affected item without binding an unrelated object. Repeated entry and return never double-fire a callback.
- [x] Complete a Mothership Breach launch and return. Co-op and PvP retain their existing unavailable responses. The server still decides which launches are allowed.

## Evidence from 2026-12-17

- **Tested revision:** `9242d85` plus `LobbyVisualController` entry-camera startup alignment fix and `LobbyInteractionController` `Value` signal narrowing.
- **Local Studio assembly:** Built `.tools/HQ03-Editable.rbxl` from `assets/exports/SkyCarrierLobby.rbxm` (`1,082` BaseParts) via `rojo build` + Lune assembly; `lune run scripts/perf/audit_rbxl.luau .tools/HQ03-Editable.rbxl` printed `[PASS]`.
- **Moved/rotated Studio verification (`.tools/HQ03-MovedTest.rbxl`, `placeId == 0`):**
  - Shifted and rotated `Modules.hq_spawn` (`+10, 0, -4`, `+90°` Y -> `(10, 8.65, 72)` facing `(-1, 0, 0)`), `Modules.units` (`0, 0, -10`), `Modules.coop_2p.coop_2p_pod_1` (`0, 0, +8`, `+90°` Y), and `Modules.mothership_breach.mothership_breach_main` (`0, 0, +17`, `+45°` Y), plus an external `UnrelatedDecoyPad` in `Workspace`.
  - **Join / Respawn / Return:** Join (`joinCamDot=1.0000`), server `LoadCharacter()` respawn (`xzDelta=0.31`, `lookDot=1.00`, `respawnCamDot=1.0000`), and 2× Mothership Breach launch + return cycles (`cycle1ReturnCamDot=1.0000`, `cycle2ReturnCamDot=1.0000`) all landed above moved `HQSpawnLocation` with `Custom` camera.
  - **Pads, stations & server authority:** Old `coop_2p_pod_1` and old `mothership_breach_main` positions and `UnrelatedDecoyPad` did not trigger; rotated `coop_2p_pod_1`, 4-visual `coop_4p_squad_a`, and rotated `mothership_breach_main` highlighted (`#F0FDFA`) and restored (`BaseColorHex`) on leave/launch; `units` shortcut toggled/closed; Co-op and PvP stayed in `Lobby` with unavailable messages; off-pad `requestLaunch` returned `"Step onto the launch pad."`; Studio console reported `0` script errors.
- **Offline & review gates:** `tests/unit/lobby_world.spec.luau` covers missing/duplicate/unknown/orphaned anchors and `containsPoint`. Two-axis `/code-review` against `a3ea9e9` found `0` hard standard violations and flagged two localized cleanups (entry camera `Size.Y` focus offset + `isStale()` helper, and `GetPropertyChangedSignal("Value")` binding listener), both applied and verified via `scripts/verify.ps1` and `scripts/build-release.ps1`.
