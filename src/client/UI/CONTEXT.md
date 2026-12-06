# Client UI Context (Layer 2)

Pure Vide 0.4.1 HUD components and companion `*.story.luau` previews.

## Scope & Boundaries

- Components receive reactive getter props (`() -> T`) and action callbacks from `../Controllers/HudController.luau` (which bridges Charm atoms via `VideCharm`).
- Keep UI decoupled from networking: invoke callbacks passed via props instead of calling Blink directly.
- Pull all palette, typography, radius, and spacing tokens from `src/shared/Devkit/Theme.luau`.

## Read Before Editing

- `MatchHud.luau` — root HUD composition and prop contract (`MatchHudProps`).
- `src/shared/Devkit/Theme.luau` — design tokens and viewport scale helper.
- `CODING_STANDARDS.md` (§3) — safe insets, flexbox, `UIScale`, `>= 48x48` targets, no nested `CanvasGroup`.

## Change Impact

- Adding or changing HUD props requires updating `MatchHud.luau`, `../Controllers/HudController.luau`, and the matching `*.story.luau` file(s).
- New components require a sibling `<Component>.story.luau` compatible with UI Labs and `../Devkit/UiStoryMounter.luau`.

## Done When

- Every component has an up-to-date `*.story.luau` preview and `scripts/verify.ps1` passes.
