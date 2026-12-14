# 02: Make HQ editable

**What to build:** Open a saved Studio copy and immediately see the complete, selectable carrier. Edit a railing, save, reopen and play on the same ship without rerunning construction.

**Blocked by:** 01 · Protect saved lobbies

**Status:** done

- [x] Record a recoverable place backup and matching code revision before conversion. Work in an isolated local copy. Confirm the original can be reopened unchanged.
- [x] Convert the current shared lobby once in Edit mode. Organize the hull, three decks, stairs, rails, four thrusters, arrival area and all 15 modules into sensible editable groups. Give movable stations pivots that carry their triggers and visual feedback with them.
- [x] Preserve the 192 × 184 walking area, transforms, collision behavior, signs, tags, attributes, prompts and single active HQ spawn. Resolve conflicting default scenery only in the copy. Exclude scripts, players, client scenery and temporary runtime state.
- [x] Save and reopen the pilot place. A visible railing edit survives two Play/Stop cycles. Walk both sides of the arrival stairs and visit the north launch pier without gaps, duplicate geometry or obstructed routes.
- [x] Compare the converted hierarchy with the baseline and explain any differences. Provide a reusable ship model for the interaction and build tickets, plus a repeatable conversion procedure that refuses to overwrite a designer's saved work.

## Pilot and recovery

Open `.tools/HQ02-Editable.rbxl` in Studio. The saved ship is `Workspace.SkyCarrierLobby`. Select a station under `Modules` in Explorer or select an individual bay inside it. Each station pivots at its deck footprint. Each bay pivots on its trigger and carries its rings, cores and other feedback. Move `Modules.hq_spawn` for the arrival pad and spawn together. The pylons stay in `ArrivalFraming`. Ticket 03 covers runtime spawn relocation.

The [reviewed model](../../../assets/exports/SkyCarrierLobby.rbxm) is the portable handoff at `cc45033`. It contains one script-free Model. Insert it once into an empty Workspace in a fresh Rojo build of that revision to use the saved edit. Leave the generated client sky separate. Ticket 04 covers build integration. The default projects still generate HQ when absent.

The pre-conversion Rojo place is `.tools/backups/HQ02-before-dd00ba5.rbxl`. Its SHA-256 is `B2DA0FAE871E6D3E6853F8928E2F43AC2D9667F25C5CFA2B8DB3CD6A786610CC`. The matching revision is `dd00ba5e0de5942e0dab403bbb20c1c54d1834f3` in the verified local bundle `.tools/backups/lobby-05-dd00ba5.bundle`. Studio opened the backup in Edit mode with only Camera and Terrain in Workspace. Closing without saving preserved its hash. To recover, open a new copy of the backup with the matching checkout and keep live sync disconnected. Both place files and the bundle are local. The Sky05 file retained its hash and the cloud game was untouched.

## Repeat the conversion

1. With packages installed at `cc45033` or a compatible later revision, build an isolated local place. Use fresh paths for every run. Keep any designer place and its matching revision separately.

   ```powershell
   $pilot = '.tools/HQ-fresh.rbxl'
   if (Test-Path -LiteralPath $pilot) { throw 'Choose a new place path' }
   rojo build -o $pilot
   ```

2. Open that file locally in Studio. Check the title and Edit mode. Paste [convert-hq.luau](../../../scripts/lobby/convert-hq.luau) into the command bar and run once. The command checks for an empty Workspace before construction and again before attaching the validated ship. If there is a baseplate, spawn, helper or saved ship, leave it intact and use a fresh build. The pilot had no conflicting scenery.
3. For the pilot landmark, set `Railings.Rail_T3_NorthLeft.Rail_T3_NorthLeft_Accent` from cyan `#06B6D4` to amber `#FFA64D`. Save locally, close and reopen. Check the railing before Play and after Stop. Never save a running session as the ship.
4. Export the saved place to a new file. Review it before replacing a shared model. The exporter refuses an existing output path.

   ```powershell
   lune run scripts/lobby/export-hq .tools/HQ-fresh.rbxl .tools/HQ-review.rbxm
   lune run scripts/perf/audit_rbxl.luau .tools/HQ-fresh.rbxl .tools/HQ-review.rbxm
   ```

## Studio evidence on 2026-12-14

The pilot used the scripts in `3764f1e`. The converter reparented the original parts without changing their transforms, sizes or physics properties. The walking footprint remains 192 × 184 studs. The amber cap was the only deliberate part appearance change. Edit mode uses the layout's lighting quality flag and an overview camera.

| Measurement | Detached builder | Reopened pilot |
| --- | ---: | ---: |
| Physical parts | 1,082 | 1,082 |
| Collidable / touchable / queryable | 189 / 196 / 206 | 189 / 196 / 206 |
| SurfaceGuis / text labels / decals | 51 / 99 / 42 | 51 / 99 / 42 |
| Pad triggers / tagged visuals / prompts | 7 / 16 / 10 | 7 / 16 / 10 |
| Attributes | 121 | 121 |
| Descendants | 1,414 | 1,449 |

The extra 35 containers are three deck models, a hull, 20 rail sections, four thrusters and seven independent launch bays. The root, 15 modules, seven staircases and arrival framing changed from folders to models. The 100 deck parts split into 80 deck and 20 hull pieces. Moving the single spawn from the framing to the spawn module changed framing from 11 to 10 parts and modules from 633 to 634. No part was locked.

- Running the converter again refused the existing root. The amber cap, one root, one enabled HQ spawn and all 1,082 parts were present on reopen, on both server and client during each Play, and after each Stop.
- Walked the central arrival stairs on both sides at X = ±9, both terrace stairs out and back at Z = 78, and the north dais and pier stairs. The avatar reached the breach ring on both visits without jumping or teleporting along the routes. The first visit showed the ready highlight and launch banner. The second Play spawned at (0, 11.69, 76).
- Reopening the exported model with Lune showed all 15 station pivots and seven tagged trigger primary parts. Both explicit world audits passed. Lune warned about an unknown Terrain.VoxelGridAssetContentMap property in the place. Terrain is outside the ship export.
- Review at `cc45033` added a unique, populated hull requirement for grouped decks and took the bay identities from the interaction catalog. A detached Studio rehearsal produced the same counts. The saved pilot reopened with the updated selector and retained the amber edit through another Play/Stop cycle. The new export matched the original byte for byte.
- The existing seven world selection cases, all 11 Windows verification checks and the stripped release build passed. The release build checks stripping only at this stage.
