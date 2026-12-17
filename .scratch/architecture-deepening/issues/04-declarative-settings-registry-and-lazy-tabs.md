# 04: Drive Settings Stack From Declarative SETTINGS_SCHEMA & Lazy-Mount Modal Tabs

**Priority:** Strong · **Dependency Category:** `in-process`

**What to build:** Replace 10x manual key enumeration across `src/shared/Modules/PlayerSettings.luau` (1,124L) and `src/client/UI/SettingsModal.luau` (1,222L) with one declarative `SETTINGS_SCHEMA` descriptor driving defaults, sanitization, device-bucket splitting/merging, Blink payload conversion, and schema-generated lazy-mounted modal tabs (`Vide.show`/`Vide.switch`); separate visual/audio policies cleanly.

**Blocked by:** None (can start immediately)

**Status:** todo

- [ ] Define a declarative `SETTINGS_SCHEMA` table in `PlayerSettings.luau` and replace the 10x hand-enumerated functions (`createDefault`, `resetTab`, `sanitize`, `extractShared`/`Device`, `resolveForDevice`, `areEqual`, `toNetPayload`/`fromNetPayload`) with table-driven helpers.
- [ ] Deduplicate `inferPerformancePreset` / `inferDevicePerformancePreset` in `PlayerSettings.luau`.
- [ ] Generate `SettingsModal.luau` rows from `SETTINGS_SCHEMA` and lazy-mount only the active tab via `Vide.show` / `Vide.switch` instead of mounting all 4 tabs eagerly.
- [ ] Separate `CombatAccessibility` / audio-policy helpers cleanly and wire `PlayerSettings.getEffectiveVolume` and `gridContrast` where audio/grid visuals exist.
- [ ] Preserve all existing invariants in `tests/unit/player_settings.spec.luau`; `bash scripts/verify.sh` passes green.
