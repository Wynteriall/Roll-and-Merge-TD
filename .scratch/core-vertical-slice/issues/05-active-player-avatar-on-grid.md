# 05: Active Player Avatar & Starter Class Skills on the 6x3 Grid

**What to build:** Bring the player's **Active Avatar** onto the `6×3` arena grid using the persisted `selectedClassId` (`Tactician`, `Breaker`, or `Broker`): snap-to-tile positioning alongside placed units (without consuming tile slots or the 20-unit board cap), off-track movement boundary, passive **Tile Captain** aura on the occupied tile, and a HUD **Track Disruptor** Active Skill button on cooldown.

**Blocked by:** 02 (Unit Energy, Tech Skills, Attack Shapes & Independent Stack Procs)

**Status:** ready-for-agent

- [ ] Each player's Active Avatar occupies any of the 18 grid tiles alongside existing Defender/Champion stacks without blocking summons, merges, swaps, or counting toward the `20`-unit board cap, and cannot step onto the enemy track.
- [ ] Mobile drag/tap controls let players reposition their Avatar smoothly between tiles (honoring `PlayerSettings.dragSnapAssist`), replicated cleanly through Blink.
- [ ] Standing on a tile applies the active class's **Tile Captain** passive aura to units on that tile (`Tactician` range/control proc boost, `Breaker` Boss/Mini-Boss bonus damage, `Broker` attack/proc speed boost) and updates immediately when the Avatar moves.
- [ ] Tapping the mobile HUD **Active Skill** button triggers the class's **Track Disruptor** ability on the shared track (knockback/push for `Tactician`, Wounded/Shield crack for `Breaker`, bounty Gold/Dice zone for `Broker`) with server-authoritative cooldown enforcement.
- [ ] Offline Lune unit tests verify Avatar tile snapping, cap exclusion, Tile Captain aura movement updates, and Active Skill cooldown/effect math; `bash scripts/verify.sh` passes green.
