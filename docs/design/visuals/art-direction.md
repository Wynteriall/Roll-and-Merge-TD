# Roll and Merge TD — Visual Art Direction (v1)

> **Role:** Single source of truth for stylized visual consistency across arenas, Sky-Carrier HQ, Defenders, alien bugs, VFX, and future Blender/Cube `.glb` assets.

## 1. Visual Pillar: Stylized Tactical Twilight
- **Theme:** Modern tactical defense coalition aboard high-altitude Sky-Carriers vs. bioluminescent alien insectoids at golden-violet twilight.
- **Silhouette First:** Chunky, readable hard-surface shapes (chamfered armor plates, crisp glowing rims, bold silhouettes) that read cleanly on a `390×844` phone screen at tactical camera distance.
- **Readability Hierarchy:**
  1. **Gameplay Entities (Brightest / Highest Contrast):** Defenders, Alien Bugs, Projectiles, Telegraphs.
  2. **Interactive Board (High Clarity):** Active `6×3` grid framed with crisp cyan emissive trim; Dormant co-op grid muted slate until active.
  3. **Track & Flow (Medium Contrast):** Dark armored oval track with warm amber directional chevrons and outer cyan barrier rails.
  4. **Deck & Atmosphere (Low Frequency):** Slate-navy alloy hull, cantilevered wing struts, corner energy pylons, and twilight cloud sea below.

## 2. Canonical Palette (Matches Sky-Carrier HQ Palette A)
- **Hull Dark Steel:** `#1B2230` (`27, 34, 48`) — recessed undersides, keel, dark curbs
- **Deck Slate Alloy:** `#263042` (`38, 48, 66`) — primary carrier deck & structural armor
- **Armor Trim Mid:** `#3A475E` (`58, 71, 94`) — beveled ribs, pylon struts, blast shields
- **Roadway Slate:** `#222938` (`34, 41, 56`) — enemy oval track surface
- **Tactical Cyan (Friendly / Grid):** `#48D8FF` (`72, 216, 255`) — active grid frame, outer track rail accents, friendly tech glow
- **Beacon Amber (Energy / Hazard):** `#FFB347` (`255, 179, 71`) — corner pylon cores, track directional chevrons, deck hazard stripes
- **Alien Bioluminescence (Hostile):** `#A855F7` / `#C084FC` — Jammer telegraphs, Mothership accent, bug weakspots

## 3. Roblox Material & Lighting Rules
- **Materials:** Prefer `Metal`, `DiamondPlate`, `Concrete`, and selective `Neon` trims over flat `SmoothPlastic` slabs. Never cover large floor surfaces in high-bloom `Neon`.
- **Lighting:** Preserve Sky-Carrier Twilight `Lighting` + `Atmosphere` (`Density ~ 0.24`, warm twilight glare, indigo decay) with controlled `BloomEffect` (`Threshold >= 1.1`, `Intensity <= 0.55`) and subtle match `ColorCorrectionEffect` (`Contrast +0.06`, `Saturation +0.08`) so mobile readability stays sharp.
- **Mobile Perf Guardrails:** Static arena props must set `Anchored = true`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` (except raycastable `ActiveGridTile` parts with `CanQuery = true`).

## 4. Future 3D Asset Budgets (Blender / Studio Cube `.glb`)
- **Common–Epic Defenders:** `800–1,800` tris, `512×512` PBR texture atlas, drop-in via `UnitVisualRegistry.registerModelOverride`.
- **Legendary / Champion Defenders:** `1,800–3,200` tris, `1024×1024` PBR texture.
- **Core Alien Bugs:** `500–1,200` tris (instanced swarms).
- **Mini-Bosses / Chapter Bosses:** `2,500–5,000` tris with distinct emissive weakspot regions.
- **Map Hero Props (Pylons, Turrets, Turntables):** `600–1,500` tris, `CollisionFidelity = Box` or `Hull`.
