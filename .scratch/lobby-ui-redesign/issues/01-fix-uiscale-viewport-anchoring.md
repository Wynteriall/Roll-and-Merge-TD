# 01: Fix `UIScale` Full-Screen Viewport Anchoring (Lobby + Match HUD)

**What to build:** Fix the root `UIScale` coordinate-box shrink bug in `src/client/UI/LobbyHud.luau` and `src/client/UI/MatchHud.luau` so corner- and edge-anchored HUD groups align to true screen margins across all viewport resolutions and `Theme.computeViewportScale` values (`0.75`–`1.35`).

**Problem summary:** Both `LobbyHud.luau` and `MatchHud.luau` currently mount a `UIScale` directly inside a `Size = UDim2.fromScale(1, 1)` root `Frame` (`AnchorPoint = (0, 0)`). When `viewportScale < 1` (e.g., `0.75` on phones or smaller windows), Roblox shrinks the entire root `Frame` toward the top-left corner, leaving right- and bottom-anchored elements (`GUIDE`, `BottomDock`, match corner docks) floating ~75% across the screen instead of hugging the screen edges.

**Blocked by:** None (can start immediately)

**Status:** todo

- [ ] Keep the root HUD container (`LobbyHudRoot`, `MatchHudRoot`) full-screen (`1, 1`) without shrinking its outer bounds — either apply `UIScale` per anchored dock/modal group or compensate the scaled container's `Size` (`1 / scale`) while preserving `Theme.Layout.SafeInsets` (`Enum.ScreenInsets.CoreUISafeInsets`).
- [ ] Verify corner and edge anchors (`TopLeft`, `TopRight`, `MidLeft`, `MidRight`, `BottomCenter`) sit flush against true safe-area margins across desktop (`1920×1080`, `1280×720`) and mobile landscape (`844×390`, `667×375`) at scales `0.75`–`1.35`.
- [ ] Update `src/client/UI/LobbyHud.story.luau` and `src/client/UI/MatchHud.story.luau` to exercise scaled anchoring, and add a pure-Luau layout/scale helper unit test in `tests/unit/` (registered in `tests/unit/run.luau`).
- [ ] Verify `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` passes and run a Studio playtest confirming `0` console errors.
