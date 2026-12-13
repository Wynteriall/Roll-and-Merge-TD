# Shared Context (Layer 2)

Maps to `ReplicatedStorage/Shared` (replicated to both client and server).

## Scope & Boundaries

- **`Modules/`** holds deterministic gameplay logic, types, tuning config, and track geometry. Keep it pure Luau (no `game:GetService` or Roblox Instances) so offline Lune unit tests run directly.
- **`Devkit/`** holds shared utilities (`Theme`, `PerfMonitor`, `PerfUtil`, `StudioBridge`). Check here before writing new helpers.
- **`Generated/`** is tool-owned output (`Generated/Net/` comes from `blink.blink`). Edit the source schema and regenerate instead of hand-editing.

## Read Before Editing

- `Modules/MatchTypes.luau` — shared state and action contracts.
- `Modules/GameConfig.luau` — economy, grid, unit, and wave constants.
- `CODING_STANDARDS.md` — Roblox Reuse Ladder and performance rules.

## Change Impact

- Edits to enums or structs in `Modules/MatchTypes.luau` must match `blink.blink`, `Modules/MatchViewCodec.luau`, `src/server/Services/MatchService.luau`, and `src/client/Controllers/MatchStateController.luau`.
- New pure modules or rule changes belong in `tests/unit/*.spec.luau` and must be required in `tests/unit/run.luau`.

## Done When

- Offline unit tests cover the behavior change and `scripts/verify.ps1` passes.
