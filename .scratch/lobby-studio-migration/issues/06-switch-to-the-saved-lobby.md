# 06: Switch to the saved lobby

**What to build:** The saved ship and sky become the standard HQ in Studio and clean builds. A teammate can restore the last working version without reconstructing the lobby by hand.

**Blocked by:** 03 · Make interactions follow edits, 04 · Rebuild HQ from Git, 05 · Make the sky editable

**Status:** done

- [x] Assemble the reviewed ship, backdrop and lighting together in development and stripped release places. Open each and verify a saved ship edit and a saved sky edit before and during Play. Confirm the same module identities, tags, prompts and spawn.
- [x] Retire automatic ship and sky generation and destructive rebuild actions. Keep shared lighting or interaction utilities still used by the arena. Missing or malformed authored assets fail validation with a clear recovery path. Document how to open a new editable place from Git.
- [x] Validate actual model geometry and anchor locations alongside offline catalog tests. Run the eight-stop lobby QA tour and inspect the three-quarter view on desktop and mobile layouts at low and high quality. Record world audit and performance results against existing budgets.
- [x] Verify join, respawn, shortcuts, pad feedback, solo launch and return with another player remaining at HQ. Check for duplicate scenery, stale callbacks, lobby effects in the arena and missing lighting after return.
- [x] Run platform verification and the stripped release build. Rehearse restoring the prior place and matching code in an isolated copy, then reopen the migrated build. Record both outcomes and update the authoring guide and progress tracker. Publishing the live experience is outside this ticket.

## Evidence from 2026-12-17

- **Retired procedural generation & fail-loud validation:**
  - Removed `LobbyWorldBuilder.luau`, all 7 procedural `src/shared/Modules/Lobby/*` builders, `scripts/lobby/convert-hq.luau`, `Twilight.applyGeneratedLobby()`, and `LobbyService` StudioBridge `rebuildWorld` / `rebuildGreybox` actions.
  - Preserved shared arena/UI helpers (`Twilight.applyMatch`, `LobbyBuildKit.buildBlockyFigure`, `LobbyBuildKit.hexColor3`, `LobbyBuildKit.makePart`, `LobbyBuildKit.makeNeonStrip`).
  - Replaced `assert()` in `LobbyWorldSelection.luau`, `LobbyBackdrop.luau`, `init.server.luau`, `LobbyService.luau`, and `LobbyVisualController.luau` with explicit `error(..., 0)` so `darklua.release.json` (`remove_assertions`) preserves runtime validation.
  - Updated [lobby-hq-authoring.md](../../../docs/workflows/lobby-hq-authoring.md) and [PROGRESS.md](../../../docs/PROGRESS.md).
- **Assembled dev & stripped release places (`.tools/HQ06-Dev.rbxl` 531.1 KB, `dist/release.rbxl` 510.7 KB):**
  - `scripts/build-dev.ps1` and `scripts/build-release.ps1` install `SkyCarrierBackdrop.rbxm` + `Lighting` first and `SkyCarrierLobby.rbxm` second, then validate both and run `audit_rbxl.luau --require-targets`.
  - Both Edit & Play verified: `1,082`-part ship (`#FFA64D` / `ffa64d` NorthLeft & NorthRight rail edits, `15` modules, `7` `LobbyLaunchPad`, `16` `LobbyLaunchPadVisual`, `10` `LobbyStationPrompt`, `33` `LobbyBindings`, `HQSpawnLocation`), `217`-part backdrop (`Scout1` at `(223, 94, -253)`, `Cloud_01` at `(-256, -45, -230)`), and `Lighting` (`18:27:00`, Brightness `2.3`, Exposure `0.08`, `PrioritizeLightingQuality = true`).
  - Stripped release Play confirmed `__StudioServerBridge`, `__StudioClientBridge`, `DevkitPerfHudGui`, and `__DevkitUiStoryPreview` are all `nil` with `0` script errors.
  - Missing-asset CLI tests (`build-dev.ps1` with missing backdrop/ship) exited `1`; `.tools/HQ06-BrokenRelease.rbxl` (backdrop removed from `dist/release.rbxl`) failed loudly in Play with `Invalid or missing lobby sky backdrop... Missing Workspace.SkyCarrierBackdrop`.
- **Offline geometry, World Audit & Studio QA tour / Perf benchmark:**
  - `tests/unit/lobby_hq_assembly.spec.luau`, `tests/unit/lobby_backdrop.spec.luau`, and `tests/unit/lobby_world.spec.luau` validate actual `.rbxm` 3D slab AABBs (`192×184`, tier elevations `0/4/8`, zero same-tier overlap), 7 staircases, spawn clearance, trigger/visual/prompt proximity, Mothership/celestial/cloud/horizon bounds, combined `1,299`-part assembly, and failure paths.
  - `scripts/verify.ps1` (`13/13` checks) and `scripts/build-release.ps1` passed.
  - Studio `WorldAuditCore` (`audit_world_studio.luau`): `PASS` (`Parts=1300`, `Unions=0`, `Unanchored=0`, `Lights=0`, `SurfaceGuis=51` all bounded, `PrioritizeLightingQuality=true`).
  - `PerfController.runBenchmark` across all 9 stations (8 QA tour stops + `hero` 3/4 view): `59.9–60.1 FPS`, `p50 16.50–16.84 ms`, `p95 17.79–18.32 ms`, `GPU 8.2–9.6 ms`, `CPU 13.2–14.5 ms`, `DC 38–109`, `Lights 0`, `LobbyCloudDrift 0.29–0.34 ms` (`backgroundThrottleDetected = false`). Only `Client Memory` (`3136.13 MB` Studio single-process Editor+Client total) exceeded the standalone `1800 MB` cap.
  - Inspected `hero` 3/4 captures at Desktop High (`Level16`), Desktop Low (`Level02`), Mobile Low (`iPhone 17 Pro` `Level02`), and Mobile High (`iPhone 17 Pro` `Level16`), then restored `StudioDeviceSimulatorService` (`default`, `Automatic`, `Level21`, `EnableFRM=true`).
- **Gameplay & 2nd-player isolation:**
  - Verified join spawn, `LoadCharacter()` respawn (`xzDelta=0.32`, `lookDot=1.00`), all 7 HUD shortcuts, off-pad rejection, Co-op/PvP unavailable messages, `#F0FDFA` pad highlight & `BaseColorHex` restore, and 2× Mothership Breach launch/return cycles (same `SkyCarrierClientVisuals` root, cloud drift pause/resume, `Lighting` restored without `MatchArenaColorCorrection` or `RollAndMergeArena` leaks).
  - Server `SessionService` 2nd-player isolation probe kept a mock second player in `"Lobby"` with shared ship, staged backdrop, and server `Lighting` untouched across 2 launch/return cycles (live 2-client Local Server remains an optional manual Studio check since MCP launches 1-player Play Solo).
- **Git restore rehearsal & reopen:**
  - Rebuilt `5370239` in an isolated worktree (`.tools/HQ06-Restored-5370239.rbxl`, `552.4 KB`), verified Edit & Play (`BackdropSource="Generated"`, `0` script errors), and verified `dd00ba5` `rojo build`. Reopened migrated `.tools/HQ06-Dev.rbxl` (`BackdropSource="Authored"`, `0` script errors), then deleted all temporary `.tools/HQ06-*` artifacts.
