# 05: Custom `$0` Lobby UI Icon & Breach CTA Art Pack (`asphalt` Sync)

**What to build:** Author and wire the `$0` custom PNG icon & Breach CTA emblem set under `assets/ui/lobby/` and `src/shared/Generated/Assets/init.luau`.

**Blocked by:** `04`

**Status:** todo

- [ ] Produce crisp, transparent-background `$0` icon PNGs (`128×128`, consistent stroke weight, white tintable silhouettes for `ImageColor3` + colorblind/high-contrast compatibility): `units`, `classes`, `charms`, `clans`, `shop`, `pass`, `guide`, `settings`, `spectate`, `coop_2p`, `coop_4p`.
- [ ] Produce a larger stylized `breach` hero emblem/mini-banner (`256×128` or `128×128`, Mothership silhouette + crimson breach beam) for the oversized center `BREACH` button.
- [ ] Wire asset IDs through `asphalt` into `src/shared/Generated/Assets/init.luau` and connect them to `LobbyIconButton`, `LobbyPlayDock`, and `LobbyTopUtilityBar` (keeping graceful fallback if an ID is unset in offline tests).
- [ ] **External-action gate:** Do NOT run `asphalt sync cloud` until explicit user approval is granted; request approval before cloud-syncing assets, then verify `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` passes.
