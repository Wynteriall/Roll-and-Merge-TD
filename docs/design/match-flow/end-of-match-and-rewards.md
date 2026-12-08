# End-of-Match Victory, Defeat & Rewards Flow

> **Status:** **Locked** *(Victory/Defeat states, partial-loss reward rules, unified `MatchEndOverlay` layout, and Co-op rematch flow; exact currency tuning finalized during the Lobby Economy numeric balance pass).*

## 1. End States & Outcome Reasons

Every standard 50-wave match ends in one of two terminal outcomes with an explicit cause shown on screen:

- **Victory (`Won`):**
  - **`VictoryWave50`:** All Wave 50 enemies (and the Wave 50 Chapter Boss once implemented) are defeated.
- **Defeat (`Lost`):**
  - **`OverflowCountdown`:** Alive enemies remained at or above the Mob Cap (`60`) until the `10s` Overflow Countdown expired.
  - **`BossTimer`:** A Wave 10/20/30/40/50 Chapter Boss timer expired before the boss was defeated.

## 2. Partial-Loss & Victory Reward Rules

Players should always feel rewarded for a meaningful run without enabling instant-lose farming:

- **Anti-Suicide Threshold:** Defeat before clearing **Wave 5** (`wave < 5`) grants **zero** match rewards and displays a friendly prompt (*"Clear Wave 5+ to earn match rewards"*).
- **Wave-Scaled Payouts + Milestone Bumps:**
  - Base rewards scale linearly with the **highest wave reached** (`Wave 5–50`).
  - Reaching Chapter milestones (**Waves `10 / 20 / 30 / 40`**) grants stepped milestone bonus bumps.
  - Achieving **Wave 50 Victory** adds a full Clear Bonus on top of all 4 milestones.
- **Reward Currencies Shown:**
  - **Lobby Gold** *(primary meta currency for Utility Charms & unit upgrades)*
  - **Scrolls** *(unit recruitment & Defender leveling)*
  - **Charm Dust** *(Core & Champion Charm pulls)*
  - **Profile / Class XP**
  - **2x Rewards Multiplier:** Displays a `2x REWARDS` badge and doubles standard match payouts when a weekday 2x Ticket, Weekend Free 2x, Roblox Premium, or Coalition Pass is active (per [Retention & Benefits](../lobby-and-liveops/retention-and-benefits.md)).
  - **Gems Guardrail:** Standard match repeats do **not** drop raw Gems; Gems remain reserved for First-Clear milestones, Quests, and Mothership Breach.

## 3. Unified `MatchEndOverlay` Layout

Replaces the prototype defeat-only screen with a single mobile-first card (`MatchEndOverlay`):

1. **Header & Reason:** Color-coded Victory/Defeat banner with exact end reason (`Wave 50 Cleared!`, `Mob Cap Overflow Expired`, `Chapter Boss Timer Expired`).
2. **Run Summary:** Final Wave (`W12 / 50`) and Match Duration (`MM:SS`).
3. **Two Tabs:**
   - **`Rewards` (Default):** Itemized Lobby Gold, Scrolls, Charm Dust, and Profile XP cards (+ `2x` badge when active).
   - **`Match Report`:** Multi-role Combat Telemetry summary (Damage/DPS, Boss/Shield impact, Debuff/Support uptime, Economy generated; per [Codex, Sandbox & Telemetry](../core/codex-sandbox-and-telemetry.md)). Displays a clean board summary stub until full Combat Telemetry ships in `P2`.
4. **Action Footer (`>= 48px` touch targets):**
   - **`PLAY AGAIN`:** Immediately starts a fresh match in Solo mode.
   - **`RETURN TO HQ`:** Exits back to the Sky-Carrier HQ lobby (shown as disabled *"HQ Coming Soon"* until the 3D Lobby sub-place ships).

## 4. Multiplayer Co-op Rematch Flow

- **`PLAY AGAIN`:** Opens a non-blocking **Squad Rematch Vote** (`1/2 Ready`, `2/2 Ready`) so teammates who clicked well can requeue together seamlessly.
- **`RETURN TO HQ`:** Immediately returns the individual player to Sky-Carrier HQ without waiting on teammates.

## Cross-References

- **Wave & Loss Rules:** [Wave Structure & Difficulty Scaling](./wave-structure.md)
- **Combat Telemetry (`Match Report`):** [Codex, Sandbox & Telemetry](../core/codex-sandbox-and-telemetry.md)
- **2x Rewards & Active-Play Ratio:** [QoL Benefits, Tactical AFK Patrol & Quests](../lobby-and-liveops/retention-and-benefits.md)
