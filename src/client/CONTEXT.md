# Client Context (Layer 2)

Maps to `StarterPlayerScripts/Client`. For Vide HUD components and stories, also read `UI/CONTEXT.md`.

## Scope & Boundaries

- **`Controllers/MatchStateController.luau`** is the single network bridge (`Generated/Net/Client`) and owner of client Charm atoms (`matchStateAtom`, `profileSummaryAtom`, selection/drag atoms) and action/profile/settings senders.
- **`Controllers/SettingsController.luau`** owns client accessibility/display/performance/audio Charm atoms (`deviceBucketAtom`, `settingsAtom`, `settingsOpenAtom`) backed by `src/shared/Modules/PlayerSettings.luau`, hydrating per-device saved settings and debounce-saving edits through `MatchStateController`.
- Visual and input controllers (`ArenaController`, `BoardVisualController`, `GridInputController`, `HudController`) read atoms and call `MatchStateController` / `SettingsController` methods instead of touching Blink directly.
- Keep `init.client.luau` as the single explicit startup registry (`MatchStateController` and `SettingsController` boot first).

## Read Before Editing

- `init.client.luau` — controller startup order and Studio-only `PerfController` guard.
- `Controllers/MatchStateController.luau` — `ClientMatchView`, atoms, and RPC senders.
- `CODING_STANDARDS.md` — lifecycle, `Trove`, `__STUDIO_DEV__` guard, and `PerfMonitor` rules.

## Change Impact

- Adding a Controller requires registering it in `modules` inside `init.client.luau`.
- Adding fields to `MatchSnapshotPayload` requires updating `ClientMatchView` and `applySnapshot` in `MatchStateController.luau`, plus any consuming HUD props in `UI/`.

## Done When

- Connections and instances are tracked in `Trove`, Studio hooks are properly guarded, and `scripts/verify.ps1` passes.
