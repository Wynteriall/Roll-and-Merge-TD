# Arena Art Direction & Mode-Specific Layouts — Implementation Tickets

Tracer-bullet tickets to implement the locked 3-environment story split, mode-specific `6×3` board layouts, stylized Roblox arena themes, and drop-in `.glb` asset seams defined in [`docs/design/visuals/art-direction.md`](../../docs/design/visuals/art-direction.md).

## Dependency Frontier (Start Immediately)

- **`01`** — Mode-Aware `TrackGeometry` (`SoloSingleGrid` vs. `CoopSplitLane`) *(unblocks `02`, `03`, `04`)*
- **`05`** — Enemy Mesh-Override Seam & Headless Blender `.glb` Pipeline *(independent — can run in parallel)*

## Full Ticket Map

1. **`01`** — Mode-Aware `TrackGeometry` (`SoloSingleGrid` vs. `CoopSplitLane`) *(Blocked by: None)*
2. **`02`** — Session Mode → Arena Layout & Theme Routing *(Blocked by: `01`)*
3. **`03`** — Mothership Breach Arena Theme (`Biomechanical Hive Deck`) *(Blocked by: `01`, `02`)*
4. **`04`** — Co-op World Defense Arena Theme (`Fortified City Outpost`) *(Blocked by: `01`, `02`)*
5. **`05`** — Enemy Mesh-Override Seam & Headless Blender `.glb` Pipeline *(Blocked by: None)*

## Reference Docs

- [`docs/design/visuals/art-direction.md`](../../docs/design/visuals/art-direction.md) — Locked story split, palettes, board layouts, lighting rules, and triangle budgets.
- [`src/client/Controllers/ArenaController.luau`](../../src/client/Controllers/ArenaController.luau) — Current arena builder and tactical camera controller.
- [`src/shared/Modules/TrackGeometry.luau`](../../src/shared/Modules/TrackGeometry.luau) — Pure Luau track sampling and `6×3` grid math.
