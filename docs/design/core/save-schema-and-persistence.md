# Player Save Schema & Persistence Architecture

> **Status:** **Locked & Built** *(Versioned `PlayerProfile` schema, sequential migrations, Dev/Live store separation, per-device settings buckets, MatchRewards server crediting, and Blink sync live in `src/`).*

## 1. DataStore Namespacing & Versioning Policy (Locked)

- **Store Separation:**
  - **Studio / Dev:** `PlayerData_Dev_v1` (backed by `ProfileStore.Mock` by default so Studio playtests stay fast and isolated).
  - **Live Servers:** `PlayerData_v1`.
- **Sequential Migrations (Never Wipe):**
  - Every profile carries an integer `schemaVersion` (`SCHEMA_VERSION = 1`).
  - `PlayerProfile.migrate(raw)` runs sequential version migrators (`v0 -> v1 -> ...`), upgrades legacy `{ Version = 1 }` scaffolds cleanly, sanitizes corrupted or partial sub-fields back to safe defaults without discarding valid sibling data, and preserves higher `schemaVersion` values during staggered Roblox server rollouts.
- **Studio-Only Reset Helper:**
  - `DataService.resetProfile(player)` / `ProfileService.resetProfile(player)` resets a player's session profile to a fresh template and immediately re-syncs the client. Guarded strictly by `if __STUDIO_DEV__ ~= false and RunService:IsStudio() then` so Darklua completely strips the reset path from release `.rbxl` builds.

---

## 2. Starter Profile Kit (Locked)

Every brand-new `schemaVersion = 1` profile starts with clean launch defaults:

- **Wallet:** `lobbyGold = 0`, `gems = 0`, `scrolls = 0`, `charmDust = 0`, `doubleTickets = 3` (weekday 2x Match Tickets).
- **Progression:** `level = 1`, `xp = 0`, `highestWave = 0`, `totalMatches = 0`, `totalWins = 0`, `mothershipBreachDeck = 0`, `firstClearMilestones = {}`.
- **Entitlements:** `coalitionPassOwned = false`.
- **Units:** All Common Defenders in `GameConfig.UNITS_BY_RARITY.Common` unlocked at `{ level = 1, copies = 0 }`. A Studio-only playtest config flag (`PlayerProfile.STUDIO_UNLOCK_ALL_FOR_PLAYTEST`) allows unlocking all rarities in Studio without altering the persisted schema.
- **Classes:** `selectedClassId = "Tactician"` with all 3 starter classes (`Tactician`, `Breaker`, `Broker`) initialized at `{ level = 1, xp = 0, perks = {} }`.
- **3-Sheet Charms:**
  - `utility`: `{ levels = {}, rollCount = 0, focusCharmId = nil, focusProgress = 0 }`
  - `core`: `{ items = {}, legendaryPity = 0, championPity = 0 }`
  - `champion`: `{ items = {}, wishlist = {} }` *(capped to 3 unique Champion IDs)*
- **Tactical Sandbox AFK Patrol:** `{ board = {}, bestCalibrationScore = 0, lastClaimUtc = 0, quickPatrolUsedToday = 0, lastDailyResetUtcDay = 0 }` *(tile indices validated within `1..18`, unique tiles)*.
- **Receipt Ledger (`ProcessReceipt` Idempotency):** `processedReceipts = {}` *(deduplicated FIFO ring capped at `100` receipt IDs)*.

---

## 3. Cross-Device Settings Sync (`Touch` / `Desktop` / `Gamepad`) (Locked)

Because Roblox has no client-side `localStorage`, `profile.settings` stores `PlayerSettings.StoredPlayerSettings` split cleanly into two scopes:

- **Account-Wide (`settings.shared`):** Gameplay HUD info (`damageNumbers`, `enemyHealthBars`, `unitBadges`, `rangeRing`, `gridContrast`, `coopVfx`, `bannerDensity`), all **Accessibility** options (`colorblindMode`, `shapeBadges`, `highContrastText`, `textSize`, `reducedMotion`, `visualAudioCues`), and all **Audio & Controls** options (`master/music/combatSfx/uiSfx/alertSfx` volumes & mutes, `safeSellGuard`, `confirmLegendaryPeel`, `keywordTooltips`, `mobileHaptics`, `defaultDoubleSpeed`, `dragSnapAssist`).
- **Per-Device Buckets (`settings.byDevice[Touch | Desktop | Gamepad]`):** `hudScale`, `performancePreset`, `vfxDensity`, `stackVisuals`, `shadowsAndPostFx`, and `showFpsPing`.
- **Benefit:** Switching between PC (`Quality`, `Standard` HUD) and phone (`BatterySaver`, `Large` HUD) keeps each device's graphics/HUD layout intact while automatically syncing accessibility and audio preferences across devices.

---

## 4. Runtime Wiring & Authority

- **Boot Order (`src/server/init.server.luau`):** `ProfileService` initializes **before** `DataService` so `DataService.configure(...)` registers the store name, template, and migration pipeline prior to `ProfileStore.New(...)`.
- **Match Rewards Crediting (`MatchService` → `ProfileService` → `ProfileController`):** When a match transitions from `Active` to `Won` or `Lost`, `MatchService` calculates `MatchRewards.calculateRewards(...)` once per session (`rewardsCredited` guard), calls `ProfileService.creditMatchRewards(player, rewards)`, updates `totalMatches` / `totalWins` / `highestWave` / wallet / `profileXp` level rollovers, and pushes `ProfileSummary` over Blink to `ProfileController`.
- **Settings Hydration & Save (`SettingsController` ↔ `ProfileService`):** On startup, `SettingsController` resolves the local `DeviceBucket` via `UserInputService`, requests `RequestProfileSync`, hydrates `settingsAtom` from `PlayerSettingsSync` without echoing a save back, and debounces local setting edits (`0.25s`) to `SavePlayerSettings` (server-validated & rate-limited).

## Cross-References

- **Pure Schema & Migrations:** [PlayerProfile.luau](../../../src/shared/Modules/PlayerProfile.luau)
- **Device-Bucket Settings:** [PlayerSettings.luau](../../../src/shared/Modules/PlayerSettings.luau) · [Settings & Accessibility](./settings-and-accessibility.md)
- **End-of-Match Payouts:** [MatchRewards.luau](../../../src/shared/Modules/MatchRewards.luau) · [End-of-Match & Rewards](../match-flow/end-of-match-and-rewards.md)
- **Server Persistence Services:** [DataService.luau](../../../src/server/Devkit/DataService.luau) · [ProfileService.luau](../../../src/server/Services/ProfileService.luau)
