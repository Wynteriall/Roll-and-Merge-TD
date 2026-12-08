# Core Match & Vertical Slice — Implementation Tickets

Tracer-bullet vertical slices for the remaining **locked** `P1 · Core Match` and `P2 · Vertical Slice` systems (following merged PR #2 `PlayerProfile` save schema + `DataService`/`ProfileService` persistence).

> **Companion Track:** 3D Sky-Carrier HQ Lobby tickets (`01`–`09`) already live in [`.scratch/lobby-sky-carrier/issues/`](../lobby-sky-carrier/issues/).

## Dependency Frontier (Start Immediately)

- **`01`** — Damage Types (`Physical / EMP / Elemental`), Shields & 6 Debuffs *(unblocks `02`, `03`, `04`, `07`)*
- **`09`** — 2x Rewards Eligibility, Wallet/Class RPCs & Studio Persistence Smoke *(unblocks `10`)*
- **Lobby `01`** — [`lobby-sky-carrier/issues/01-layout-manifest-and-tests.md`](../lobby-sky-carrier/issues/01-layout-manifest-and-tests.md)

## Full Ticket Map

1. **`01`** — Damage Types, Shields & 6 Core Debuffs *(Blocked by: None)*
2. **`02`** — Unit Energy, Tech Skills, Attack Shapes & Stack Procs *(Blocked by: `01`)*
3. **`03`** — Boss Chapters, Mini-Boss Pulls & Post-Boss Draft *(Blocked by: `01`)*
4. **`04`** — Player-Spawned Bounties & Static In-Match Missions *(Blocked by: `01`)*
5. **`05`** — Active Player Avatar & Starter Class Skills on the `6×3` Grid *(Blocked by: `02`)*
6. **`06`** — Combat Telemetry (`Battle Stats` Drawer & Real `Match Report`) *(Blocked by: `01`, `02`)*
7. **`07`** — Field Manual (Codex), Keyword Registry & Tap-to-Explain Popovers *(Blocked by: `01`)*
8. **`08`** — Testing Sandbox (`6×3` Strategy Lab) & Quick Unit Skill Preview *(Blocked by: `02`, `03`, `06`)*
9. **`09`** — 2x Rewards Eligibility, Wallet/Class Persistence RPCs & Studio Smoke Check *(Blocked by: None)*
10. **`10`** — Server Topology Lock & 2-Player Co-op / Solo Match Sessions *(Blocked by: `03`, `05`, `09`)*

## Deferred Until Design Locks

- Real 24 Launch Defenders & 8 Champions numeric balance swap (after Champions Pass 2–5 + numeric balance pass).
- Real Chapter 1–4 Enemies, Mini-Bosses & Bosses entity sheets (Tickets `03` and `08` use archetype fixtures until drafted).
- FTUE first-3-minute tutorial, Shop/Monetization/Roblox Compliance, and 3D Art/VFX/Audio asset production.
