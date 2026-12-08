# 06: Combat Telemetry (Battle Stats Live Drawer & Real Match Report)

**What to build:** Implement server-aggregated multi-role **Combat Telemetry** (`O(1)` per-unit accumulators with zero per-hit network spam) powering both a compact collapsible in-match **`Battle Stats`** drawer (`Current Wave` / `Current Boss` / `Full Match`) and the full **`Match Report`** tab inside the Victory/Defeat overlay (replacing the current board summary stub).

**Blocked by:** 01 (Damage Types, Enemy Shields & 6 Core Debuffs), 02 (Unit Energy, Tech Skills, Attack Shapes & Independent Stack Procs)

**Status:** ready-for-agent

- [ ] Server combat updates maintain `O(1)` per-unit accumulators across four role views: **Damage & DPS** (total damage, DPS, `%` share), **Boss & Shield Impact**, **Support / Debuff / Control Value** (debuff hits/uptime, Energy granted, aura uptime), and **Economy & Utility** (Match Gold/Dice generated, kills, Tech Skill casts).
- [ ] Telemetry supports switching time windows (`Current Wave`, `Current Boss`, `Full Match`, plus manual `Reset` for Sandbox use) and replicates via throttled Blink summaries without regressing server or client frame budgets.
- [ ] Mobile-friendly collapsible **`Battle Stats`** drawer opens cleanly from the match HUD without obscuring `6×3` tile dragging, includes `>= 48x48` tab/filter touch targets, and pairs with a companion UI Story.
- [ ] The `Match Report` tab in the End-of-Match overlay renders the final full-match breakdown across all 4 role views instead of the placeholder stub.
- [ ] Offline Lune unit tests verify accumulator accuracy, `%` share normalization, wave/boss window resets, and wire payload encoding; `bash scripts/verify.sh` passes green.
