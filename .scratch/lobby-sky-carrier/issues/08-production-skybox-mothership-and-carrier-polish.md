# 08: Production Skybox & Carrier Polish — Mothership, Hover-Thrusters & Cloud Sea

**What to build:** Upgrade the greybox Floating Sky-Carrier exterior, skyline dreadnought, and cloud environment to production blocky-tactical polish—delivering the iconic Thanos-style (*Sanctuary II*) lit **Mothership**, detailed 4-corner underside **hover-thrusters**, clean **glass/cable safety railings** and illuminated stair trims, and the sunset-lit **Cloud Sea** below while staying ultra-lightweight and render-safe on low-end mobile devices.

**Blocked by:** 02 (Walkable Greybox Sky-Carrier, Lighting, Clouds & Mothership Scale Prototype)

**Status:** ready-for-agent

- [ ] Client-local **Mothership** upgrades to crisp faceted obsidian/gunmetal armor plates (`#141620` / `#242838`), swept dual-wing silhouette, dorsal command spire, molten Crimson-Ember (`#FF453A` / `#FF8A3D`) window banks, glowing underside reactor core, and faint breach beam down to the North Breach Pier—within ~30–45 anchored parts (`CastShadow/CanCollide/CanQuery/CanTouch = false`) and `<= 280` studs from Spawn so Roblox Quality 1–3 never clips or streams it out.
- [ ] Sky-Carrier deck hull receives sloped armored undersides, 4 symmetrical corner hover-thruster pods (`#38BDF8` downward neon core rings + subtle plume accents), illuminated Tier 1/2/3 staircase edge trims, twin Arrival Photo Deck framing pylons, and clean safety railings overlooking the clouds.
- [ ] Layered blocky **Cloud Sea** below (`Y = -44` to `-64`) catches warm orange sunset top-light and twilight slate undersides with zero collisions/shadows/queries and gentle low-cost drift (instrumented via `PerfMonitor` if animated).
- [ ] Full exterior + skybox passes `WorldAuditCore` (`0` CSG unions, `<= 5%` decor shadow/query/touch, `PrioritizeLightingQuality = true`, `0` dynamic point-light spam) and `verify.ps1`.
