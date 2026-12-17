# Roll and Merge TD — Visual Art Direction & Arena Layouts (v2)

> **Role:** Single source of truth for story-driven environments, mode-specific board layouts, materials, lighting, and future Blender/Cube `.glb` budgets.

## 1. Story-Driven 3-Environment Split
- **Sky-Carrier HQ (Lobby).** Players deploy from a Coalition command ship down to Earth (Co-op) or up into the alien Mothership (Solo Breach). The [next carrier art pass](../lobby-and-liveops/lobby-and-spectating.md#carrier-redesign) gives HQ a longer bow, deep continuous hull and prominent stern engines. Keep the ship's crisp Roblox forms against soft, natural clouds. A coral afterglow from the west and cool moonlight from the northeast should both be visible on the hull. Permanent starry twilight belongs to HQ. Each destination keeps its own lighting.
- **Co-op — World Defense (Starter Biome: Fortified City Outpost):** Defending Earth's frontlines from the alien invasion at golden dusk.
- **Mothership Breach — Solo Campaign (Biomechanical Hive Deck):** Assaulting the interior/deck of the alien Mothership by dropping an armored human beachhead platform directly onto the enemy ship.

## 2. Locked Mode-Specific Board Layouts
- **Mothership Breach (Solo):**
  - **One single `6×3` tactical drop-pad** centered inside the alien enemy loop (no dormant second grid).
  - Bolted onto the alien deck with heavy steel anchor clamps and hazard trim so it reads as an assault beachhead.
- **Co-op (2P World Defense):**
  - **Two separate `6×3` tactical pads with an enemy path running through the middle** between Player 1 and Player 2 (allowing both players' Defender ranges and auras to overlap on the shared center lane).
  - *(Code follow-up: split `TrackGeometry.luau` and `ArenaController.luau` into `SoloSingleGrid` vs. `CoopSplitLane` layouts + theme presets.)*

## 3. Arena Visual Themes & Palettes

### Theme A · Co-op Starter: Fortified City Outpost
- **Mood:** Dramatic golden-dusk urban frontline with the alien Mothership looming high in the clouds.
- **Center Pads:** Coalition steel pads (`#263042` / `#3A475E`), bright glowing cyan active `6×3` border (`#48D8FF`), partner `6×3` across the center road.
- **Enemy Track:** Cracked urban asphalt (`Concrete`, `#222938`), painted amber directional chevrons (`#FFB347`), concrete Jersey barriers, sandbags, and glowing cyan outer holo-rails.
- **Perimeter Props:** 4 tactical corner floodlight / drop-pod beacon towers, fortified city plaza buildings, radar dish, broken highway overpass, warm sunset dust haze.

### Theme B · Mothership Breach: Biomechanical Hive Deck
- **Mood:** Hostile dark obsidian-violet alien interior with high-contrast **human cyan vs. alien violet** readability.
- **Center Pad:** Single bolted coalition `6×3` drop-platform (`Metal` / `DiamondPlate`, `#263042`, yellow-black hazard clamp edges, glowing `#48D8FF` grid).
- **Enemy Track:** Dark obsidian-chitin ribbed alien deck (`#191624`) with pulsing violet-magenta bio-veins (`#A855F7` / `#C084FC`) and spine-metal curbs.
- **Perimeter Props:** 4 corner violet-crystal hive spires, abyssal chasm with glowing purple spore mist below, curved biomechanical mothership ribs & spawn tunnel backdrop.

## 4. Readability, Materials & Perf Rules
- **Visual Hierarchy:** (1) Defenders/Bugs/Projectiles/Telegraphs brightest → (2) Active `6×3` cyan pad → (3) Enemy path & flow markers → (4) Low-frequency perimeter backdrop.
- **Materials:** Prefer `Metal`, `DiamondPlate`, `Concrete`, and selective `Neon` rims over flat `SmoothPlastic`. Keep `BloomEffect` controlled (`Threshold >= 1.1`, `Intensity <= 0.55`).
- **Mobile Perf Guardrails:** Static arena props must set `Anchored = true`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` (except raycastable `ActiveGridTile` parts with `CanQuery = true`).

## 5. Future 3D Asset Budgets (Blender / Studio Cube `.glb`)
- **Common–Epic Defenders:** `800–1,800` tris, `512×512` PBR texture atlas, drop-in via `UnitVisualRegistry.registerModelOverride`.
- **Legendary / Champion Defenders:** `1,800–3,200` tris, `1024×1024` PBR texture.
- **Core Alien Bugs:** `500–1,200` tris (instanced swarms).
- **Mini-Bosses / Chapter Bosses:** `2,500–5,000` tris with emissive weakspots.
- **Map Hero Props (Floodlight Towers, Hive Spires, Barriers):** `600–1,500` tris, `CollisionFidelity = Box` or `Hull`.
