# 01: Mode-Aware `TrackGeometry` (`SoloSingleGrid` vs. `CoopSplitLane`)

**What to build:** Extend `src/shared/Modules/TrackGeometry.luau` with two deterministic pure-Luau board layouts matching the locked spec in `docs/design/visuals/art-direction.md`:
1. **`SoloSingleGrid` (Mothership Breach):** One single `6×3` coalition pad centered at `(0, GRID_Y, 0)` inside the enemy oval loop — zero unused dormant grid.
2. **`CoopSplitLane` (2P World Defense):** Two separate `6×3` pads (Player 1 near `+Z`, Player 2 far `-Z`) with an **enemy path running through the middle** between them so both players' Defender ranges and auras overlap on the shared center lane.

**Blocked by:** None (can start immediately)

**Status:** todo

- [ ] Define `BoardLayoutId = "SoloSingleGrid" | "CoopSplitLane"` in `MatchTypes.luau` (or `TrackGeometry.luau`) and support layout-parameterized `getTilePosition(layout, side, tileIdx)`, `sampleTrackXZ(layout, distance)`, `sampleTrackXZYaw(layout, distance)`, and `getLoopLength(layout)` while keeping backward-compatible defaults so existing callers and tests stay green.
- [ ] In `SoloSingleGrid`, center the single `6×3` grid cleanly inside a tightened oval track with consistent margin around all 4 sides and verify every unit's range covers the track as intended.
- [ ] In `CoopSplitLane`, route the enemy path cleanly through the middle corridor between Player 1's `6×3` grid and Player 2's `6×3` grid (with zero tile/track overlap and symmetric tile-to-center-lane distances for both players).
- [ ] Update `CombatLogic.luau` and `BoardVisualController.luau` to query the active match's `BoardLayoutId` rather than assuming a single hardcoded geometry.
- [ ] Add Lune unit tests in `tests/unit/` covering both layouts (loop continuity, non-overlapping tiles vs. track width, symmetric 2P middle-lane clearance, and range checks); `bash scripts/verify.sh` passes green.
