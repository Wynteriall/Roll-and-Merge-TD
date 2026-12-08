# Repo Context Router (Layer 1)

Load only the area contract that matches the current task.

## Task Routing

- **Gameplay rules, economy, combat, board math, types, config:** `src/shared/CONTEXT.md`
- **Server match loop, sessions, network handlers, persistence:** `src/server/CONTEXT.md`
- **Client state atoms, 3D arena/board visuals, grid input:** `src/client/CONTEXT.md`
- **HUD components, Vide 0.4.1 layout, UI stories:** `src/client/UI/CONTEXT.md`
- **Game-wide progress, missing pillars & idea inbox:** `docs/PROGRESS.md`
- **Game design docs & new unit/enemy/boss sheets:** `docs/README.md` and `docs/design/content/README.md`
- **Offline unit tests (Lune / frktest):** `tests/unit/run.luau`

## Change-Impact Map

- **Network events or payloads:** edit `blink.blink` -> run `blink blink.blink --yes` (updates `src/shared/Generated/Net/`) -> wire `src/server/Services/MatchService.luau` and `src/client/Controllers/MatchStateController.luau`.
- **New Service or Controller:** register startup order in `src/server/init.server.luau` or `src/client/init.client.luau`.
- **New unit, rarity, or upgrade track:** keep `src/shared/Modules/MatchTypes.luau`, `GameConfig.luau`, `blink.blink`, and `tests/unit/` in sync.
- **New unit test file:** require it inside `tests/unit/run.luau`.
- **Wally dependency change:** edit `wally.toml` -> run `scripts/sync-packages.ps1`.
- **Design lock, system milestone, or new game pillar:** update `docs/PROGRESS.md` (keep per-entity grids in `docs/design/content/roster-coverage.md` and deep debates in `docs/design/open-decisions.md`).

## Stable References (Layer 3)

- `CODING_STANDARDS.md` — Reuse ladder, lifecycle, Vide UI, and performance rules.
- `GLOSSARY.md` — Canonical game and domain terminology.
- `default.project.json` — Rojo DataModel mapping (`shared`, `server`, `client` boundaries).

## Done Gate

Run `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` (Windows) or `bash scripts/verify.sh` (Linux/macOS) before finishing; also run `scripts/build-release.ps1` / `bash scripts/build-release.sh` when touching Studio dev guards or build configs.
