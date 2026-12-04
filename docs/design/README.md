# Design: Roll and Merge TD (Roblox Remix)

This directory contains the adapted game design for *Roll and Merge TD* on Roblox, separated by feature and gameplay system.

## Contents

### Core Systems
- [Vision, Layout & Controls](./core/vision-and-controls.md) — Grid layout, camera, mobile-first controls, and core remix goal.
- [Core Economy](./core/economy.md) — Engine (Gold) vs. Action (Lucky Stones) split and Wave 1 opener.
- [Board Mechanics](./core/board-mechanics.md) — 3-stacking, one-at-a-time peel rerolling, 3D visuals, and Performance Mode.

### Avatar & Classes
- [Active Player Avatar](./avatar-and-classes/player-avatar.md) — Grid placement, movement boundaries, dual gameplay role, and design guardrails.
- [Classes & Progression](./avatar-and-classes/classes.md) — Starter class concepts (Tactician, Breaker, Broker) and in-match vs. out-of-match progression rules.

### Match Flow
- [Wave Structure & Difficulty Scaling](./match-flow/wave-structure.md) — 50-wave match length, 10-wave chapter cadence, and Normal/Hard/Hell escalation.
- [Telegraphed Boss Chapters](./match-flow/boss-chapters.md) — Early announcements, boss archetypes (Colossus, Blitz, Swarm, Disruptor), boss drops, and counter guardrails.
- [Bounties & In-Match Missions](./match-flow/bounties-and-missions.md) — Player-spawned escalating bounties and static in-match missions.

### Units & Meta
- [Unit Roster, Damage Model & Breakpoints](./units-and-meta/unit-roster-and-damage.md) — Physical vs. Magic split, 24+8 launch roster, 6+2 Mythic recipes, and low-tier breakpoints.
- [Artifacts](./units-and-meta/artifacts.md) — Permanent account-wide passive Artifact system and balancing notes.

### Content (Troops, Enemies & Bosses)
- [Content Index & Workflow](./content/README.md) — One file per entity, shared templates, theme-free Working IDs.
- [Roster Coverage](./content/roster-coverage.md) — Specializations, Mythic tracker, boss counter coverage, and known gaps.

### Multiplayer
- [Co-op, Solo Mode & Leaver Protection](./multiplayer/coop-and-solo.md) — Matchmaking, disconnect handling, and zero-friction co-op tools.

### Planning
- [Open Decisions](./open-decisions.md) — Unresolved design questions slated for the next session.
