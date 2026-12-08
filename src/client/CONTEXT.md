# Client Context (Layer 2)

Maps to `StarterPlayerScripts/Client`. For Vide HUD components and stories, also read `UI/CONTEXT.md`.

## Scope & Boundaries

- **`Controllers/SessionController.luau`** owns the Lobby ↔ Match session atom (`sessionAtom`) and handles `LaunchFromPad` / `ReturnToLobby` / `SessionChanged` Blink events; boots first in `init.client.luau`.
- **`Controllers/MatchStateController.luau`** is the single match-gameplay and profile/settings network bridge (`Generated/Net/Client`), owning `matchStateAtom`, `profileSummaryAtom`, `onPlayerSettingsSync`, selection/drag atoms, and action senders.
- **`Controllers/SettingsController.luau`** owns local `settingsAtom` / `settingsOpenAtom` / `deviceBucketAtom` and syncs debounced device-bucket settings through `MatchStateController`.
- Visual and input controllers (`LobbyVisualController`, `LobbyInteractionController`, `LobbyHudController`, `ArenaController`, `BoardVisualController`, `GridInputController`, `HudController`) read atoms and call `SessionController` / `MatchStateController` / `SettingsController` methods instead of touching Blink directly.
- Keep `init.client.luau` as the single explicit startup registry (`SessionController`, `MatchStateController`, and `SettingsController` boot first).

## Read Before Editing

- `init.client.luau` — controller startup order and Studio-only `PerfController` guard.
- `Controllers/MatchStateController.luau` — `ClientMatchView`, atoms, and RPC senders.
- `CODING_STANDARDS.md` — lifecycle, `Trove`, `__STUDIO_DEV__` guard, and `PerfMonitor` rules.

## Change Impact

- Adding a Controller requires registering it in `modules` inside `init.client.luau`.
- Adding fields to `MatchSnapshotPayload` requires updating `ClientMatchView` and `applySnapshot` in `MatchStateController.luau`, plus any consuming HUD props in `UI/`.

## Done When

- Connections and instances are tracked in `Trove`, Studio hooks are properly guarded, and `scripts/verify.ps1` passes.
