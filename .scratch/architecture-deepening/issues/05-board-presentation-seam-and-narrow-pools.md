# 05: Split BoardVisualController Around a Testable BoardPresentation Seam & Narrow Pool Adapters

**Priority:** Worth exploring · **Dependency Category:** `ports & adapters`

**What to build:** Extract deterministic enemy extrapolation, range-ring, badge, and VFX rules from `src/client/Controllers/BoardVisualController.luau` (852L) into a pure `src/shared/Modules/BoardPresentation.luau` module, and split Roblox Instance pools into narrow, diff-guarded adapters (`UnitRigPool`, `EnemyPool`, `CombatVfxPool`, `IndicatorAdapter`).

**Blocked by:** 03, 04

**Status:** todo

- [ ] Extract deterministic presentation math (enemy extrapolation respecting boss/add speeds and Chill/Frost Pocket slows, range ring diameter with Tactician aura, VFX density gating/ring duration, badge formatting) into pure `src/shared/Modules/BoardPresentation.luau`.
- [ ] Split `BoardVisualController.luau` into narrow pool adapters subscribed only to the Charm atoms they render (decoupling `colorblindMode`, selection/drag, and 10 Hz state updates).
- [ ] Mutate 3D Unit rig transparency in-place during drag instead of destroying/rebuilding rigs in `UnitVisualRegistry.buildTileUnits`, and diff-guard `slot.part.Size` / `Color` in `RenderStepped`.
- [ ] Render Broker's `BountyZone` track ring using replicated `trackZones` and replace the `damageType == "Elemental"` Frost Pocket heuristic with explicit shot/zone descriptors.
- [ ] Deduplicate `computeCurrentScale` / `bindCameraViewport` (`HudController` & `LobbyHudController`) and `makeStaticPart` (`ArenaController` & `BoardVisualController`), add Lune tests for `BoardPresentation`, and verify `bash scripts/verify.sh` passes green.
