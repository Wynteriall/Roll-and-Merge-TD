# Sky-Carrier HQ Authoring & Git Recovery Guide

This workflow defines how to edit, save, export, review, import, and restore the script-free **Sky-Carrier HQ** (`Workspace.SkyCarrierLobby`) from Git.

## Ownership Boundaries

- **Live Editable Place (`.tools/*.rbxl` — Designer-Owned):**
  - Holds Edit-mode `Workspace.SkyCarrierLobby` geometry, part transforms, colors, `HQSpawnLocation`, station prompts, and launch pad anchors.
  - `default.project.json` intentionally **excludes `Workspace`**, so running `rojo serve` and syncing Luau scripts into an open Studio place never overwrites or duplicates designer-owned geometry.
- **Reviewed Git Snapshot (`assets/exports/SkyCarrierLobby.rbxm` — Repo-Owned):**
  - Script-free, anchored, catalog-validated Roblox model export committed outside generated `dist/` output.
  - Serves as the single deterministic input for clean development builds (`scripts/build-dev.ps1` / `scripts/build-dev.sh`) and stripped release builds (`scripts/build-release.ps1` / `scripts/build-release.sh`).
- **Generated Client Sky (Ticket 04 Scope):**
  - The client sky backdrop (`SkyCarrierClientVisuals`) remains generated at runtime by `LobbyVisualController` during Ticket 04. Paired backdrop assembly (`assets/exports/SkyCarrierBackdrop.rbxm`) is integrated in Ticket 06.

---

## 1. Import / Open a Fresh Editable Place from Git

From a clean checkout (after `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1` on Windows):

```powershell
# Windows (refuses to overwrite an existing output path)
powershell -ExecutionPolicy Bypass -File scripts/build-dev.ps1 -Output .tools/HQ-Editable.rbxl
```

```bash
# Linux / macOS
bash scripts/build-dev.sh .tools/HQ-Editable.rbxl
```

This builds `default.project.json` into a temporary place, installs `assets/exports/SkyCarrierLobby.rbxm` into `Workspace`, sets `Lighting.PrioritizeLightingQuality = true`, validates the built hierarchy against `LobbyLayoutConfig` and `LobbyInteractionCatalog`, and runs `scripts/perf/audit_rbxl.luau --require-targets` on the `.rbxl` artifact.

Open `.tools/HQ-Editable.rbxl` in Roblox Studio in **Edit mode**.

## 2. Edit in Studio & Sync Scripts with Live Rojo

1. In Edit mode, modify `Workspace.SkyCarrierLobby` (e.g., move a station under `Modules`, adjust a bay under `Modules.<station>`, or recolor a railing accent).
2. Keep every `BasePart` **Anchored = true**, keep all required tags/attributes (`LobbyLaunchPad`, `LobbyLaunchPadVisual`, `LobbyStationPrompt`, `LaunchPadId`, `StationId`, `BaseColorHex`), and never add `Script`, `LocalScript`, `ModuleScript`, or `PackageLink` instances inside `SkyCarrierLobby`.
3. To test updated Luau scripts alongside your geometry edit without losing it:
   - Start `rojo serve` in the repo root.
   - In Studio, click **Plugins -> Rojo -> Connect** (syncing `ReplicatedStorage`, `ServerScriptService`, and `StarterPlayer`).
   - Verify your Studio geometry edit remains intact and only one `Workspace.SkyCarrierLobby` exists.
4. Press **Play** to test, then **Stop** Play before saving. Never save or export from a running Play session (`SkyCarrierClientVisuals` must not exist).

## 3. Save Locally

Save the local `.rbxl` in Studio (**File -> Save** / `Ctrl+S`) while in **Edit mode**.

## 4. Export a Script-Free Ship Model

Export `Workspace.SkyCarrierLobby` to a review path first (or deliberately overwrite the committed snapshot with `--overwrite`):

```powershell
# Safe export to a new review path (refuses existing output)
lune run scripts/lobby/export-hq .tools/HQ-Editable.rbxl .tools/HQ-review.rbxm

# Or deliberate overwrite of the reviewed Git snapshot
lune run scripts/lobby/hq export .tools/HQ-Editable.rbxl assets/exports/SkyCarrierLobby.rbxm --overwrite
```

Both commands reject Play-mode places, missing/duplicate roots, unanchored parts, disallowed classes (`Script`, `LocalScript`, `ModuleScript`, `PackageLink`), and catalog mismatches, and re-validate the written `.rbxm` from disk.

## 5. Review, Validate & Produce Clean Builds

Run all validation and build gates before committing:

```powershell
# 1. Validate the exported model against LobbyLayoutConfig & LobbyInteractionCatalog
lune run scripts/lobby/hq validate assets/exports/SkyCarrierLobby.rbxm

# 2. Run explicit offline World Audit on the export (fails if no targets or any budget fails)
lune run scripts/perf/audit_rbxl.luau --require-targets assets/exports/SkyCarrierLobby.rbxm

# 3. Run full Tier 1 verification gate (Selene, StyLua, luau-lsp, Frktest, hot-loops, hq-validate, audit-rbxl)
powershell -ExecutionPolicy Bypass -File scripts/verify.ps1

# 4. Build and validate the stripped release place (dist/release.rbxl)
powershell -ExecutionPolicy Bypass -File scripts/build-release.ps1
```

- **Studio Playtest of `dist/release.rbxl`:** Disconnect Rojo (or stop `rojo serve`) before opening/playing `dist/release.rbxl` in Studio so live Rojo does not auto-sync unstripped `src/` scripts over `dist/` in memory.

On Linux/macOS, use `bash scripts/verify.sh` and `bash scripts/build-release.sh`.

## 6. Restore / Recover a Prior Ship

If a local Studio edit or bad export breaks validation:

1. **Restore the reviewed model from Git** at the target revision:
   ```powershell
   git checkout <known-good-commit> -- assets/exports/SkyCarrierLobby.rbxm
   ```
2. **Verify the restored snapshot** before building:
   ```powershell
   lune run scripts/lobby/hq validate assets/exports/SkyCarrierLobby.rbxm
   lune run scripts/perf/audit_rbxl.luau --require-targets assets/exports/SkyCarrierLobby.rbxm
   ```
3. **Rebuild into a fresh local `.rbxl`** (never overwrite a designer's in-progress file):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/build-dev.ps1 -Output .tools/HQ-Recovered.rbxl
   ```
4. If code and model must be restored together, create a clean worktree or checkout at `<known-good-commit>` and run `scripts/build-dev.ps1` / `scripts/build-release.ps1` from that revision.
