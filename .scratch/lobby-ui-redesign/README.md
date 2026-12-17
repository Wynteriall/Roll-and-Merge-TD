# Lobby UI Redesign, Dedicated Buttons & Universal Teleport — Implementation Tickets

Tracer-bullet tickets to fix the root `UIScale` viewport-anchoring bug, reorganize the Sky-Carrier Lobby HUD into mobile-safe corner/edge groups, replace plain box+text buttons with dedicated icon-driven Vide 0.4.1 components + a `$0` icon art pack, and wire universal HUD-to-3D-location teleportation with proximity auto-open, free walk-out, and `X`-dismiss-until-reenter behavior.

## Locked Screen Map (Desktop + Mobile Safe Zones)

- **Top-Left (beside Roblox Chat via `TopbarSafeInsets` / CoreUI inset):**
  - `?` **Guide** (`FieldManualModal`) — toggles in-place, no teleport.
  - `⚙` **Settings** (`SettingsModal`) — toggles in-place, no teleport.
- **Top-Right (clear of CoreUI, reserving horizontal space to the left for future Wallet/Currencies):**
  - `👁` **Spectate** — teleports to `command_tablet` centerpiece.
- **Mid-Left Vertical Stack (above mobile bottom-left thumbstick):**
  - `Units` → `Classes` → `Charms` — each teleports to its West Wing 3D station.
- **Mid-Right Vertical Stack (above mobile bottom-right Jump button):**
  - `Clans` → `Shop` → `Pass` — each teleports to its 3D station.
- **Bottom-Center Play Cluster (mobile safe lane between thumbstick & Jump):**
  - `[2P]` (smaller left) · `[BREACH]` (larger centerpiece CTA) · `[4P]` (smaller right) — mirrors the 3D North Launch Apron and teleports to `coop_2p_pod_1`/`2`, `mothership_breach_main`, or `coop_4p_squad_a`/`b`.

## Locked Universal Teleport & Proximity Circle Rules

- Every destination Lobby UI button teleports the player's avatar to its live 3D pod or station stand-in spot (resolved dynamically from `LobbyService` validated Studio anchors so Studio Edit moves/rotations stay synced).
- Entering any Pod/Launch Pad circle or Station proximity circle automatically opens its UI.
- Movement is never locked while the UI is open; walking out of the circle automatically closes the UI.
- Clicking `X` on the Pod/Launch UI or Station UI closes it and suppresses auto-reopen until the player leaves the circle and re-enters (or taps its HUD teleport button again).
- `?` Guide and `⚙` Settings are global overlays (no 3D station) and toggle in-place without teleporting.

## Dependency Frontier (Start Immediately)

- **`01`** — Fix `UIScale` Full-Screen Viewport Anchoring (Lobby + Match HUD) *(unblocks `03`)*
- **`02`** — Universal Lobby Teleport & Proximity Auto-Open / `X`-Dismiss Flow *(unblocks `03`)*

## Full Ticket Map

1. [`01`](./issues/01-fix-uiscale-viewport-anchoring.md) — Fix `UIScale` Full-Screen Viewport Anchoring (Lobby + Match HUD) *(Blocked by: None)*
2. [`02`](./issues/02-lobby-teleport-and-proximity-auto-open.md) — Universal Lobby Teleport & Proximity Auto-Open / `X`-Dismiss Flow *(Blocked by: None)*
3. [`03`](./issues/03-lobby-hud-corner-layout-and-utility-bar.md) — Mobile-Safe Corner/Edge Lobby HUD Layout, Top-Left Utility Bar & Spectate Button *(Blocked by: `01`, `02`)*
4. [`04`](./issues/04-dedicated-lobby-icon-buttons-and-play-dock.md) — Dedicated Reusable `LobbyIconButton`, `LobbyPlayDock` & `LobbyTopUtilityBar` Components *(Blocked by: `03`)*
5. [`05`](./issues/05-custom-lobby-ui-icons-and-breach-art-pack.md) — Custom `$0` Lobby UI Icon & Breach CTA Art Pack (`asphalt` Sync) *(Blocked by: `04`)*

## Reference Docs

- [`src/client/UI/LobbyHud.luau`](../../src/client/UI/LobbyHud.luau) — Current Lobby HUD root composition.
- [`src/client/UI/MatchHud.luau`](../../src/client/UI/MatchHud.luau) — Current Match HUD root composition.
- [`src/client/Controllers/LobbyHudController.luau`](../../src/client/Controllers/LobbyHudController.luau) — Lobby HUD mount, viewport scale, and controller wiring.
- [`src/client/Controllers/LobbyInteractionController.luau`](../../src/client/Controllers/LobbyInteractionController.luau) — Station prompts, pad overlap polling, and interaction state.
- [`src/server/Services/LobbyService.luau`](../../src/server/Services/LobbyService.luau) — Server-authoritative lobby world & validated Studio anchors.
- [`src/shared/Modules/LobbyInteractionCatalog.luau`](../../src/shared/Modules/LobbyInteractionCatalog.luau) — Pure-Luau pad/station catalog and state reducer.
- [`src/shared/Devkit/Theme.luau`](../../src/shared/Devkit/Theme.luau) — Shared design tokens and `computeViewportScale`.
- [`docs/design/lobby-and-liveops/lobby-and-spectating.md`](../../docs/design/lobby-and-liveops/lobby-and-spectating.md) — Locked 3D Sky-Carrier HQ layout and hybrid mobile HUD spec.
