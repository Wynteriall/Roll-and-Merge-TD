# Design: Roll and Merge TD (Roblox Remix)

This directory contains the adapted game design for *Roll and Merge TD* on Roblox, separated by feature and gameplay system.

## Contents

### Core Systems
- [Vision, Layout & Controls](./core/vision-and-controls.md) — Grid layout, camera, mobile-first controls, and core remix goal.
- [Core Economy](./core/economy.md) — Engine (Match Gold) vs. Action (Dice) split and Wave 1 opener.
- [Board Mechanics](./core/board-mechanics.md) — 3-stacking, 20-unit board cap, peel rerolling, selling, 3D visuals, and Performance Mode.

### Avatar & Classes
- [Active Player Avatar](./avatar-and-classes/player-avatar.md) — Grid placement, movement boundaries, dual gameplay role, and design guardrails.
- [Classes & Progression](./avatar-and-classes/classes.md) — Starter class concepts (Tactician, Breaker, Broker) and in-match vs. out-of-match progression rules.

### Match Flow
- [Wave Structure & Difficulty Scaling](./match-flow/wave-structure.md) — 50-wave match length, 10-wave chapter cadence, and Normal/Hard/Hell escalation.
- [Telegraphed Boss Chapters](./match-flow/boss-chapters.md) — Early announcements, boss archetypes (Colossus, Blitz, Swarm, Disruptor), boss drops, and counter guardrails.
- [Bounties & In-Match Missions](./match-flow/bounties-and-missions.md) — Player-spawned escalating bounties and static in-match missions.

### Units & Meta
- [World, Tone & Factions](./units-and-meta/world-and-factions.md) — Modern Roblox vs. alien bugs premise, lore-first unit flow, 4 regular Defender factions (Vanguard, Irregulars, Field Ops, Hazard Corps), and Champion-only Xeno-Lab.
- [Unit Roster, Damage Model & Breakpoints](./units-and-meta/unit-roster-and-damage.md) — Physical vs. Tech split, 24 Defenders + 8 Champions, 6+2 Champion recipes, Champion push-your-luck gambles, and low-tier breakpoints.
- [Charms](./units-and-meta/charms.md) — 3-sheet out-of-match Charm system (Lobby Gold Utility Draft-3; duplicate-upgraded Core & Champion Charms).

### Content (Units, Enemies & Bosses)
- [Content Index & Workflow](./content/README.md) — One file per entity, shared templates, Working IDs, and 3-line Mini-Lore workflow.
- [Roster Coverage](./content/roster-coverage.md) — Specializations, faction & Champion trackers, boss counter coverage, and known gaps.

### Multiplayer
- [Co-op, Solo Mode & Leaver Protection](./multiplayer/coop-and-solo.md) — Matchmaking, disconnect handling, and zero-friction co-op tools.

### Planning
- [Open Decisions](./open-decisions.md) — Unresolved design questions slated for the next session.
