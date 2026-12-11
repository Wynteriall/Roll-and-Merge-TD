# 03: Unify Match Snapshot / View / HUD Pipeline Behind MatchViewCodec & Typed Action Sinks

**Priority:** Strong · **Dependency Category:** `ports & adapters`

**What to build:** Centralize `MatchView` (structurally compatible with `MatchReadView`), `encodeSnapshot`, `decodeSnapshot`, and `createMockView` in `src/shared/Modules/MatchViewCodec.luau`; move Profile/Settings Blink relays out of `MatchStateController.luau`; collapse `MatchHudProps`'s 17 individual callbacks into `matchActions` and `settingsActions` sinks.

**Blocked by:** 01

**Status:** todo

- [ ] Create `src/shared/Modules/MatchViewCodec.luau` owning canonical `MatchView`, `encodeSnapshot(state)`, `decodeSnapshot(payload)`, `createDefaultView()`, and `createMockView(overrides?)`.
- [ ] Delete `HudHelpers.asReadView` (`:: any` cast) and stop allocating dummy `UnitInstanceState` tables on every 10 Hz snapshot in `MatchStateController.luau`.
- [ ] Remove all 10 `src/client/UI/` imports of `MatchStateController` by moving view types and action sink interfaces into `src/shared/Modules/`.
- [ ] Move Profile/Settings Blink relay pass-throughs (`requestProfileSync`, `savePlayerSettings`, `onPlayerSettingsSync`) out of `MatchStateController.luau` into `SettingsController.luau` / a dedicated controller.
- [ ] Replicate `state.trackZones` (Broker `BountyZone`) cleanly through `blink.blink` and `MatchViewCodec`, add a Lune codec round-trip test, and verify `bash scripts/verify.sh` passes green.
