---
name: roblox-vide-ui
description: Vide 0.4.1, Charm/VideCharm, Theme.luau, mobile-first layout, and accessibility policy patterns for Roblox HUD components and UI stories.
---
# Roblox Vide 0.4.1 & Mobile UI Skill

Follow these rules whenever creating or editing Vide UI modules (`src/client/UI/*.luau`), UI controllers (`HudController`, `LobbyHudController`), or `*.story.luau` previews.

## 1. Reactivity & Memoization (10 Hz Snapshot Budget)

- **Memoize derived state with `Vide.derive`:** Never call expensive helpers (`MatchRewards.calculateRewards`, `HudHelpers.summarizeBoard`, board scans) directly inside multiple property closures bound to a 10 Hz `matchState()` getter. Derive once, and short-circuit to a frozen constant when the overlay/modal is hidden (e.g., `status == "Active"`).
- **Lazy-mount multi-tab modals:** Use `Vide.show` / `Vide.switch` (or conditional mounting) for heavy inactive tabs instead of instantiating all tab trees upfront and toggling `.Visible`.
- **Check copy-pasted bindings:** Verify `Activated`, `Visible`, and `AutoButtonColor` on every button point to that button's own state (not a neighboring button's state like `bountyReady`).

## 2. Theme Tokens & Mobile-First Layout

- **Zero magic numbers:** Pull all colors, fonts, text sizes, radii, spacing, and `MinTargetPx` (`48`) from `src/shared/Devkit/Theme.luau` (`Theme.Spacing.Xs`, `Theme.Typography.BodySize`, never `CaptionSize + 1` or raw `2`).
- **Safe insets & scaling:** Enforce `Theme.Layout.SafeInsets` (`ScreenInsets.CoreUISafeInsets`) and root `UIScale` driven by `Theme.computeViewportScale`.
- **Flex siblings:** Every button or slot inside a `UIListLayout` row/column that needs responsive mobile sizing must include `UIFlexItem` (`FlexMode = Enum.UIFlexMode.Fill`) consistently across all siblings.
- **No sibling overlap:** Under `ZIndexBehavior.Sibling`, never place two HUD overlays at overlapping top offsets (`Y=124` vs `Y=128`); separate their vertical bands and assign explicit `ZIndex` + mount order in `MatchHud.luau`.
- **No nested `CanvasGroup`s:** Keep `ZIndexBehavior = Enum.ZIndexBehavior.Sibling` and sizes static where possible.

## 3. Accessibility & PlayerSettings Wiring

- Never bypass `src/shared/Modules/PlayerSettings.luau` with inline defaults in UI or `BoardVisualController`:
  - Unit labels -> `PlayerSettings.formatUnitBadge(settings, unitId, rarity, count)`
  - Rarity colors -> `PlayerSettings.getRarityColor(rarity, settings.colorblindMode)`
  - Range rings -> `PlayerSettings.shouldShowRangeRing(settings, isSelected, isDragging)`
  - Debuff badges & palettes -> `PlayerSettings.formatDebuffBadges` and `PlayerSettings.getCombatStatusColors`
  - Enemy HP bar visibility -> `PlayerSettings.shouldShowEnemyHpBar`

## 4. UI Stories

- Pair every HUD module under `src/client/UI/` with a sibling `<Component>.story.luau` compatible with UI Labs and `UiStoryMounter`.
- Keep `src/client/UI/` decoupled from networking (pass callback props instead of calling Blink directly).
