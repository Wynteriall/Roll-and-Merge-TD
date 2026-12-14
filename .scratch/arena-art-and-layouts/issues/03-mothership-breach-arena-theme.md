# 03: Mothership Breach Arena Theme (`Biomechanical Hive Deck`)

**What to build:** Implement the stylized **Biomechanical Hive Deck** arena builder for solo Mothership Breach (`SoloSingleGrid`), replacing the Sky-Carrier combat deck with an alien ship interior where the player's human coalition `6×3` drop-pad is bolted onto the enemy deck as an assault beachhead (per `docs/design/visuals/art-direction.md`).

**Blocked by:** `01`, `02`

**Status:** todo

- [ ] Build the single centered human coalition `6×3` drop-platform (`Metal` / `DiamondPlate` steel frame, glowing `#48D8FF` active grid, heavy steel anchor clamps & yellow-black hazard trim bolted into the alien deck, preserving `ActiveGridTile` tags and `CanQuery = true` raycast contract).
- [ ] Build the dark obsidian-chitin oval enemy loop (`#191624`) with pulsing violet-magenta bioluminescent veins (`#A855F7` / `#C084FC`), directional flow accents, and ribbed spine-metal outer/inner curbs.
- [ ] Build 4 corner biomechanical violet-crystal hive spires (`PointLight` with short range, shadowless), glowing purple spore abyss planes below the platform, and curved dark mothership ribs + glowing hive spawn gate framing the northern backdrop.
- [ ] Apply high-contrast cyan-vs-violet Mothership lighting preset (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`) tracked in `matchTrove` so `exitMatch()` cleanly restores Sky-Carrier twilight lighting.
- [ ] Keep all decorative parts `Anchored = true`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` with zero per-frame allocations; tune tactical camera framing for the tightened single `6×3` layout across desktop and mobile portrait viewports; `bash scripts/verify.sh` passes green.
