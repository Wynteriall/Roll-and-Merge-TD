# 02: Session Mode → Arena Layout & Theme Routing

**What to build:** Connect Lobby launch pads (`mothership_breach` vs. `coop_2p` / `coop_4p`) to explicit `arenaTheme` (`"MothershipBreach" | "WorldDefense"`) and `boardLayout` (`"SoloSingleGrid" | "CoopSplitLane"`) metadata carried through `SessionLogic`, `SessionService`, `blink.blink`, and `SessionController` so `ArenaController` automatically builds the story-matched battlefield on launch.

**Blocked by:** `01`

**Status:** todo

- [ ] Define canonical `ArenaThemeId = "MothershipBreach" | "WorldDefense"` and map launch pad / match mode to `{ arenaTheme, boardLayout }` in `src/shared/Modules/SessionLogic.luau` (`MothershipBreach` → `SoloSingleGrid`; `Coop2P` → `WorldDefense` + `CoopSplitLane`).
- [ ] Replicate `arenaTheme` and `boardLayout` in `SessionChanged` via `blink.blink` (regenerate `src/shared/Generated/Net/` with `blink blink.blink --yes`), wire `SessionService.luau`, `MatchService.luau`, and `SessionController.luau`.
- [ ] Refactor `ArenaController.luau` to dispatch its geometry, lighting, and tactical camera framing via a clean theme/layout registry keyed by `(arenaTheme, boardLayout)` instead of a single hardcoded Sky-Carrier deck builder.
- [ ] Verify clean Lobby ↔ Match round-trip: entering either arena applies its lighting/skybox and exiting cleanly restores Sky-Carrier HQ twilight lighting and camera.
- [ ] Add unit tests in `tests/unit/` for mode-to-theme/layout mapping; `bash scripts/verify.sh` passes green.
