# 05: Make the sky editable

**What to build:** A designer can preview and edit the existing Mothership, fleet, outposts, clouds and twilight in Studio. A player's match transition affects only that player's view. This can be tested with the generated carrier.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] In a separate local copy, save an editable backdrop and lighting preset. Move one scout and adjust a lighting value. Reopen in Edit mode and verify both changes before pressing Play.
- [x] Preserve one source for the saved scenery and a distinct client-owned runtime view. Play shows the saved changes exactly once. Exclude preview helpers and avoid duplicating the sky through replication or the old builder.
- [x] Cloud drift starts from the authored positions. Motion pauses in matches and resumes on return without accumulating update loops. Preserve the current moon, sun and cloud appearance for comparison.
- [x] With two clients, send one into a solo match. The other keeps the lobby sky, camera and lighting. Repeat the return twice and check for duplicate effects, missing ships or a leaked match preset.
- [x] Provide a reproducible backdrop export and lighting settings for final assembly. Compare Edit and Play at spawn and the east rail, including low graphics. Preserve the existing generated backdrop for places without the preview during migration.

## Open and edit a local sky

From the repository root with packages installed, build a fresh script-only place and install the [paired export](../../../assets/exports/SkyCarrierBackdrop.rbxm). Use a new output filename each time. These commands also work with a fresh stripped `dist/release.rbxl` as the install input.

```powershell
rojo build -o .tools/sky-base.rbxl
lune run scripts/lobby/sky install .tools/sky-base.rbxl .tools/sky-edit.rbxl
```

Open the local output in Studio. If Rojo connects, check that it serves the same revision. A server running another checkout can silently replace the scripts. The default projects still boot with generated scenery when the preview is absent. Final assembly is ticket 06.

- Select a model under `Workspace.SkyCarrierBackdrop` in Explorer to move the Mothership, a Horizon ship or outpost, or a CloudSea bank. Keep the primary parts. The 18 banks use `DriftPhase` in radians and `DriftSpeed` as a multiplier. Cirrus billboards remain fixed.
- Edit Lighting directly, including Sky, Atmosphere and Bloom. Leave the native sun and moon sizes at zero to see the two illustrated discs against the stars.
- For deck context in an empty local copy, run this once in the Edit command bar. The server moves the helper into ServerStorage on Play. The exporter skips it.

```lua
assert(not game:GetService("RunService"):IsRunning() and game.PlaceId == 0)
assert(not workspace:FindFirstChild("SkyPreviewHelpers") and not workspace:FindFirstChild("SkyCarrierLobby"))
local ship = require(game.ReplicatedStorage.Shared.Modules.LobbyWorldBuilder).buildServerWorld()
ship.Name = "SkyPreviewHelpers"
ship.Parent = workspace
```

Save and reopen the local place in Edit mode. Check the modified transforms and lighting before Play. Stop Play before saving. To replace the reviewed export deliberately, run the commands below. Coordinate changes to the binary file and update the test landmarks when intentionally moving them.

```powershell
lune run scripts/lobby/sky export .tools/sky-edit.rbxl
lune run scripts/perf/audit_rbxl.luau assets/exports/SkyCarrierBackdrop.rbxm
```

The script-free file contains the backdrop and Lighting service together. The installer refuses to overwrite an existing sky, Lighting service or output file. For a duplicate or invalid preview, restore the last reviewed file and matching code in another fresh place. Never save the client clone as the source.

## Verification on 2026-12-14

The generated baseline came from `7fb0a79`. Studio's first lighting migration changed brightness and exposure, so both were restored after migration and verified on reopen. The local place and the export rebuilt from Git both showed Scout1 at (223, 94, -253), Cloud_01 at (-256, -45, -230) with 0.1 radians of yaw, and twilight at 18:27 with brightness 2.3 and exposure 0.08.

Compared Edit and Play at graphics levels 2 and 21 from spawn (0, 16, 88) looking at (0, 24, -60) and the east rail (90, 14, -18) looking at (235, 50, -170). The Mothership, discs, eastern scouts and outpost lined up. The wing partly covers the moon at the rail in both modes. Low graphics reduced neon bloom. The cloud banks drifted in Play.

### Two-client Studio test at `a65e65f`

The local `.tools/Sky05-Editable.rbxl` contained the generated carrier as a preview helper. The server staged the source in ReplicatedStorage and each client cloned it once. A temporary Studio test launched the first player through SessionService twice. The observations below sample Cloud_01 speed in studs per second. Neither client had a preview or helper in Workspace during Play.

| First player | Visible backdrop parts | Camera | Brightness | Cloud speed | Second player cloud speed |
| --- | ---: | --- | ---: | ---: | ---: |
| Start | 217 | Custom | 2.3 | 1.32 | 1.24 |
| Match 1 | 0 | Scriptable | 2.0 | 0 | 1.32 |
| Return 1 | 217 | Custom | 2.3 | 1.28 | 1.28 |
| Match 2 | 0 | Scriptable | 2.0 | 0 | 1.32 |
| Return 2 | 217 | Custom | 2.3 | 1.36 | 1.31 |

Both returns reused the original local root and Sky. Lighting had three children throughout, with match color correction only on the first client during matches. The second client retained its Custom camera, 217 parts, 18:27 time and 2.3 brightness. In the generated-only place, restarting the visual controller mid-match and returning restored one 217-part backdrop, 5,000 stars and brightness 2.2. Temporary probes were removed.

All 11 Windows verification checks and the stripped release build passed. Explicit world audits passed for the paired model, the editable place and the stripped place assembled with the export. Lune warned about an unknown Terrain.VoxelGridAssetContentMap property in Studio's place file. The sky export excludes Terrain. The original cloud place was untouched.
