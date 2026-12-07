# 03: Production Centerpiece — Command Tablet & Shared 3D Signage Kit

**What to build:** Design and construct the production-standard centerpiece **Command Tablet** on the `Y = +4` Center Command Dais—an oversized angled tactical war-desk with a crisp glowing holo display and floating wireframe mini-arena representing live spectating & lobby creation—together with the reusable production-standard part/trim/signage construction kit that every Stage 2 wing uses to stay visually cohesive and audit-clean.

**Blocked by:** 02 (Walkable Greybox Sky-Carrier, Lighting, Clouds & Mothership Scale Prototype)

**Status:** ready-for-agent

- [ ] Reusable production building helpers enforce `SmoothPlastic` + selective `Neon`, zero CSG `UnionOperations`, anchored parts, and automatic decor hygiene (`CastShadow = false`, `CanQuery = false`, `CanTouch = false` on non-collidable visuals).
- [ ] Reusable 3D overhead signage builder produces color-coded architectural sign frames with bounded `SurfaceGui` displays (`MaxDistance <= 60` studs, `PixelsPerStud <= 30`) so every station reads clearly on mobile without failing `WorldAuditCore`.
- [ ] Centerpiece **Command Tablet** replaces its greybox footprint on the `Y = +4` Dais with a polished angled tactical console, glowing `#00E5FF` screen bevel, floating holo mini-arena (oval track + dual 6x3 grid silhouettes), and clean collision bounds.
- [ ] Passes per-module `PerfBudget` audit (`<= 180` parts, `<= 12` semi-transparent parts, `0` CSG unions, `0` unbounded/high-PPS `SurfaceGui`s, `<= 5%` decor shadow/query/touch) via `WorldAuditCore` and `verify.ps1`.
