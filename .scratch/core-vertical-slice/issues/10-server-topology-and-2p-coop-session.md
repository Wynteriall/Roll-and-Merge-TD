# 10: Server Topology Lock & 2-Player Co-op / Solo Match Sessions

**What to build:** Lock the **Lobby ↔ Match Server Topology** architecture decision (`TeleportService` reserved match sub-places vs. same-server arenas + `MessagingService` for Server Buffs / Live Spectating), then upgrade match sessions from solo-only to full **2-Player Co-op & Solo**—complete with separate player economies, shared enemy track, Solo HP scaling, teammate board rendering, opt-in Co-op `2x Speed` squad voting, Co-op Rematch voting, and leaver/disconnect protection.

**Blocked by:** 03 (Telegraphed Boss Chapters, Mini-Boss Pulls & Post-Boss Draft), 05 (Active Player Avatar & Starter Class Skills), 09 (2x Rewards Entitlements & Persistence RPCs)

**Status:** ready-for-agent

- [ ] **Design Lock First:** Server topology ADR/doc resolves Lobby vs. Match place boundaries, `TeleportService` reserved server handoff, reconnect-to-match token behavior, and `MessagingService` topics for Server Buffs & Live Spectating in `docs/`.
- [ ] Server match sessions support both **Solo** (scaled enemy HP) and **2-Player Co-op** (two independent `6×3` boards and economies defending a shared enemy track with shared `MobCap` and shared Co-op debuffs/auras).
- [ ] Clients render their own active board plus their teammate's synced board (respecting `PlayerSettings.coopVfx` `Full` / `Dimmed` / `Hidden`) and show Co-op board filter tabs in `Battle Stats`.
- [ ] Co-op **2x Speed** uses a shared opt-in vote (unlocked if any teammate has 2x active; runs at `2x` only when both players toggle ON) while **2x Rewards** stays strictly individual; ranked PvP stays locked to `1x`.
- [ ] End-of-match **Squad Rematch Vote** (`1/2 Ready`, `2/2 Ready`) lets teammates requeue together while **Return to HQ** exits individually without blocking; mid-match disconnects trigger locked leaver protection/scaling.
- [ ] Offline Lune unit tests cover 2P shared-track targeting, Solo vs. 2P HP scaling, opt-in 2x Speed consensus, and leaver handoff state transitions; `bash scripts/verify.sh` and `bash scripts/build-release.sh` pass green.
