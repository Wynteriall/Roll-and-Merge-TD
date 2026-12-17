# Client Context (Layer 2)

Maps to `StarterPlayerScripts/Client`. For Vide HUD components and stories, also read `UI/CONTEXT.md`.

## Scope & Boundaries

- **`Controllers/SessionController.luau`** owns the Lobby ↔ Match session atom (`sessionAtom`) and handles `LaunchFromPad` / `ReturnToLobby` / `SessionChanged` Blink events; boots first in `init.client.luau`.
- **`Controllers/MatchStateController.luau`** is the match-gameplay Blink bridge (`Generated/Net/Client`), owning `matchStateAtom` (`MatchViewCodec.MatchView`), selection/drag atoms, enemy/shot caches, and match action senders.
- **`Controllers/ProfileController.luau`** owns `profileSummaryAtom` and listens to `ProfileSummary` over Blink.
- **`Controllers/SettingsController.luau`** owns local `settingsAtom` / `settingsOpenAtom` / `deviceBucketAtom` and syncs debounced device-bucket settings (`RequestProfileSync`, `SavePlayerSettings`, `PlayerSettingsSync`) directly over Blink.
- Visual and input controllers (`LobbyVisualController`, `LobbyInteractionController`, `LobbyHudController`, `ArenaController`, `BoardVisualController`, `GridInputController`, `HudController`) read atoms and call `SessionController` / `MatchStateController` / `ProfileController` / `SettingsController` methods instead of touching Blink directly.
- Keep `init.client.luau` as the single explicit startup registry (`SessionController`, `MatchStateController`, `ProfileController`, and `SettingsController` boot first).

## Read Before Editing

- `init.client.luau` — controller startup order and Studio-only `PerfController` guard.
- `Controllers/MatchStateController.luau` — match atoms, enemy/shot caches, and match RPC senders.
- `src/shared/Modules/MatchViewCodec.luau` — canonical `MatchView`, `MatchSnapshot` codec, and `MatchActionSink`.
- `CODING_STANDARDS.md` — lifecycle, `Trove`, `__STUDIO_DEV__` guard, and `PerfMonitor` rules.

## Change Impact

- Adding a Controller requires registering it in `modules` inside `init.client.luau`.
- Adding fields to `MatchSnapshotPayload` requires updating `src/shared/Modules/MatchViewCodec.luau` (`MatchSnapshot`, `MatchView`, `encodeSnapshot`, `decodeSnapshot`, `createDefaultView`, `createMockView`), plus any consuming UI in `UI/`.

## Done When

- Connections and instances are tracked in `Trove`, Studio hooks are properly guarded, and `scripts/verify.ps1` passes.
