# Settings, Accessibility & Performance Mode

> **Status:** **Locked & Built** *(4-tab player customization model, accessibility palettes & display controls, performance presets, safety guards, and per-device `ProfileStore` sync via `ProfileService` / Blink).*

## 1. Core Philosophy — Player-Controlled Clarity

Every player plays on different screen sizes, lighting conditions, visual needs, and device tiers. Settings in *Roll and Merge TD* follow three rules:

- **Rich Customization Without Clutter:** Grouped into **4 clear mobile-first tabs** (`Display & HUD`, `Accessibility`, `Performance`, `Audio & Controls`), each option paired with a 1-line plain-English description.
- **Presets + Granular Overrides:** One-tap Performance presets (`Quality`, `Balanced`, `Battery Saver`) configure multiple toggles cleanly while keeping every toggle individually editable (`Custom`).
- **Instant Reversibility:** Dedicated **Reset Tab** and **Reset All** actions so players can experiment freely.

---

## 2. Tab 1 — Display & HUD

Controls how battlefield information and HUD chrome are rendered:

- **HUD Scale:** `Compact (90%)` · `Standard (100%)` *(default)* · `Large (115%)` — multiplies root viewport `UIScale` for phone vs. tablet vs. desktop comfort.
- **Damage Numbers:** `All` *(default)* · `Crits & Skills` · `Off`.
- **Enemy Health Bars:** `Always` *(default)* · `Damaged Only` · `Bosses Only` · `Off`.
- **Unit Overhead Badges:** `Name + Stack` *(default)* · `Stack Only (x2/x3)` · `Off`.
- **Range Ring Display:** `On Select` · `Drag & Select` *(default)* · `Off`.
- **Stack Visuals:** `3D Trio` *(default — renders up to 3 compact models in a front triangle)* · `Single Model + Badge` *(collapses stacks to 1 model + badge; independent from Performance Mode so players can choose visual cleanliness on any device)*.
- **Grid Contrast:** `Subtle` *(default)* · `High Contrast` *(thicker, brighter active `6×3` tile outlines)*.
- **Co-op Teammate VFX:** `Full` *(default)* · `Dimmed` · `Hidden`.
- **Match Clock & Banners:** `Full` *(default — shows `MM:SS` match clock + full alerts)* · `Compact`.

---

## 3. Tab 2 — Accessibility

Ensures zero reliance on color alone, motion sensitivity safety, and muted/deaf playability:

- **Colorblind Palette:** `Off` *(default)* · `Deuteranopia` · `Protanopia` · `Tritanopia` — remaps rarity accents and damage-type highlights through a single central palette helper (`PlayerSettings.getRarityColor`).
- **Shape Badges Everywhere:** `On` *(default)* · `Off` — pairs rarity tiers (`[C]`, `[R]`, `[E]`, `[L]`, `[CH]`) and `Physical / EMP / Elemental` damage types + debuffs with distinct symbols/tags alongside color.
- **High-Contrast Text & Outlines:** `Off` *(default)* · `On` — boosts HUD text contrast, card borders, and surface opacity for bright outdoor mobile screens.
- **Text Size Boost:** `Normal` *(default)* · `Large` — increases readability of tooltips, keyword popovers, and button labels.
- **Reduced Motion & Flash:** `Off` *(default)* · `On` — disables camera/screen shake, Boss alarm strobes, and bright summon/merge flashes in favor of calm fades.
- **Visual Audio Cues (Deaf / Muted Play):** `Off` *(default)* · `On` — displays subtle top-corner visual alert banners/captions for **Overflow Countdown**, **Boss Alarms**, and **Legendary / Champion rolls**.

---

## 4. Tab 3 — Performance & Graphics

Mobile thermal, battery, and low-end FPS controls:

- **One-Tap Preset:**
  - **`Quality` *(default)*:** `Full` Combat VFX · `3D Trio` stacks · `Shadows & Post-FX On`.
  - **`Balanced`:** `Reduced` Combat VFX · `3D Trio` stacks · `Shadows & Post-FX Off`.
  - **`Battery Saver`:** `Minimal` Combat VFX · `Single Model + Badge` stacks · `Shadows & Post-FX Off`.
  - Manually changing any performance-linked toggle switches the label cleanly to **`Custom`**.
- **Combat VFX Density:** `Full` *(default)* · `Reduced` *(thins/decimates rapid shot beams)* · `Minimal` *(hides rapid projectile clutter)*.
- **Shadows & Post-Processing:** `On` *(default)* · `Off` *(toggles global shadows/heavy lighting in Arena and Sky-Carrier HQ)*.
- **FPS / Ping Corner Badge:** `Off` *(default)* · `On` *(lightweight live telemetry pill in HUD corner)*.

---

## 5. Tab 4 — Audio & Controls

Audio channel mixing, mobile thumb ergonomics, and mistake-prevention guards:

- **5 Independent Audio Channels (`0–100%` + quick Mute toggle each):**
  - `Master` (`100%` default)
  - `Music` (`75%` default)
  - `Combat SFX` (`85%` default)
  - `UI & Roll SFX` (`90%` default)
  - `Boss & Alerts` (`100%` default)
- **Safe-Sell Guard:** `Off` · `Legendary & Champion` *(default)* · `Epic+` — requires a second tap confirmation on the Sell button before selling protected rarities.
- **Confirm Legendary Peel-Reroll:** `On` *(default)* · `Off` — requires a second tap confirmation before rerolling a Legendary unit (protects Champion recipe ingredients).
- **Tap-to-Explain Keywords:** `Tap` *(default)* · `Hold` · `Off` — controls how inline Field Manual keyword popovers trigger.
- **Mobile Haptics:** `On` *(default)* · `Boss & Merge Only` · `Off`.
- **Default 2x Speed:** `Auto-Enable` *(default)* · `Manual` — automatically turns on `2x Speed` at match start when eligible.
- **Drag Snap Assist:** `Standard` *(default)* · `Magnetic` — widens mobile drag-release tile snapping so slightly off-center thumb drops still land cleanly on the intended tile.

---

## 6. Persistence & Validation Contract

- All settings live in a versioned, pure-Luau schema (`src/shared/Modules/PlayerSettings.luau`) with `sanitize(raw)` / `sanitizeStored(raw)` clamping and enum validation so corrupted or partial saved profiles always reconcile safely to valid defaults.
- Persisted inside `profile.settings` (`PlayerProfile.luau` / `ProfileService.luau`) using **per-device buckets** (`settings.shared` for account-wide gameplay, accessibility, and audio preferences; `settings.byDevice[Touch | Desktop | Gamepad]` for `hudScale`, `performancePreset`, `vfxDensity`, `stackVisuals`, `shadowsAndPostFx`, and `showFpsPing`), synced over Blink (`RequestProfileSync` / `PlayerSettingsSync` / `SavePlayerSettings`).

## Cross-References

- **Board Performance Visuals:** [Board Mechanics](./board-mechanics.md#3d-visuals--performance)
- **Zero-Guesswork Tooltips:** [Codex, Sandbox & Telemetry](./codex-sandbox-and-telemetry.md)
- **2x Speed Eligibility:** [QoL Benefits, Tactical AFK Patrol & Quests](../lobby-and-liveops/retention-and-benefits.md)
- **Save Schema & Persistence:** [Player Save Schema & Persistence](./save-schema-and-persistence.md)
