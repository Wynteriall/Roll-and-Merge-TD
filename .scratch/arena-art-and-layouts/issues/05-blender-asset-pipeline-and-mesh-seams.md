# 05: Enemy Mesh-Override Seam & Headless Blender `.glb` Pipeline

**What to build:** Mirror `UnitVisualRegistry.registerModelOverride` on the enemy side (`EnemyVisualConfig` / `BoardVisualController`) so imported `.glb` `MeshPart` models drop straight in without touching combat logic, and validate a repeatable headless Blender Python (`bpy`) script → 4-angle visual inspect → `.glb` export workflow inside `assets/exports/` respecting `docs/design/visuals/art-direction.md` triangle budgets.

**Blocked by:** None (can start in parallel with `01`–`04`)

**Status:** todo

- [ ] Add a clean `registerModelOverride(archetypeId, builder)` seam in `src/client/Visuals/EnemyVisualConfig.luau` (matching `UnitVisualRegistry.luau`) and wire `BoardVisualController.luau` to prefer registered custom models while falling back cleanly to stylized presets.
- [ ] Create a reusable Blender pipeline script/helper (e.g. `scripts/blender/render_turntable.py`) that builds/cleans a stylized low-poly asset, enforces triangle budgets (`art-direction.md` §5), renders a 4-angle turntable PNG for visual QA, and exports a Roblox-ready `.glb` into `assets/exports/`.
- [ ] Produce and visually verify the first 2 proof-of-concept stylized `.glb` assets: 1 hero map prop (e.g., Coalition Floodlight Tower or Alien Hive Spire) and 1 unit/bug silhouette (`C1_Trooper` or `MOB_Drone`), confirming scale, pivot origin, and triangle budget.
- [ ] Document the exact Roblox Studio `Import 3D` (`Ctrl+M`) + `SurfaceAppearance` + `registerModelOverride` drop-in steps in `assets/README.md`.
- [ ] Run `bash scripts/verify.sh` to ensure Luau seam changes pass all checks green.
