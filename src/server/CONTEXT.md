# Server Context (Layer 2)

Maps to `ServerScriptService/Server` (never replicated to clients).

## Scope & Boundaries

- **`Services/`** owns authoritative match state (`MatchService.luau`), player profile persistence/sync (`ProfileService.luau`), per-player sessions, Blink RPC validation, and ProfileStore session management (`Devkit/DataService.luau`).
- Delegate deterministic match, economy, combat, and profile schema/migration logic to `src/shared/Modules/` rather than duplicating rules in services.
- Keep `init.server.luau` as the single explicit startup registry (`ProfileService` must boot before `DataService` so it configures the store name, template, and migrations prior to store creation).

## Read Before Editing

- `init.server.luau` — service boot order (`ProfileService` → `DataService` → `MatchService`) and Studio-only `PerfService` registration.
- `blink.blink` — authoritative client-to-server and server-to-client schemas.
- `CODING_STANDARDS.md` — lifecycle, `Trove`, `__STUDIO_DEV__` guard, and `PerfMonitor` rules.

## Change Impact

- Adding a Service requires registering it in `modules` inside `init.server.luau`.
- Adding or changing RPC payloads requires running `blink blink.blink --yes` and updating `src/shared/Modules/MatchViewCodec.luau` plus the owning client controller (`MatchStateController`, `ProfileController`, `SettingsController`, `SessionController`).
- Changing saved player profile fields requires updating `src/shared/Modules/PlayerProfile.luau` (and adding a sequential migrator when bumping `SCHEMA_VERSION`) plus `tests/unit/player_profile.spec.luau`.

## Done When

- Studio-only hooks use `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then`, hot loops are instrumented, and `scripts/verify.ps1` (plus `scripts/build-release.ps1` if guards changed) passes.
