# 01: Protect saved lobbies

**What to build:** A designer can press Play in a place containing a saved Sky-Carrier and see their edits intact. During migration an empty test place still gets the generated lobby.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] In a disposable place, use a valid saved HQ fixture with a distinctive marked part. Play uses that same root exactly once, including after a second start. Lighting and spawn still initialize.
- [x] Try an unrecognized root with the same name, an incomplete HQ and duplicate roots. Each produces an actionable diagnosis without deleting, overwriting or building over the content.
- [x] Studio rebuild actions, shutdown and cleanup leave the saved hierarchy intact. Unrelated baseplates and spawn locations survive. Only runtime-owned objects are eligible for cleanup.
- [x] In a separate empty fixture, generation still produces one playable HQ. Repeating the test leaves no accumulated objects or connections.
- [x] Cover the selection and invalid-input cases with regression tests. Record the marked part and root count before, during and after a Studio Play cycle.

## Evidence from 2026-12-14

The starting revision was `7fb0a79`. The local Rojo baseline is `.tools/HQ-before-7fb0a79.rbxl`. It contains the project sources and packages. The original cloud place was untouched. The following disposable fixtures are local and excluded from Git.

### Studio Play at 487b664

In `.tools/HQ01-marked.rbxl`, the detached result of `LobbyWorldBuilder.buildServerWorld()` was parented to an empty Workspace in Edit mode. The part `SkyCarrierLobby.Modules.hq_spawn.ArrivalPad` was colored `#F227BB` and marked with the attribute `HQ01 = "magenta"`. A ServerStorage ObjectValue referenced the original root. Unrelated Workspace children named `Baseplate` and `SpawnLocation` were marked separately.

| Observation | HQ roots | Marked pads | HQ parts | Original reference and unrelated objects intact |
| --- | ---: | ---: | ---: | --- |
| Edit before Play | 1 | 1 | 1,082 | Yes |
| Play 1 after both rebuild actions | 1 | 1 | 1,082 | Yes |
| Stop 1 | 1 | 1 | 1,082 | Yes |
| Play 2 after both rebuild actions | 1 | 1 | 1,082 | Yes |
| Stop 2 | 1 | 1 | 1,082 | Yes |

The client saw the magenta pad. The player settled near (0, 11.69, 76). ClockTime changed from 14 to 17.6 on the server and 18.45 on the client. Both fixtures reported 15 modules, seven pads and ten prompts.

In `.tools/HQ01-empty.rbxl`, two runs started with zero HQ roots and generated one 1,082-part HQ. Both rebuild actions replaced only the generated instance. Three consecutive start/destroy cycles removed the generated root each time. After shutdown a respawn stayed on an unrelated spawn until the service restarted. Stop returned to zero HQ roots.

A temporary server probe exercised the running service in the disposable place. Startup rejected a Part named SkyCarrierLobby, duplicate roots and a missing Modules.units group. Each error identified the conflict or missing path and preserved the inputs. After repair, three start/rebuild/destroy cycles preserved the borrowed copy, marked pad and all 1,414 descendants.

### Final offline checks at cb38b30

- Seven focused Frktest cases passed. Review moved selection into the server and added a missing-staircase check. Lune verified this revision against the marked Studio place, including removal of GrandCentralStairs in memory. It also verified empty and borrowed selection in the Rojo and stripped builds. The review changes were tested offline only.
- `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` passed all 11 checks. Process-local TEMP and TMP pointed to `.tools` so Rokit could find the pinned Blink version from the temporary working directory. `scripts/build-release.ps1` passed.
- `lune run scripts/perf/audit_rbxl.luau .tools/HQ01-marked.rbxl` initially failed because Edit mode had PrioritizeLightingQuality disabled. Setting it to true in the fixture and saving produced PASS. Lune warned about an unknown Terrain.VoxelGridAssetContentMap property. No HQ checks failed.
