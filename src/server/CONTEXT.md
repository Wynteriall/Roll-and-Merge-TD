# Server Context (Layer 2)

Maps to `ServerScriptService/Server` (never replicated to clients).

## Scope & Boundaries

- **`Services/`** owns authoritative match state, per-player sessions, Blink RPC validation, and persistence (`Devkit/DataService.luau`).
- Delegate deterministic match, economy, and combat math to `src/shared/Modules/` rather than duplicating rules in services.
- Keep `init.server.luau` as the single explicit startup registry (`Init(registry)` then `Start()`).

## Read Before Editing

- `init.server.luau` — service boot order and Studio-only `PerfService` registration.
- `blink.blink` — authoritative client-to-server and server-to-client schemas.
- `CODING_STANDARDS.md` — lifecycle, `Trove`, `__STUDIO_DEV__` guard, and `PerfMonitor` rules.

## Change Impact

- Adding a Service requires registering it in `modules` inside `init.server.luau`.
- Adding or changing RPC payloads requires running `blink blink.blink --yes` and updating `src/client/Controllers/MatchStateController.luau`.

## Done When

- Studio-only hooks use `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then`, hot loops are instrumented, and `scripts/verify.ps1` (plus `scripts/build-release.ps1` if guards changed) passes.
