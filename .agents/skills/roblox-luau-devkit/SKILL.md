---
name: roblox-luau-devkit
description: Portable Roblox --!strict Luau architecture, service/controller lifecycle, frame-budget hygiene, Blink networking, and ProfileStore verification rules for Roll-and-Merge-TD (fallback when the local roblox-devkit plugin is unavailable).
---
# Roblox Luau Devkit (Portable Project Skill)

Use this skill alongside `CODING_STANDARDS.md` and `CONTEXT.md` whenever building, editing, or reviewing Roblox `--!strict` Luau code in `src/` or `tests/` (especially in cloud VMs where local `.agents/plugins.json` is not mounted).

## 1. Roblox Reuse Ladder

Evaluate solutions in strict order before writing custom systems:
1. **MVP Need** — Only build what the active sprint/ticket asks for.
2. **Existing Devkit / Shared** — Check `src/shared/Devkit/` (`Theme`, `PerfMonitor`, `PerfUtil`, `StudioBridge`, `WorldAuditCore`) and `src/shared/Modules/` before adding helpers.
3. **Native Roblox** — Prefer Roblox Services, Constraints, `UIListLayout` + `UIFlexItem`, or built-in `Instance` features.
4. **Installed Wally Package** — Use `Trove`, `LemonSignal`, `Charm`, `Vide`, `VideCharm`, and `ProfileStore` from `wally.toml`.
5. **Custom `--!strict` Luau** — Keep pure gameplay rules in `src/shared/Modules/` with **zero** `game:GetService` or Roblox `Instance` calls so offline Lune tests run directly.

## 2. Lifecycle, Memory & Studio Guards

- Every Service (`src/server/Services/`) and Controller (`src/client/Controllers/`) must export `Init(registry)` and `Start()` (plus `Destroy()` when owning runtime state), and register in `init.server.luau` / `init.client.luau`.
- Call `debug.setmemorycategory(moduleName)` inside `Init()`.
- **Per-player Troves:** Never bind per-player signals (e.g., `player.CharacterAdded`) directly to a server-lifetime `serviceTrove`. Create a per-player child `Trove` via `serviceTrove:Extend()` and clean/remove it on `Players.PlayerRemoving`.
- **Event-await over polling:** Never spin with `task.wait(...)` loops when a `LemonSignal` or `RBXScriptSignal` exists (e.g. `DataService.onProfileLoaded` + `Players.PlayerRemoving` + `task.delay`).
- **Studio Dev Guard:** Wrap all Studio-only hooks (`StudioBridge.expose`, `PerfService`, `PerfController`, `UiStoryMounter`) with:
  ```lua
  if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
  ```

## 3. Performance & Allocation Hygiene

- Wrap every `RunService` loop (`Heartbeat`, `RenderStepped`) with `PerfMonitor.wrapDt` / `PerfMonitor.wrapNoArg` / `PerfMonitor.scope` (or `-- perf-ignore: <reason>`).
- **Diff-guard periodic work:** Never rewrite dozens of Instance properties (`BackgroundColor3`, `Size`, `Color`) every 10 Hz snapshot or `RenderStepped` frame without checking a cached key (`lastColorblindMode`, `PerfUtil.setAttributeIfChanged`).
- **No per-frame allocations or rig rebuilds:** Preallocate or skip scratch tables when unused; mutate visual transparency/CFrames in place during drag instead of destroying and rebuilding 3D rigs.
- Avoid `:GetDescendants()` and `RaycastParams.new()` in hot paths; use `CollectionService` tags and `PerfUtil.createExcludeRaycastParams()`.

## 4. Type Safety, Blink & Done Gate

- **Single source of truth for types:** Reuse canonical types from `MatchTypes.luau` (never redefine `ClassId` or unit enums in sibling modules) and keep `:: any` casts out of gameplay/UI code.
- **Network schemas:** Edit `blink.blink` and run `blink blink.blink --yes` (`src/shared/Generated/Net/` is tool-owned). When server actions spawn or alter enemies (`TriggerBounty`, `CastAvatarSkill`), send both `MatchSnapshot` and `EnemyFrame`.
- **Done Gate:** Always run `stylua src tests`, `bash scripts/verify.sh` (or `scripts/verify.ps1`), and `bash scripts/build-release.sh` when Studio guards or build configs change.
