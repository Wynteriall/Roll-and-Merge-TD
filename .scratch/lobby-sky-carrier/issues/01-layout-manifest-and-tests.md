# 01: Sky-Carrier Layout Manifest & Geometry Validation Tests

**What to build:** A single pure-Luau data manifest defining the locked **Symmetrical 3-Tier Floating Sky-Carrier HQ** (overall footprint, `Y=0 / +4 / +8` tier polygons & staircases, Palette A complementary HQ/Mothership swatches, distinct per-module accent colors, low-end render-safe Mothership/Sun/Moon/Cloud transforms, and all 15 lobby modules) paired with offline Lune unit tests that guarantee layout symmetry, zero module overlaps, Battlepass clearance from Spawn, and low-end Mothership render-distance bounds.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Pure-Luau layout manifest contains zero Roblox runtime dependencies (`game:GetService` / `Instance.new`) so offline Lune tests load it directly.
- [ ] All 15 locked modules (HQ Spawn, Command Tablet, Mothership Breach, 2P Co-op, 4P Co-op, Server Buffs, Leaderboards, PvP Arena, Units, Classes, Charms, AFK Patrol, Shop, Battlepass, Clan Hall) declare stable IDs, display signs, tier elevations, positions, sizes, rotations, and distinct accent colors matching the locked spec.
- [ ] Palette A complementary HQ (`#CBD5E1` / `#06B6D4`) and Mothership (`#141620` / `#FF453A`) colors plus sky/lighting constants are encoded in the manifest.
- [ ] Offline Lune unit tests verify mirror symmetry of the deck silhouette across `X = 0`, zero overlapping footprints among active modules, `>= 60` stud separation between HQ Spawn and Battlepass, and Mothership distance from Spawn `<= 280` studs for low-end mobile safety.
- [ ] New unit test suite is registered in the offline test runner and passes `verify.ps1` cleanly.
