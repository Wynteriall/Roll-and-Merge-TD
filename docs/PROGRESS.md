# Roll and Merge TD — Game Progress & Gap Tracker

> **Role:** Single top-level dashboard for **what we have**, **what we lack**, and **what to design or build next**.
> **Anti-Drift Rule:** Keep per-unit/enemy/boss grids in [Roster Coverage](./design/content/roster-coverage.md) and deep unresolved debates in [Open Decisions](./design/open-decisions.md). This page tracks roll-up status, missing pillars, code-vs-design drift, and raw ideas.
> **Core Game Rule (Locked):** **Zero Guesswork & Try-Everything Accessibility** — every term, debuff, enemy/boss mechanic, and formula must be clearly explained in-game (**Field Manual** + tap-to-explain keywords), every unit (owned or locked) must support **Quick Skill Preview** + unrestricted **Testing Sandbox** access, and live/post-match **Combat Telemetry** (`Battle Stats` / `Match Report`) must show multi-role impact ([Codex, Sandbox & Telemetry](./design/core/codex-sandbox-and-telemetry.md)).
> **Active Ticket Tracks:** [Core Vertical Slice (`06`–`10`)](../.scratch/core-vertical-slice/README.md) · [Content & Modes (`01`–`07`)](../.scratch/content-and-modes/README.md) · [Studio lobby migration (`01`–`06`)](../.scratch/lobby-studio-migration/spec.md) · [Architecture Deepening (`04`–`06`)](../.scratch/architecture-deepening/README.md) · [Arena Art & Layouts (`01`–`05`)](../.scratch/arena-art-and-layouts/README.md)
> **Last Audited:** `2026-12-13`

## Legend

- **Target Phases:**
  - `P1 · Core Match` — Playable 50-wave match loop with real Defenders, economy, damage model, Boss Chapters, and Avatar/Classes.
  - `P2 · Vertical Slice` — End-to-end playable loop: Sky-Carrier Lobby ↔ 2P Co-op/Solo Match ↔ Rewards + Save Data + FTUE + Core Audio/VFX.
  - `P3 · Soft Launch` — Full launch roster & meta: 8 Champions, Charms, Mothership Breach, Quests, AFK Patrol, Shop/Benefits, Settings/Perf polish.
  - `P4 · Live-Ops` — Post-launch scale: 4P Co-op, PvP Sparring, Clans, Weekly Events, Live Spectating, Battlepass seasons.
- **3-Track Status Badges:**
  - `Design:` `Missing` · `Draft` · `Partial` · `Locked`
  - `Code:` `None` · `Scaffold` · `Prototype` · `Built` · `Polished`
  - `Assets:` `None` · `Placeholder` · `Partial` · `Final`

---

## 9-Pillar Snapshot

- **1. Core Match Loop & Board** (`P1`)
  `Design: Locked · Code: Built · Assets: Placeholder`
  Locked solo match loop runs end-to-end in `src/`: `Dice`/`Champion` naming, `20`-unit board cap, `10s` Overflow Countdown, 5 Boss Chapters (`BossTimer` loss + Post-Boss Draft), escalating Bounties, static In-Match Missions, and Wave-50 Victory; 2P Co-op match state and Combat Telemetry remain (`Tickets 06–10`).

- **2. Units, Enemies & Bosses** (`P1–P3`)
  `Design: Draft (Core Complete) · Code: Prototype · Assets: Placeholder`
  `24/24` Defenders, `8/8` Core Enemies, `4/4` Mini-Bosses, and `4/4` Chapter Bosses drafted (plus `6` extensible Modular Modifiers); `6/6` Commons wired in `UnitCatalog.luau` with 3-damage-type Shields, all 6 debuffs, 5 attack shapes, Energy/Tech Skills, independent stack procs, cached auras, and 4 Chapter Boss archetype fixtures + Mini-Bosses; Champions at `8/8` Pass 1 concepts (ready for Pass 2); Rare/Epic/Legendary/Champion rosters still uncoded.

- **3. Avatar & Classes** (`P1–P2`)
  `Design: Draft · Code: Prototype · Assets: None`
  Active Player Avatar (`6x3` off-track grid move/drag, Tile Captain passive auras) and 3 starter classes (`Tactician`, `Breaker`, `Broker`) with Track Disruptor Active Skills (`AvatarClassLogic.luau`) are shipped in solo matches; Commander rework, Mastery tracks, and tuning remain open.

- **4. Modes & Multiplayer** (`P2–P4`)
  `Design: Partial · Code: Prototype · Assets: None`
  2P/4P Customizable Co-op (stacking `+25%`/friend bonus + difficulty modifiers) and Mothership Breach (`20–30`-wave fixed progression Chapters) core split locked; 4P layout, Boss Rush, PvP, and Spectating remain drafts; code is solo-only.

- **5. 3D Lobby & Social / Live-Ops** (`P2–P4`)
  `Design: Partial · Code: Built (HQ) · Assets: Placeholder`
  Sky-Carrier HQ 3D deck, skybox, station interactions, mobile shortcut bar, and solo Lobby ↔ Match launch loop (`LobbyWorldBuilder`, `LobbyService`, `SessionService`) are **Built**; QoL Benefits / Permanent Gem Pass / Tactical Sandbox AFK Patrol are **Locked** (uncoded); Clans and Weekly Events remain Draft.
  - **Studio migration (2026-12-17)** [Saved lobby protection](../.scratch/lobby-studio-migration/issues/01-protect-saved-lobbies.md), the [editable HQ pilot](../.scratch/lobby-studio-migration/issues/02-make-hq-editable.md), [interaction anchor binding](../.scratch/lobby-studio-migration/issues/03-make-interactions-follow-edits.md), [Git HQ rebuild & audit](../.scratch/lobby-studio-migration/issues/04-rebuild-hq-from-git.md), and [editable sky](../.scratch/lobby-studio-migration/issues/05-make-the-sky-editable.md) are complete. [Ticket 06](../.scratch/lobby-studio-migration/issues/06-switch-to-the-saved-lobby.md) is unblocked and next to switch the default.
  - **Lobby art** Preserve the [floor study](./design/lobby-and-liveops/lobby-and-spectating.md#lobby-floor-study-and-handoff-2026-12-14) and first twilight pass during conversion. Begin the [larger carrier and new twilight artwork](./design/lobby-and-liveops/lobby-and-spectating.md#carrier-redesign) after the saved lobby passes the release and recovery checks.

- **6. Out-of-Match Meta & Economy** (`P3`)
  `Design: Partial · Code: None · Assets: None`
  3-Sheet Charms architecture is **Locked** (tuning open); unified Lobby Economy, Unit Recruitment rates, and Monetization/Shop are Missing.

- **7. Onboarding, UX, Codex & Sandbox** (`P2–P3`)
  `Design: Partial · Code: Prototype · Assets: Placeholder`
  **Field Manual (Codex), Quick Skill Preview, Testing Sandbox, Combat Telemetry, End-of-Match Rewards (`MatchEndOverlay`), and 4-Tab Settings & Accessibility (`SettingsModal`) are Locked**; Match HUD + Victory/Defeat + Boss Warning/Draft + Bounty/Mission HUD + live Settings/Perf Mode are built in Vide. FTUE onboarding flow and Codex/Sandbox UI (`Tickets 06–08`) remain.

- **8. Visuals, Audio & Juice** (`P2–P3`)
  `Design: Missing · Code: Placeholder · Assets: None`
  `assets/` is empty (`.gitkeep` only). No 3D unit/bug art spec, animation plan, combat VFX/telegraph spec, SFX/Music list, or UI icon style guide yet.

- **9. Live-Game Tech, Save Data & Release Ops** (`P1–P3`)
  `Design: Partial · Code: Built · Assets: N/A`
  Strong devkit + persistence foundation (`PlayerProfile` v1 schema/migrations, `ProfileService`, `DataService` Dev/Live separation, per-device `PlayerSettings` sync, `MatchRewards` server crediting, `SessionService` Lobby ↔ Match transitions, `PerfMonitor`, `WorldAuditCore`, `16` test suites / `80` unit tests, portable `.agents/skills/`, cross-platform verify & release scripts); Sub-place Matchmaking, Robux/Compliance rules, and Telemetry are still Missing.

---

## Top Gap Radar (What We Lack Most)

### 1. Biggest Unstarted Blind Spots (No Design Doc Yet)
- **FTUE / First-Time Player Onboarding** (`P2`) — How a brand-new Roblox player learns Dice vs. Match Gold, 3-stacking, Peel-Rerolling, Avatar dragging, and Boss counters in their first 3 minutes.
- **Audio, VFX & Combat Feedback Spec** (`P2`) — Hit feedback, merge juice, Boss telegraph warnings, and full audio/art asset list (zero assets exist yet).
- **Lobby Economy & Monetization / Roblox Compliance** (`P3`) — Shop, Battlepass, Cosmetics, Gamepasses, exact Scroll/Gold/Gem sinks, and Roblox Paid Random Items (loot-box odds/regional rules) compliance.
- **Matchmaking & Sub-Place Server Architecture** (`P2`) — Lobby vs. Match sub-place topology (`TeleportService`, reconnect tokens, `MessagingService` Server Buffs / Live Spectating).

### 2. Core Gameplay Content Still Undesigned
- **Mothership Breach Chapter Presets & Milestone Unlocks** (`P2`) — Concrete Chapter 1–10+ presets, Gem/unlock curve, and Profile Level milestone table using the locked 3-Layer Modular Enemy Engine.
- **Champions (`0/8` sheets · `8/8` Pass 1 concepts)** (`P3`) — Pass 1 concepts locked; ready for Passes 2–5 (factions, gambles, 18-Defender recipes, Signature Charms, unit sheets).
- **Numeric Balance Pass** (`P1`) — Wave 1–50 HP/Shield curve, Defender DPS/Energy numbers, and the 2 simulation watch-items in [Open Decisions](./design/open-decisions.md).

### 3. Prototype Code vs. Design Drift (Tech Debt to Clean Before P1)
- **Partial Roster & Remaining Vertical Slice (`Tickets 06–10`):** Tickets `01–05` shipped (`Physical`/`EMP`/`Elemental` Shields, all 6 debuffs, Energy/Tech Skills, 5 attack shapes, independent stack procs, 5 Boss Chapters + Mini-Boss pulls + Post-Boss Draft, Bounties/Missions, Active Avatar + 3 starter Classes); still missing Rare/Epic/Legendary Defenders (`18` remaining), real Champion recipes, Combat Telemetry, Field Manual, Testing Sandbox, and 2P Co-op (`Tickets 06–10`).

---

## Pillar 1 — Core Match Loop & Board

- **Grid, Stacking, Board Cap & Rerolling** · `P1 · Core Match`
  `Design: Locked · Code: Built · Assets: Placeholder`
  Have: `6x3` grid, drag/swap (with Magnetic Snap Assist), 3-stacking, merge, peel-reroll, sell, `20`-unit board cap, `Dice`/`Champion` naming, and 3D Trio vs. SingleCompact Performance visuals in `MatchLogic.luau` + `BoardVisualController.luau`.
  Lack: Independent per-unit procs in stacks and `Expanded Barracks` Charm cap expansion hook.
  Ref: [Board Mechanics](./design/core/board-mechanics.md) · [Vision & Controls](./design/core/vision-and-controls.md)

- **Core Economy (Match Gold vs. Dice)** · `P1 · Core Match`
  `Design: Locked · Code: Built · Assets: Placeholder`
  Have: Passive Dice generator + 4 upgrade tracks (`DiceGenerator`, `SummonOdds`, `BaseDamage`, `HighTierDamage`) working in code with aligned `Dice` terminology.
  Lack: Wave 1 opener tuning and Economy Defenders generating Gold/Dice.
  Ref: [Core Economy](./design/core/economy.md)

- **50-Wave Structure & Loss Conditions** · `P1 · Core Match`
  `Design: Locked · Code: Prototype · Assets: None`
  Have: Wave 1–50 cap + Wave-50 Victory state (`VictoryWave50`), `10s` Mob Cap Overflow Countdown (`OverflowCountdown`) with cancel-below-cap recovery, and match clock in `CombatLogic.luau`; **3-Layer Modular Enemy Engine** (Lean Roster + Scaling Curves + Composable Modifiers) locked and Hard Mode Side Dungeon dropped.
  Lack: Customizable Co-op modifier knobs, Mothership Breach `20–30`-wave accelerated chapter preset, and Boss Rush curve wiring.
  Ref: [Wave Structure](./design/match-flow/wave-structure.md)

- **Telegraphed Boss Chapters & Post-Boss Drafts** · `P1 · Core Match`
  `Design: Locked · Code: Prototype · Assets: None`
  Have: Early Boss announcement, 4 Boss archetypes (`Colossus`, `Blitz`, `Swarm`, `Disruptor`), Mid-Chapter Wave 5 Mini-Boss Enhanced Pull, and Defender-only Post-Boss Draft rules wired with archetype fixtures in code.
  Lack: Wiring drafted Boss/Mini-Boss phase mechanics (`B_Titan`, `B_Raptor`, `B_HiveQueen`, `B_NullWeaver`) and numeric tuning.
  Ref: [Boss Chapters](./design/match-flow/boss-chapters.md)

- **Bounties & In-Match Missions** · `P1 · Core Match`
  `Design: Locked · Code: Prototype · Assets: None`
  Have: Player-spawned escalating Bounty ladder + static In-Match Missions implemented in solo match loop.
  Lack: Final mission catalog and bounty numeric balance pass.
  Ref: [Bounties & Missions](./design/match-flow/bounties-and-missions.md)

---

## Pillar 2 — Units, Enemies & Bosses

- **World, Factions & Damage Model** · `P1 · Core Match`
  `Design: Locked · Code: Prototype · Assets: None`
  Have: Modern tactical vs. alien bugs tone, 4 human factions + `Xeno-Lab`, `Physical / EMP / Elemental` split, HP + Shields, and 6 debuffs (`Wounded`, `Acid`, `Burn`, `Chill/Freeze`, `Stun`, `Root`) running in `CombatLogic.luau`.
  Lack: Full combat engine coverage across Rare/Epic/Legendary/Champion units.
  Ref: [World & Factions](./design/units-and-meta/world-and-factions.md) · [Unit Roster & Damage](./design/units-and-meta/unit-roster-and-damage.md)

- **Launch Defenders (`24 / 24` Drafted · `6 / 24` Wired)** · `P1 · Core Match`
  `Design: Draft · Code: Prototype · Assets: Placeholder`
  Have: All 24 unit sheets (`C1`–`C6`, `R1`–`R6`, `E1`–`E6`, `L1`–`L6`) verified; all `6` Common Launch Defenders (`C1_Trooper`–`C6_Coolant`) wired in `UnitCatalog.luau` + `UnitVisualRegistry.luau` with passives and Tech Skills.
  Lack: Rare/Epic/Legendary (`18`) unit catalog & ability wiring, full numeric balance pass, and production 3D unit models.
  Ref: [Roster Coverage](./design/content/roster-coverage.md)

- **Launch Champions (`0 / 8` Sheets · Pass 1 Complete)** · `P3 · Soft Launch`
  `Design: Draft · Code: Prototype · Assets: None`
  Have: 6+2 Carry/Support split locked, guardrails locked, all `8/8` Pass 1 concepts slotted (`CH1`–`CH8`), placeholder `MythicX` craft in code.
  Lack: Pass 2 (factions + Push-Your-Luck Gambles), Pass 3 (18-Defender recipes), Pass 4–5 (kits, Signature Charms, unit sheets), real code & models.
  Ref: [Open Decisions](./design/open-decisions.md) · [Roster Coverage](./design/content/roster-coverage.md)

- **Enemies, Mini-Bosses & Chapter Bosses (`8 / 8` Core Enemies · `8 / 8` Bosses Drafted)** · `P1 · Core Match`
  `Design: Draft · Code: Prototype · Assets: None`
  Have: `8` modular base enemies (`MOB_Drone`–`MOB_Bounty`), `4` Mini-Bosses (`MB_GoliathBeetle`, `MB_Locust`, `MB_Broodmother`, `MB_Siren`), `4` Chapter Bosses (`B_Titan`, `B_Raptor`, `B_HiveQueen`, `B_NullWeaver`), and `6` extensible Modifier Knobs (`enemy-modifiers.md`); archetype fixtures run in code.
  Lack: Numeric balance pass, wiring concrete enemy/boss sheets & Dual-Trait modifiers in code, and production 3D bug models/VFX.
  Ref: [Roster Coverage](./design/content/roster-coverage.md) · [Enemy Modifiers](./design/match-flow/enemy-modifiers.md)

---

## Pillar 3 — Avatar & Classes

- **Active Player Avatar on the 6x3 Grid** · `P1 · Core Match`
  `Design: Locked · Code: Prototype · Assets: None`
  Have: Snap-to-tile placement/dragging with magnetic snap alongside units (doesn't use tile or 20-unit cap), off-track boundary, Tile Captain passive auras, and shared-track Active Skill rules running in solo matches.
  Lack: Roblox rig animation hooks and Commander tuning pass.
  Ref: [Player Avatar](./design/avatar-and-classes/player-avatar.md)

- **Starter Classes & Commander Progression** · `P2 · Vertical Slice`
  `Design: Draft · Code: Prototype · Assets: None`
  Have: 3 starter classes (`Tactician`, `Breaker`, `Broker`) shipped in solo matches (`AvatarClassLogic.luau`) and fixed-in-match / short out-of-match Mastery rule.
  Lack: Commander rework/naming alignment (flagged in `charms.md`), exact Active Skill cooldowns/effects, 5-level Mastery perk forks, and class unlock/select UI.
  Ref: [Classes & Progression](./design/avatar-and-classes/classes.md)

---

## Pillar 4 — Modes & Multiplayer

- **2-Player & 4-Player Co-op (Customizable Main Grind)** · `P2 · Vertical Slice`
  `Design: Locked (Core) · Code: Prototype · Assets: None`
  Have: Separate economies, shared-track help, Leaver Protection, **Customizable Difficulty/Trait Modifiers** for boosted Gold/Charm/Scroll grind, and **stacking `+25%` per Roblox friend** bonus (`+25%` in 2P, up to `+75%` in 4P); Solo Lobby ↔ Match session launch runs in `SessionService.luau` + `MatchService.luau`.
  Lack: 2P/4P shared-arena server session, teammate board rendering, ping/quick-comm tools, 4P mobile board layout, and modifier picker UI.
  Ref: [Co-op & Solo](./design/multiplayer/coop-and-solo.md) · [Game Modes](./design/multiplayer/game-modes.md)

- **Mothership Breach (Solo Main Progression Campaign)** · `P2–P3 · Progression`
  `Design: Locked (Core) · Code: None · Assets: None`
  Have: Locked as primary solo progression campaign — curated fixed-difficulty **`20–30`-wave** (`5–7` min) Chapters with accelerated economy pacing, big first-time clear Gems/unlocks (paired with Profile Level unlocks), normal replay rewards, First-Clear server announcements, highest-player leaderboard, and Server-Wide Buffs.
  Lack: Concrete Chapter 1–N preset table, server-buff duration/effects, and implementation.
  Ref: [Game Modes](./design/multiplayer/game-modes.md)

- **Boss Rush & PvP Sparring** · `P4 · Live-Ops`
  `Design: Draft · Code: None · Assets: None`
  Have: Boss Rush concept (reusing modular bosses for highest-damage/fastest-clear leaderboards) and PvP Sparring concept (NE PvP Arena pier, MMR + leaderboard).
  Lack: Boss Rush scoring/phase curve, PvP ruleset (endurance vs. sabotage vs. score attack), Charm/level normalization for fair MMR, and code.
  Ref: [Game Modes](./design/multiplayer/game-modes.md)

- **Live Match Spectating** · `P4 · Live-Ops`
  `Design: Draft · Code: None · Assets: None`
  Have: Centerpiece Command Tablet hub concept in Sky-Carrier HQ.
  Lack: Architecture choice (same-server arenas vs. sub-place `TeleportService` + `MessagingService` vs. hybrid) and Spectator HUD/UX spec.
  Ref: [Lobby & Spectating](./design/lobby-and-liveops/lobby-and-spectating.md)

---

## Pillar 5 — 3D Lobby & Social / Live-Ops

- **3D Sky-Carrier HQ & Mothership Skybox** · `P2 · Vertical Slice`
  `Design: Locked · Code: Built · Assets: Placeholder`
  Have: Full locked 3-tier layout (`192×184`), Palette A, 15 color-coded modules, procedural 3D carrier and [permanent starry twilight lobby](./design/lobby-and-liveops/lobby-and-spectating.md) with a cratered moon, layered clouds, floating islands and distant fleets (`LobbyLayoutConfig.luau`, `LobbyWorldBuilder.luau`, `Lobby/*`), station interactions (`LobbyService.luau`, `LobbyInteractionController.luau`), hybrid mobile HUD/shortcut/station/launch UI (`LobbyHud.luau` + stories), and 3 lobby unit test suites.
  Lack: Continuous hull with a distinct bow and stern, warm and cool light on opposing sides, a cloud sea with no visible sun and a larger softly glowing moon. Live Meta/Shop/AFK station wiring and the final Studio `WorldAuditCore` review also remain open.
  Next: [Migrate HQ to Studio](../.scratch/lobby-studio-migration/spec.md). Preserve the layout and interaction IDs while making the ship and backdrop editable before Play. Verify that a clean build reproduces the saved changes.
  Ref: [Lobby & Spectating](./design/lobby-and-liveops/lobby-and-spectating.md) · [Original Lobby Build Spec](../.scratch/lobby-sky-carrier/spec.md)

- **QoL Benefits (2x Speed/Rewards), Tactical AFK Patrol & Quests** · `P3 · Soft Launch`
  `Design: Locked · Code: None · Assets: None`
  Have: Locked free weekends + `3` weekday combined 2x tickets, Co-op opt-in 2x Speed vote (`1x` PvP), Roblox Premium + Permanent Gems-only Coalition Pass, owned-units `6×3` Tactical Sandbox AFK Patrol with level-grown Rarity Slot Limits (`24h` offline cap; Gold/Scrolls/Dust/XP), richer Quick Patrol (free + Rewarded Video Ad + pass perks, zero Gem buys), and Quick Patrol Event Quests.
  Lack: Profile-Level slot unlock table, Coalition Pass Gem price, Calibration payout curve, concrete Daily/Weekly Quest catalog, and implementation.
  Ref: [Retention & Benefits](./design/lobby-and-liveops/retention-and-benefits.md)

- **Clans, Clan Expeditions & Rotating Weekly Events** · `P4 · Live-Ops`
  `Design: Draft · Code: None · Assets: None`
  Have: *Survivor.io*-inspired Clan Shop, Clan vs. Clan Expeditions, and weekly ticket/chest event cadence + Sky-Carrier SW Clan Hall pad.
  Lack: Clan size/roles, Expedition format/brackets, Clan Shop stock, 3–4 reusable weekly event templates, and cross-server clan persistence.
  Ref: [Clans & Events](./design/lobby-and-liveops/clans-and-events.md)

---

## Pillar 6 — Out-of-Match Meta & Economy

- **3-Sheet Charms System** · `P3 · Soft Launch`
  `Design: Locked · Code: None · Assets: None`
  Have: Utility (10 charms, Lobby Gold Draft-3 + Focus + Surges), Core (6 Rare, 6 Epic, 6 Legendary Signature charms locked), Champion Charms sheet, and 3-slot Wishlist rules locked.
  Lack: Lobby Gold curve, drop/pity/Wishlist percentages, 8 Champion Charm effects, and all code/UI.
  Ref: [Charms](./design/units-and-meta/charms.md)

- **Unit Recruitment, Leveling & Lobby Economy Balance** · `P3 · Soft Launch`
  `Design: Partial · Code: None · Assets: None`
  Have: Currency split locked (`Lobby Gold`, `Gems`, `Scrolls`, `Charm Dust`) and Lv 1/6/12 milestone breakpoint structure.
  Lack: Full out-of-match progression math (matches-per-upgrade, Lv 1–12 Scroll/Gold costs, duplicate conversion, active grind vs. AFK/Quest gold ratio, and unit recruitment banner UX).
  Ref: [Open Decisions](./design/open-decisions.md) · [Charms](./design/units-and-meta/charms.md)

- **Shop, Battlepass & Cosmetics Monetization** · `P3 · Soft Launch`
  `Design: Missing · Code: None · Assets: None`
  Have: Physical SE Shop & Battlepass stations placed on Sky-Carrier HQ and anti-P2W guardrail stated.
  Lack: Dedicated monetization doc — Daily Shop rotation, Battlepass free vs. paid track, Cosmetics catalog (Avatar gear, unit skins, board themes, emotes), Gamepass/DevProduct lineup, and Roblox Paid Random Items compliance.

---

## Pillar 7 — Onboarding, UX, Codex & Sandbox

- **Field Manual (Codex) & Tap-to-Explain Keywords** · `P2 · Vertical Slice`
  `Design: Locked · Code: None · Assets: None`
  Have: Locked spec for inline tap-to-explain keyword popovers everywhere + searchable Field Manual (How to Play tutorial, Keywords/Damage/Debuffs table, Enemy & Boss Bestiary, Recipes/Gambles/Odds) driven from shared Luau data.
  Lack: Shared Luau glossary/tooltip registry, Enemy & Boss Bestiary content (depends on Pillar 2 Enemies/Bosses), and Vide popover/Codex UI.
  Ref: [Codex, Sandbox & Telemetry](./design/core/codex-sandbox-and-telemetry.md) · [Glossary](../GLOSSARY.md)

- **Quick Unit Skill Preview & Testing Sandbox** · `P2 · Vertical Slice`
  `Design: Locked · Code: None · Assets: None`
  Have: Locked spec for 2 complementary tools inside `Units` + HUD (preserving locked 15-module Sky-Carrier HQ): (1) Live 3D mini-stage Quick Preview on every owned/locked unit card with `Lv 1/6/12` + Charm toggles, and (2) Full `6×3` Strategy Sandbox with locked units, arbitrary levels/stacks/Charms/Classes, custom dummies, and real Wave `10–50` / Chapter Boss presets (zero rewards).
  Lack: Live 3D preview `ViewportFrame` component, private Sandbox arena controller/service, and Boss/dummy spawner UI.
  Ref: [Codex, Sandbox & Telemetry](./design/core/codex-sandbox-and-telemetry.md)

- **Combat Telemetry (`Battle Stats` & `Match Report`)** · `P2 · Vertical Slice`
  `Design: Locked · Code: None · Assets: None`
  Have: Locked spec for multi-role metrics (Damage/DPS, Boss & Shield Dmg, Debuff/Control/Aura uptime, Gold/Dice earned) in both Live Matches & Sandbox, with `Current Wave / Current Boss / Full Match` + Co-op filters and `O(1)` server-side aggregation.
  Lack: Telemetry accumulators in `CombatLogic`/`MatchService`, throttled Blink payload, collapsible `Battle Stats` drawer, and end-of-match `Match Report` UI.
  Ref: [Codex, Sandbox & Telemetry](./design/core/codex-sandbox-and-telemetry.md)

- **Match HUD & Mobile Controls** · `P1 · Core Match`
  `Design: Partial · Code: Prototype · Assets: Placeholder`
  Have: Vide 0.4.1 HUD (`TopStatusBar`, `BottomControlsBar`, `SelectedTileBar`, `UpgradesPanel`, `MatchEndOverlay`, `SettingsModal`) + UI Labs stories + tap-drag grid input with Magnetic Snap Assist, Overflow Countdown banner, Board Unit Cap counter, and Safe-Sell / Legendary Peel confirmation guards.
  Lack: Boss announcement banner, Post-Boss Draft picker modal, Bounty/Mission tracker, Avatar skill button, Champion recipe helper/quick-craft badge, detailed Unit stat inspector with keyword tooltips, and `Battle Stats` drawer toggle.
  Ref: [Client UI Context](../src/client/UI/CONTEXT.md)

- **FTUE / New-Player Tutorial** · `P2 · Vertical Slice`
  `Design: Missing · Code: None · Assets: None`
  Have: Codex/Guide will serve as an always-available on-demand tutorial.
  Lack: Guided Wave 1–5 first-run onboarding (tap Summon → 3-stack Merge → Peel-Reroll → drag Avatar → spend Match Gold on Dice Gen) + first Lobby tour.

- **End-of-Match Victory / Defeat & Rewards Flow** · `P2 · Vertical Slice`
  `Design: Locked · Code: Built · Assets: Placeholder`
  Have: Locked end-of-match rules & pure `MatchRewards.luau` calculator (`Wave 5+` anti-suicide threshold, `10/20/30/40` milestones, Wave-50 Victory bonus, `2x` multiplier) + automatic server crediting into `ProfileStore` (`MatchService` → `ProfileService`) + unified `MatchEndOverlay.luau` (`Rewards` & `Match Report` stub tabs, Play Again / Return to HQ) + UI story + unit tests.
  Lack: Full P2 Combat Telemetry inside `Match Report`, Co-op squad rematch vote UI, and live Sky-Carrier HQ teleport.
  Ref: [End-of-Match & Rewards](./design/match-flow/end-of-match-and-rewards.md)

- **Settings, Accessibility & Performance Mode** · `P3 · Soft Launch`
  `Design: Locked · Code: Built · Assets: Placeholder`
  Have: Locked 4-tab customization spec + pure `PlayerSettings.luau` schema/sanitization/palettes/presets/per-device buckets + `SettingsController.luau` (auto device-bucket detection, server hydration, debounced Blink persistence) + interactive `SettingsModal.luau` + live wiring for HUD Scale, Colorblind Palettes, Shape Badges, High-Contrast Text/Grid, Text Size Boost, 3D Trio vs. SingleCompact stacks, Enemy HP Bars, Range Ring, VFX Density, Global Shadows, FPS/Ping overlay, Visual Audio Cues, Magnetic Drag Snap, and Safe-Sell / Legendary Peel guards + UI story + unit tests.
  Lack: Live audio/haptics playback hooks once SFX/music assets land.
  Ref: [Settings & Accessibility](./design/core/settings-and-accessibility.md)

---

## Pillar 8 — Visuals, Audio & Juice

- **3D Models & Animations (Units, Bugs, Bosses, Arena)** · `P2 · Vertical Slice`
  `Design: Missing · Code: Placeholder · Assets: None`
  Have: Color-coded primitive blocks in `BoardVisualController.luau` (with 3D Trio vs. SingleCompact toggle) and blocky Roblox art direction in `world-and-factions.md` + `lobby-and-spectating.md`.
  Lack: Modular blocky character/bug pipeline, rig/animation budget (idle, attack, Tech Skill, walk, death), Boss scale/silhouette standards, and Arena environment theme.

- **Combat VFX, Telegraphs & Game Feel ("Juice")** · `P2 · Vertical Slice`
  `Design: Missing · Code: Prototype · Assets: None`
  Have: Pooled shot beams in `BoardVisualController.luau` with `Full / Reduced / Minimal` Combat VFX density culling.
  Lack: Distinct `Physical / EMP / Elemental` attack visuals, 6 debuff VFX overlays, 3-stack Merge / Champion summon fanfare, Boss Disruptor/Blitz/Colossus telegraphs, and hitstop/popups.

- **Audio (SFX, UI Feedback & Music)** · `P2 · Vertical Slice`
  `Design: Missing · Code: None · Assets: None`
  Have: Empty `assets/audio/.gitkeep` and 5-channel volume/mute mixing helpers in `PlayerSettings.luau`.
  Lack: Sound direction & priority asset list (summon roll, 3-stack merge chime, Legendary/Champion stinger, peel-reroll, upgrade click, weapon/element hits, Boss alarm, Lobby vs. Combat vs. Boss music loops).

- **UI Art, Icons & Branding** · `P3 · Soft Launch`
  `Design: Missing · Code: Prototype · Assets: None`
  Have: `Theme.luau` tokens and clean Vide layout; empty `assets/ui/.gitkeep`.
  Lack: Unit portraits, faction emblems, damage-type & debuff icons, currency icons (`Match Gold`, `Dice`, `Lobby Gold`, `Gems`, `Scrolls`, `Charm Dust`), and Roblox game thumbnail/icon art.

---

## Pillar 9 — Live-Game Tech, Save Data & Release Ops

- **Engineering, Perf Audits & CI/Verify Tooling** · `P1 · Core Match`
  `Design: Locked · Code: Built · Assets: N/A`
  Have: `scripts/verify.ps1`, `scripts/verify.sh`, `scripts/build-release.ps1`, `scripts/build-release.sh`, `darklua.release.json`, `PerfMonitor`, `PerfBudget`, `WorldAuditCore`, Blink networking, and offline Lune/frktest unit tests (`16` spec suites, `80` tests).
  Lack: Automated integration tests for multi-player/combat abilities as P1 systems land.
  Ref: [Coding Standards](../CODING_STANDARDS.md) · [Repo Context](../CONTEXT.md)

- **Player Persistence & Save Schema (`DataService` + `ProfileService`)** · `P2 · Vertical Slice`
  `Design: Locked · Code: Built · Assets: N/A`
  Have: Versioned pure-Luau `PlayerProfile.luau` (`schemaVersion = 1`, sequential `migrate()`, Dev/Live store separation `PlayerData_Dev_v1` vs. `PlayerData_v1`, 4 currencies + 2x tickets, Coalition Pass, Units, 3-Sheet Charms + pity/wishlist, Classes, AFK Patrol, per-device `Touch`/`Desktop`/`Gamepad` Settings buckets, FIFO `processedReceipts`), `DataService.luau` migration + `onProfileLoaded` + Studio-only `resetProfile`, `ProfileService.luau` Blink sync, automatic `MatchRewards` crediting, and offline migration/reward/settings unit tests.
  Lack: Lobby UI wiring for Wallet/Units/Charms/AFK Patrol endpoints and live Roblox `ProcessReceipt` handler once Robux products exist.
  Ref: [Save Schema & Persistence](./design/core/save-schema-and-persistence.md) · [PlayerProfile](../src/shared/Modules/PlayerProfile.luau) · [ProfileService](../src/server/Services/ProfileService.luau)

- **Matchmaking, Sub-Place Teleport & Server Architecture** · `P2 · Vertical Slice`
  `Design: Missing · Code: Prototype · Assets: N/A`
  Have: Single-place Sky-Carrier Lobby ↔ Solo Match session transitions in `SessionService.luau`.
  Lack: Lobby place vs. Match sub-place topology (`TeleportService` reserved servers, party queue pods, reconnect-to-match token, `MessagingService` for Server Buffs/Leaderboards/Spectating).

- **Security, Anti-Cheat, Telemetry & QA Launch Gate** · `P3 · Soft Launch`
  `Design: Missing · Code: Scaffold · Assets: N/A`
  Have: Server-authoritative match state and Blink RPC validation in `MatchService.luau`; `qa_tour.luau` perf script.
  Lack: Rate-limiting & receipt validation (Robux purchases via `ProcessReceipt` idempotency), gameplay telemetry (wave drop-off, unit pick/win rates, FTUE funnel), and Roblox PolicyService compliance checks.

---

## Idea Inbox & Discussion Queue

Use this section to park raw ideas, debate missing pillars, or propose new features before creating dedicated design docs or tickets.

### Ready to Discuss Next (Suggested Picks)
- **Idea / Gap 1:** **Enemies & Bosses (`P1` Blocker)** — 6 Enemy Specializations locked; draft Chapter 1–4 Enemies, Mini-Bosses, and Bosses so Wave 1–50 can be balanced and coded.
- **Idea / Gap 2:** **FTUE Onboarding (`P2` Retention Core)** — Define what happens in a brand-new player's first 3 minutes (guided Wave 1–5 prompts + first Sky-Carrier HQ tour).
- **Idea / Gap 3:** **Audio / VFX / Visual Juice & Art Direction (`P2` Identity)** — Define minimum viable "feel" (merge/summon feedback, Boss alarms, unit/bug visual pipeline) so the game looks and feels alive on mobile.
- **Idea / Gap 4:** **Lobby Economy, Shop & Monetization (`P3` Sustainability)** — Unify Match Rewards → Lobby Gold / Scrolls / Dust / Gems → Shop / Battlepass / Cosmetics while staying F2P-friendly and Roblox-policy compliant.

### Raw Ideas Parking Lot
*(Add any new mechanic, mode, social feature, or twist here as a 2-line bullet: **Idea Name** (`Target Phase`) — 1-line pitch + what problem it solves.)*
- *(Empty — ready for your ideas!)*
