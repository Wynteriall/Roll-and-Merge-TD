# Sky-Carrier HQ Authoring & Git Recovery Guide

This workflow defines how to edit, save, export, review, import, and restore the script-free **Sky-Carrier HQ** (`Workspace.SkyCarrierLobby`) and paired **Sky-Carrier Backdrop + Lighting** (`Workspace.SkyCarrierBackdrop` + `Lighting`) from Git.

## Ownership Boundaries

- **Live Editable Place (`.tools/*.rbxl` — Designer-Owned):**
  - Holds Edit-mode `Workspace.SkyCarrierLobby`, `Workspace.SkyCarrierBackdrop`, and `Lighting`.
  - `default.project.json` intentionally **excludes `Workspace` and `Lighting`**, so running `rojo serve` and syncing Luau scripts into an open Studio place never overwrites or duplicates designer-owned geometry or lighting.
- **Reviewed Git Snapshots (`assets/exports/*.rbxm` — Repo-Owned):**
  - `assets/exports/SkyCarrierLobby.rbxm`: script-free, anchored, catalog-validated ship model (`1,082` BaseParts, 15 modules, 7 pads, 10 prompts, `HQSpawnLocation`).
  - `assets/exports/SkyCarrierBackdrop.rbxm`: script-free, non-collidable backdrop + `Lighting` pair (`217` BaseParts: `Mothership`, `SunsetSun`, `BrightMoon`, `Horizon`, `CloudSea`, plus `Lighting` with `Sky`, `Atmosphere`, and `BloomEffect`).
  - Both snapshots are assembled together by `scripts/build-dev.ps1` / `scripts/build-dev.sh` (development) and `scripts/build-release.ps1` / `scripts/build-release.sh` (stripped release).
- **Fail-Loud Runtime Policy:**
  - Automatic procedural ship/sky generation and destructive Studio rebuild actions are **retired**.
  - Missing or malformed authored assets fail loudly at both build time and runtime (using `error(...)`, not `assert()`, so Darklua release stripping does not remove validation) with recovery instructions.

---

## 1. Open a Fresh Editable Place from Git

From a clean checkout (after `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1` on Windows):

```powershell
# Windows (refuses to overwrite an existing output path)
powershell -ExecutionPolicy Bypass -File scripts/build-dev.ps1 -Output .tools/HQ-Editable.rbxl
```

```bash
# Linux / macOS
bash scripts/build-dev.sh .tools/HQ-Editable.rbxl
```

This builds `default.project.json`, installs `SkyCarrierBackdrop.rbxm` + `Lighting` first, installs `SkyCarrierLobby.rbxm` second, validates both against `LobbyBackdrop`, `LobbyLayoutConfig`, and `LobbyInteractionCatalog`, and runs `scripts/perf/audit_rbxl.luau --require-targets` on the `.rbxl` artifact.

Open `.tools/HQ-Editable.rbxl` in Roblox Studio in **Edit mode**.

## 2. Edit in Studio & Sync Scripts with Live Rojo

1. In Edit mode, modify `Workspace.SkyCarrierLobby` (e.g., move a station under `Modules`, adjust a bay under `Modules.<station>`, or recolor a railing accent), `Workspace.SkyCarrierBackdrop` (`Mothership`, `Horizon`, `CloudSea`, celestials), or `Lighting`.
2. Keep every ship `BasePart` **Anchored = true**, keep all backdrop `BasePart`s **Anchored = true** and **CanCollide / CanQuery / CanTouch = false**, keep all required tags/attributes (`LobbyLaunchPad`, `LobbyLaunchPadVisual`, `LobbyStationPrompt`, `LaunchPadId`, `StationId`, `BaseColorHex`, `DriftPhase`, `DriftSpeed`), and never add `Script`, `LocalScript`, `ModuleScript`, or `PackageLink` instances inside either export.
3. To test updated Luau scripts alongside your geometry/lighting edit without losing it:
   - Start `rojo serve` in the repo root.
   - In Studio, click **Plugins -> Rojo -> Connect** (syncing `ReplicatedStorage`, `ServerScriptService`, and `StarterPlayer`).
   - Verify your Studio edits remain intact and only one `SkyCarrierLobby` and one `SkyCarrierBackdrop` exist.
4. Press **Play** to test, then **Stop** Play before saving. Never save or export from a running Play session (`SkyCarrierClientVisuals` must not exist).

## 3. Save Locally

Save the local `.rbxl` in Studio (**File -> Save** / `Ctrl+S`) while in **Edit mode**.

## 4. Export Script-Free Ship & Backdrop Models

Export from the saved Edit-mode `.rbxl` (safe review path first, or `--overwrite` to update the committed snapshot deliberately):

```powershell
# Ship: safe export to a new review path (refuses existing output)
lune run scripts/lobby/export-hq .tools/HQ-Editable.rbxl .tools/HQ-review.rbxm

# Ship: deliberate overwrite of the reviewed Git snapshot
lune run scripts/lobby/hq export .tools/HQ-Editable.rbxl assets/exports/SkyCarrierLobby.rbxm --overwrite

# Backdrop + Lighting: safe export to a review path, or deliberate overwrite
lune run scripts/lobby/sky export .tools/HQ-Editable.rbxl .tools/Backdrop-review.rbxm
lune run scripts/lobby/sky export .tools/HQ-Editable.rbxl assets/exports/SkyCarrierBackdrop.rbxm --overwrite
```

Both exporters reject Play-mode places, missing/duplicate roots, disallowed classes, and catalog/geometry mismatches, and re-validate the written `.rbxm` from disk.

## 5. Review, Validate & Produce Clean Builds

Run all validation and build gates before committing:

```powershell
# 1. Validate both exported models
lune run scripts/lobby/hq validate assets/exports/SkyCarrierLobby.rbxm
lune run scripts/lobby/sky validate assets/exports/SkyCarrierBackdrop.rbxm

# 2. Run explicit offline World Audit on both exports
lune run scripts/perf/audit_rbxl.luau --require-targets assets/exports/SkyCarrierLobby.rbxm assets/exports/SkyCarrierBackdrop.rbxm

# 3. Run full Tier 1 verification gate (Selene, StyLua, luau-lsp, Frktest, hot-loops, hq-validate, sky-validate, audit-rbxl)
powershell -ExecutionPolicy Bypass -File scripts/verify.ps1

# 4. Build and validate the stripped release place (dist/release.rbxl)
powershell -ExecutionPolicy Bypass -File scripts/build-release.ps1
```

- **Studio Playtest of `dist/release.rbxl`:** Stop `rojo serve` (or disconnect Rojo) before opening/playing `dist/release.rbxl` in Studio so live Rojo does not auto-sync unstripped `src/` scripts over `dist/` in memory.

On Linux/macOS, use `bash scripts/verify.sh` and `bash scripts/build-release.sh`.

## 6. Restore / Recover a Prior Lobby

If a local Studio edit or bad export breaks validation:

1. **Restore the reviewed exports from Git** at the target revision:
   ```powershell
   git checkout <known-good-commit> -- assets/exports/SkyCarrierLobby.rbxm assets/exports/SkyCarrierBackdrop.rbxm
   ```
2. **Verify both restored snapshots** before building:
   ```powershell
   lune run scripts/lobby/hq validate assets/exports/SkyCarrierLobby.rbxm
   lune run scripts/lobby/sky validate assets/exports/SkyCarrierBackdrop.rbxm
   lune run scripts/perf/audit_rbxl.luau --require-targets assets/exports/SkyCarrierLobby.rbxm assets/exports/SkyCarrierBackdrop.rbxm
   ```
3. **Rebuild into a fresh local `.rbxl`** (never overwrite a designer's in-progress file):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/build-dev.ps1 -Output .tools/HQ-Recovered.rbxl
   ```
4. **Restore code + exports together** by checking out an isolated worktree at `<known-good-commit>` and running `scripts/build-dev.ps1` / `scripts/build-release.ps1` from that revision.
