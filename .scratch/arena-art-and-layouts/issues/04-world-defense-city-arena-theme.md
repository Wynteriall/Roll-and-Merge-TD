# 04: Co-op World Defense Arena Theme (`Fortified City Outpost`)

**What to build:** Implement the stylized **Fortified City Outpost** arena builder for 2P Co-op World Defense (`CoopSplitLane`), featuring two separate coalition `6×3` steel pads separated by a shared urban asphalt center road, golden-dusk invasion lighting, and the alien Mothership looming overhead (per `docs/design/visuals/art-direction.md`).

**Blocked by:** `01`, `02`

**Status:** todo

- [ ] Build two separate deployed human coalition `6×3` steel pads (local player's active pad with bright `#48D8FF` cyan border + `ActiveGridTile` raycast contract; partner pad across the middle lane with distinct muted/ally tactical trim) separated by the shared center enemy road.
- [ ] Build the cracked urban asphalt roadway (`Concrete`, `#222938`) following `CoopSplitLane`, complete with painted amber directional chevrons (`#FFB347`), low concrete Jersey barriers, sandbag clusters, and glowing cyan outer perimeter holo-rails.
- [ ] Build 4 corner military floodlight / drop-pod beacon towers (`PointLight` warm pools, shadowless) plus stylized low-part perimeter set dressing: fortified city plaza buildings, radar dish, broken highway overpass backdrop, and distant Mothership silhouette in the golden-dusk sky.
- [ ] Apply warm golden-dusk urban invasion lighting preset (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`) tracked in `matchTrove`, cleanly restoring Sky-Carrier twilight lighting on `exitMatch()`.
- [ ] Frame the tactical camera cleanly for both desktop `16:9` and mobile portrait viewports so both `6×3` pads and the middle enemy lane remain readable and tappable; enforce shadowless/non-queryable static prop perf rules; `bash scripts/verify.sh` passes green.
