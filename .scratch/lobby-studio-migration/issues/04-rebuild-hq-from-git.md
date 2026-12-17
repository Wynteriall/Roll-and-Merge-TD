# 04: Rebuild HQ from Git

**What to build:** A teammate can reproduce the saved ship from a clean checkout. A designer can sync scripts into an open place without losing a newer local geometry edit.

**Blocked by:** 02 · Make HQ editable

**Status:** done

- [x] Document the exact steps to edit, save, export, review, import and restore a script-free ship model. Commit the pilot export outside generated build output. Make ownership of the live place and the reviewed snapshot explicit.
- [x] Make a visible local edit after exporting. Reconnect live Rojo and sync a script change. The newer Studio edit survives, and only one HQ remains. Re-export it deliberately.
- [x] Build a playable development place and a stripped release from the reviewed export in a clean checkout without the original Studio session. Inspect the saved edit, spawn, station tags and prompts before Play. Confirm Play uses the saved root.
- [x] Reject a missing, invalid or duplicated ship export during assembly. Validate the actual built hierarchy against the expected catalog and run the world audit on the artifact. A successful fallback or skipped audit cannot satisfy this check.
- [x] Verify the platform checks and stripped build. Show the same ship in both builds with developer-only tools absent from the release. The current client sky can remain generated for this ticket.

## Evidence from 2026-12-17

- **Authoring guide & ownership:** [lobby-hq-authoring.md](../../../docs/workflows/lobby-hq-authoring.md) (linked in [docs/README.md](../../../docs/README.md)) defines designer-owned `.tools/*.rbxl` vs repo-owned [SkyCarrierLobby.rbxm](../../../assets/exports/SkyCarrierLobby.rbxm) (`default.project.json` excludes `Workspace`), plus edit/save/export/review/import/restore steps.
- **Live Rojo sync & deliberate re-export (`.tools/HQ04-Editable.rbxl`):**
  - Set `Railings.Rail_T3_NorthRight.Rail_T3_NorthRight_Accent` to amber `#FFA64D` (`ffa64d`).
  - Synced and reverted a temporary comment in `src/server/Services/LobbyService.luau` via live `rojo serve`; `NorthRight` remained `ffa64d`, `Workspace.SkyCarrierLobby` stayed `1` root (`1,082` BaseParts).
  - Saved locally, closed `HQ04-Editable.rbxl`, and deliberately re-exported `assets/exports/SkyCarrierLobby.rbxm` (`SHA-256: 54C4440BDB259FB9F0A62D4CC30D7329D89E9F97CCF2525A9A217BEA0B75FC8D`, matching `.tools/HQ04-Review.rbxm` byte-for-byte).
- **Clean-checkout dev vs stripped release (`.tools/clean-checkout`, original Studio session closed):**
  - Assembled `HQ04-CleanDev.rbxl` (`552.4 KB`) via `scripts/build-dev.ps1` and `dist/release.rbxl` (`532 KB`) via `scripts/build-release.ps1` (both passed `hq validate` and `audit_rbxl.luau --require-targets`).
  - **Studio Edit & Play (`HQ04-CleanDev.rbxl`):** `1` `Model` root (`Hull`, `1,082` BaseParts), both `NorthLeft` and `NorthRight` accents `ffa64d`, `15` modules, `7` `LobbyLaunchPad`, `16` `LobbyLaunchPadVisual`, `10` `LobbyStationPrompt`, `33` `LobbyBindings`, `217` generated sky parts, player spawned above `HQSpawnLocation`, `__StudioServerBridge` & `__StudioClientBridge` present, `0` game script errors.
  - **Studio Edit & Play (`dist/release.rbxl`, `rojo serve` paused so live Rojo could not sync `src/` over `dist/`):** identical `1,082`-part `Model` ship, `NorthLeft`/`NorthRight` `ffa64d`, `15` modules, `7` pads, `16` visuals, `10` prompts, `33` `LobbyBindings`, `217` generated sky parts, player spawned above `HQSpawnLocation`, `0` dev markers across `110` scanned scripts, `__StudioServerBridge` / `__StudioClientBridge` / `DevkitPerfHudGui` / `__DevkitUiStoryPreview` all `nil` in Play, `0` script errors.
- **Rejection & offline gates:**
  - CLI rejected missing (`.tools/does-not-exist.rbxm`), corrupt (`.tools/bad-invalid.rbxm`), and duplicated-root (`.tools/bad-dup.rbxm`) exports (`exit 1`); `audit_rbxl.luau --require-targets` exited `1` in an empty directory (no silent skip).
  - `tests/unit/lobby_hq_assembly.spec.luau` covers round-trip install/audit/export, `#FFA64D` rails, corrupt bytes, duplicated roots, `Script`/`LocalScript`/`ModuleScript`/`PackageLink`, unanchored parts, missing/unknown catalog items, existing-root refusal, and `SkyCarrierClientVisuals` rejection.
  - `scripts/verify.ps1` (`12/12` checks) and `scripts/build-release.ps1` passed.
