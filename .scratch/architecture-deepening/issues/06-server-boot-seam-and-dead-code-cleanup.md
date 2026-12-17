# 06: Tighten Server Session/Profile Boot Seam & Remove Dead Stubs

**Priority:** Speculative · **Dependency Category:** `local-substitutable`

**What to build:** Replace untyped `registry: { [string]: any }` lookups in `SessionService.luau` and `LobbyService.luau` with explicit typed boot wiring in `src/server/init.server.luau`, pass typed `DataStoreConfig` explicitly into `DataService`, add an in-memory store stand-in for `ProfileService` testing, and remove unused stubs/packages.

**Blocked by:** None (can start immediately)

**Status:** todo

- [ ] Replace untyped `registry: { [string]: any }` reflection and `type(...) == "function"` checks in `SessionService.luau` and `LobbyService.luau` with explicit typed interfaces wired from `src/server/init.server.luau`.
- [ ] Pass typed `DataStoreConfig` explicitly from `ProfileService.luau` into `DataService.luau` instead of relying on invisible `Init()` order side effects.
- [ ] Provide an in-memory store adapter so `ProfileService` load -> migrate -> reward credit -> settings sync flows can be tested offline in Lune.
- [ ] Remove dead `LobbyService.registerLaunchCallback` / `notifyLaunchStub` stubs and unused `CharmSync` from `wally.toml` (re-syncing packages via `scripts/sync-packages.ps1` if edited on Windows).
- [ ] Verify `bash scripts/verify.sh` and `bash scripts/build-release.sh` pass green.
