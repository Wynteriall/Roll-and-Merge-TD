# Content, Modular Enemies & Modes — Implementation Tickets

Orchestrator-ready tracer-bullet tickets for locked content & gameplay mode specs (following completed Core Vertical Slice `01–05` and Architecture Deepening `01–03`).

> **Companion Tracks:** [Core Vertical Slice (`06–10` remaining)](../core-vertical-slice/README.md) · [Architecture Deepening (`04–06` remaining)](../architecture-deepening/README.md) · [Sky-Carrier HQ Lobby (`01–09`)](../lobby-sky-carrier/spec.md)

## Dependency Frontier (Start Immediately)

- **`01`** — Remaining `18` Launch Defenders (`R1–R6`, `E1–E6`, `L1–L6`) *(standalone; unblocks `06`)*
- **`02`** — `8` Core Enemies & 3-Layer Modular Enemy Engine *(unblocks `03`, `04`, `05`, `06`)*
- **`07`** — QoL Benefits, Coalition Pass & Tactical Sandbox AFK Patrol *(standalone `P3` meta slice)*

## Full Ticket Map

1. **`01`** — Remaining `18` Launch Defenders (`R1–R6`, `E1–E6`, `L1–L6`) *(Blocked by: None)*
2. **`02`** — `8` Core Enemies & 3-Layer Modular Enemy Engine *(Blocked by: None)*
3. **`03`** — `4` Mini-Bosses & `4` Chapter Bosses (Phase 1 & Phase 2 Mechanics) *(Blocked by: `02`)*
4. **`04`** — Customizable Co-op Modifiers & Stacking Friends Bonus (`+25%`/friend) *(Blocked by: `02`, Core Vertical Slice `09`)*
5. **`05`** — Mothership Breach Solo Campaign Core (`20–30`-Wave Chapters) *(Blocked by: `02`, `03`, Core Vertical Slice `09`)*
6. **`06`** — Headless Lune Wave `1–50` & Breach Balance Simulator *(Blocked by: `01`, `02`, `03`)*
7. **`07`** — QoL Benefits, Gem Coalition Pass & Tactical Sandbox AFK Patrol *(Blocked by: Core Vertical Slice `09`)*

## How to Run With an Orchestrator

Point a fresh session directly at any single ticket path (e.g. `.scratch/content-and-modes/issues/02-modular-enemy-engine-and-core-enemies.md`). Each ticket lists its exact **Design Refs** and **Acceptance Criteria** so the agent can implement, test via `lune run tests/unit/run.luau`, pass `bash scripts/verify.sh`, and push without loading unrelated docs.
