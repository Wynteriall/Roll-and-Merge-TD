# 08: Testing Sandbox (6x3 Strategy Lab) & Quick Unit Skill Preview

**What to build:** Implement the locked **Try Before You Unlock** testing tools: (1) a full private **`6×3` Testing Sandbox** where players freely place any owned or locked unit at arbitrary Level (`1–12`), Stack (`x1–x3`), Class, and upgrade tiers against custom dummies or real Wave/Boss presets with live `Battle Stats` and zero progression rewards; and (2) an in-card live 3D mini-stage **Quick Unit Skill Preview** with `Lv 1/6/12` toggles and 1-tap Sandbox handoff.

**Blocked by:** 02 (Unit Energy, Tech Skills, Attack Shapes & Independent Stack Procs), 03 (Telegraphed Boss Chapters, Mini-Boss Pulls & Post-Boss Draft), 06 (Combat Telemetry)

**Status:** ready-for-agent

- [ ] Entering the **Testing Sandbox** creates an isolated server session with infinite Dice/Match Gold, unrestricted placement of owned and locked units, per-tile Level (`1–12`) and Stack (`x1–x3`) sliders, Class/upgrade toggles, Pause, `1x`/`2x` speed, Clear Board, and Reset Metrics.
- [ ] Sandbox Dummy & Encounter Spawner spawns configurable `Basic`, `Tank`, `Shielded`, `Swarm`, `Disruptor`, or `Infinite-HP Boss` dummies plus real Chapter Boss / Wave `10–50` presets.
- [ ] Hard economy guardrail guarantees Sandbox sessions grant **zero** Lobby Gold, Scrolls, Charm Dust, Profile XP, Quest progress, highest-wave updates, or match stats in `PlayerProfile`.
- [ ] Inspecting any unit card (owned or locked) offers a live 3D mini-stage **Quick Preview** (`Lv 1` / `Lv 6` / `Lv 12` toggles + Basic Attack / Cast Tech Skill triggers) with a 1-tap **"Open in Sandbox"** handoff preserving selected unit/level.
- [ ] Offline Lune unit tests verify Sandbox state controls, zero-reward guardrail enforcement against `PlayerProfile`, and dummy/preset spawning; `bash scripts/verify.sh` passes green.
