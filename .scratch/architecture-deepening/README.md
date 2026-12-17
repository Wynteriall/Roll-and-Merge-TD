# Architecture Deepening — Implementation Tickets

Deepening and structural-hygiene tickets generated from the `2026-12-11` codebase audit to make `Roll-and-Merge-TD` faster to scale across upcoming Units, Champions, Charms, Testing Sandbox, Combat Telemetry, and 2P Co-op.

> **Companion Tracks:** [Core Vertical Slice (`01`–`10`)](../core-vertical-slice/README.md) · [Sky-Carrier HQ Lobby (`01`–`09`)](../lobby-sky-carrier/spec.md)

## Dependency Frontier (Start Immediately)

- **`01`** — Consolidate Match Orchestration Behind One Deep `MatchSession` Module *(Top Recommendation; unblocks `02`, `03`)*
- **`04`** — Drive Settings Stack From Declarative `SETTINGS_SCHEMA` & Lazy-Mount Modal Tabs *(unblocks `05`)*
- **`06`** — Tighten Server Session/Profile Boot Seam & Remove Dead Stubs *(standalone cleanup)*

*(Note: If your next sprint focuses immediately on expanding the Unit roster before 2P Co-op/Charms, you can start **`02`** directly and snap it behind **`01`** right after.)*

## Full Ticket Map

1. **`01`** — Consolidate Match Orchestration Behind One Deep `MatchSession` Module *(Blocked by: None · Strong)*
2. **`02`** — Decompose `CombatLogic` Into Data-Driven Unit Kits & Focused Internal Modules *(Blocked by: `01` · Strong)*
3. **`03`** — Unify Match Snapshot / View / HUD Pipeline Behind `MatchViewCodec` & Typed Action Sinks *(Blocked by: `01` · Strong)*
4. **`04`** — Drive Settings Stack From Declarative `SETTINGS_SCHEMA` & Lazy-Mount Modal Tabs *(Blocked by: None · Strong)*
5. **`05`** — Split `BoardVisualController` Around a Testable `BoardPresentation` Seam & Narrow Pool Adapters *(Blocked by: `03`, `04` · Worth exploring)*
6. **`06`** — Tighten Server Session/Profile Boot Seam & Remove Dead Stubs *(Blocked by: None · Speculative)*
