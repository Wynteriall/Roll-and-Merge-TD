# Design: Roll and Merge TD (Roblox Remix)

This directory contains the adapted game design for *Roll and Merge TD* on Roblox, separated by feature and gameplay system.

## Contents

### Core Systems
- [Vision, Layout & Controls](./core/vision-and-controls.md) — Grid layout, camera, mobile-first controls, and core remix goal.
- [Core Economy](./core/economy.md) — Engine (Match Gold) vs. Action (Dice) split and Wave 1 opener.
- [Board Mechanics](./core/board-mechanics.md) — 3-stacking, 20-unit board cap, peel rerolling, selling, 3D visuals, and Performance Mode.
- [Field Manual, Testing Sandbox & Combat Telemetry](./core/codex-sandbox-and-telemetry.md) — Zero-guesswork keyword tooltips, searchable Codex/Bestiary, live 3D Unit Skill Preview, full `6×3` Strategy Sandbox, and multi-role `Battle Stats` / `Match Report`.
- [Settings, Accessibility & Performance Mode](./core/settings-and-accessibility.md) — 4-tab player customization (`Display & HUD`, `Accessibility`, `Performance`, `Audio & Controls`), colorblind palettes, presets, and mobile safe-action guards.
- [Player Save Schema & Persistence](./core/save-schema-and-persistence.md) — Versioned `ProfileStore` schema, Dev/Live store separation, sequential migrations, per-device settings buckets, MatchRewards crediting, and receipt idempotency.

### Avatar & Classes
- [Active Player Avatar](./avatar-and-classes/player-avatar.md) — Grid placement, movement boundaries, dual gameplay role, and design guardrails.
- [Classes & Progression](./avatar-and-classes/classes.md) — Starter class concepts (Tactician, Breaker, Broker) and in-match vs. out-of-match progression rules.

### Match Flow
- [Wave Structure & Difficulty Scaling](./match-flow/wave-structure.md) — 50-wave match length, 10-wave chapter cadence, and Normal/Hard/Hell escalation.
- [Telegraphed Boss Chapters](./match-flow/boss-chapters.md) — Early announcements, boss archetypes (Colossus, Blitz, Swarm, Disruptor), boss drops, and counter guardrails.
- [Bounties & In-Match Missions](./match-flow/bounties-and-missions.md) — Player-spawned escalating bounties and static in-match missions.
- [End-of-Match Victory, Defeat & Rewards Flow](./match-flow/end-of-match-and-rewards.md) — Wave-50 Victory, partial-loss wave scaling (`5+` threshold), unified `MatchEndOverlay`, and Co-op rematch voting.

### Units & Meta
- [World, Tone & Factions](./units-and-meta/world-and-factions.md) — Modern Roblox vs. alien bugs premise, lore-first unit flow, 4 regular Defender factions (Vanguard, Syndicate, Field Ops, Catalyst), and Champion-only Xeno-Lab.
- [Unit Roster, Damage Model & Breakpoints](./units-and-meta/unit-roster-and-damage.md) — Physical / EMP / Elemental split, 6 core debuffs, 24 Defenders + 8 Champions, 6+2 Champion recipes, Champion gambles, and breakpoints.
- [Charms](./units-and-meta/charms.md) — 3-sheet out-of-match Charm system (Lobby Gold Utility Draft-3; duplicate-upgraded Core & Champion Charms).

### Content (Units, Enemies & Bosses)
- [Content Index & Workflow](./content/README.md) — One file per entity, shared templates, Working IDs, and 3-line Mini-Lore workflow.
- [Roster Coverage](./content/roster-coverage.md) — Specializations, faction & Champion trackers, boss counter coverage, and known gaps.

### Multiplayer & Modes
- [Co-op, Solo Mode & Leaver Protection](./multiplayer/coop-and-solo.md) — Matchmaking, disconnect handling, and zero-friction co-op tools.
- [Game Modes, Story Framing & Leaderboards *(Draft)*](./multiplayer/game-modes.md) — 2P & 4P Co-op grind, **Mothership Breach** solo counter-invasion + server-wide celebration buffs, and ranked PvP sparring.

### Lobby & Live-Ops
- [3D Lobby — Floating Sky-Carrier HQ & Live Spectating](./lobby-and-liveops/lobby-and-spectating.md) — Locked symmetrical 3-tier Sky-Carrier hub above the clouds, Palette A (Cyan HQ ↔ Ember Mothership), 15 modules, and live spectating notes.
- [Studio migration](./lobby-and-liveops/lobby-and-spectating.md#studio-migration) — Edit HQ and the sky before Play, keep interactions in Luau and reproduce saved changes from Git. [Ticket dependencies](../../.scratch/lobby-studio-migration/spec.md#ticket-map).
- [Clans & Rotating Weekly Events *(Draft)*](./lobby-and-liveops/clans-and-events.md) — *Survivor.io*-inspired Clans, Clan Shop, Clan vs. Clan Expeditions, and weekly ticket/chest events.
- [QoL Benefits, Tactical AFK Patrol & Quests](./lobby-and-liveops/retention-and-benefits.md) — Locked 2x Speed/Rewards rules, Roblox Premium + Permanent Gem-only Coalition Pass, owned-units `6×3` Tactical Sandbox AFK Patrol (`24h` cap + Quick Patrol), and Event Quest integration.

### Planning
- [Open Decisions](./open-decisions.md) — Unresolved design questions slated for upcoming sessions.
