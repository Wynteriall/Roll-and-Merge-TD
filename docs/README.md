# Roll and Merge TD — Game Design Documentation

This directory organizes the game documentation into three top-level entry points:

- **[Progress & Gap Tracker (`PROGRESS.md`)](./PROGRESS.md)** — Master 9-pillar dashboard tracking Design, Code, and Assets status, missing game pillars, prototype drift, and the Idea Inbox.
- **[Reference (`reference/`)](./reference/README.md)** — Systems analysis of *Lucky Defense* and *Survivor.io*, breaking down core mechanics, clan/event retention loops, and traps to avoid.
- **[Design (`design/`)](./design/README.md)** — The Roblox remix design plan for *Roll and Merge TD*, organized by feature and gameplay system.

## Quick Navigation

### Reference (*Lucky Defense* & *Survivor.io* Systems Analysis)
- **Core Loop**
  - [Tension Engine & Skill Expression](./reference/core-loop/tension-engine.md)
  - [Match Pacing & Co-op Interdependence](./reference/core-loop/pacing-and-coop.md)
  - [Difficulty Escalation & Side Dungeon](./reference/core-loop/difficulty-and-dungeon.md)
- **Units & Progression**
  - [Low-Tier Unit Longevity](./reference/units-and-progression/low-tier-longevity.md)
  - [Troop Upgrades (In-Match vs. Out-of-Match)](./reference/units-and-progression/troop-upgrades.md)
  - [Artifacts](./reference/units-and-progression/artifacts.md)
  - [Push-Your-Luck Gambles](./reference/units-and-progression/push-your-luck-gambles.md)
- **Match Systems**
  - [In-Match Missions](./reference/match-systems/in-match-missions.md)
  - [Post-Boss Draft Choices](./reference/match-systems/post-boss-drafts.md)
- **Meta & Analysis**
  - [Out-of-Match Economy & Social Loop](./reference/meta-and-analysis/out-of-match-economy.md)
  - [Survivor.io: Clans, Weekly Events & Retention Loops](./reference/meta-and-analysis/survivor-io-liveops.md)
  - [Remix Opportunities & Traps to Avoid](./reference/meta-and-analysis/remix-opportunities.md)

### Design (Roblox Remix)
- **Core Systems**
  - [Vision, Layout & Controls](./design/core/vision-and-controls.md)
  - [Core Economy (Engine vs. Action Split)](./design/core/economy.md)
  - [Board Mechanics, Stacking, Rerolling & Visuals](./design/core/board-mechanics.md)
  - [Field Manual (Codex), Testing Sandbox & Combat Telemetry](./design/core/codex-sandbox-and-telemetry.md)
  - [Settings, Accessibility & Performance Mode](./design/core/settings-and-accessibility.md)
  - [Player Save Schema & Persistence](./design/core/save-schema-and-persistence.md)
- **Avatar & Classes**
  - [Active Player Avatar](./design/avatar-and-classes/player-avatar.md)
  - [Classes & Progression](./design/avatar-and-classes/classes.md)
- **Match Flow**
  - [Wave Structure & Difficulty Scaling](./design/match-flow/wave-structure.md)
  - [Telegraphed Boss Chapters](./design/match-flow/boss-chapters.md)
  - [Bounties & In-Match Missions](./design/match-flow/bounties-and-missions.md)
  - [End-of-Match Victory, Defeat & Rewards Flow](./design/match-flow/end-of-match-and-rewards.md)
- **Units & Meta**
  - [World, Tone & Factions](./design/units-and-meta/world-and-factions.md)
  - [Unit Roster, Damage Model & Breakpoints](./design/units-and-meta/unit-roster-and-damage.md)
  - [Charms (Out-of-Match Meta)](./design/units-and-meta/charms.md)
- **Content**
  - [Content Index & Workflow](./design/content/README.md)
  - [Roster Coverage](./design/content/roster-coverage.md)
- **Multiplayer & Modes**
  - [Co-op, Solo Mode & Leaver Protection](./design/multiplayer/coop-and-solo.md)
  - [Game Modes, Story Framing & Leaderboards *(Draft)*](./design/multiplayer/game-modes.md)
- **Lobby & Live-Ops *(Draft Notes)***
  - [Sky-Carrier HQ and live spectating](./design/lobby-and-liveops/lobby-and-spectating.md) · [Hull redesign and twilight concept](./design/lobby-and-liveops/lobby-and-spectating.md#carrier-redesign)
  - [Sky-Carrier HQ Authoring & Git Recovery Guide](./workflows/lobby-hq-authoring.md)
  - [Studio lobby migration plan and six implementation tickets](../.scratch/lobby-studio-migration/spec.md)
  - [Clans & Rotating Weekly Events *(Draft)*](./design/lobby-and-liveops/clans-and-events.md)
  - [QoL Benefits, Tactical AFK Patrol & Quests](./design/lobby-and-liveops/retention-and-benefits.md)
- **Planning**
  - [Progress & Gap Tracker](./PROGRESS.md)
  - [Open Decisions](./design/open-decisions.md)
