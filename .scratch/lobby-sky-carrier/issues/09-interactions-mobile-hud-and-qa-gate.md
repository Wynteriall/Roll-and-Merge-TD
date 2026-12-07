# 09: Walk-Up Triggers, Vide Mobile Lobby HUD & Full WorldAudit / Release Gate

**What to build:** Complete the playable hybrid 3D + UI hub experience by wiring walk-on launch pad triggers and walk-up station interactables across all 15 modules, adding the compact mobile-first **Vide 0.4.1 Lobby HUD** shortcut bar (with companion UI Story), configuring the automated Studio QA tour across all Sky-Carrier benchmark stations, and verifying the full offline & stripped release build gate.

**Blocked by:** 04, 05, 06, 07, 08

**Status:** ready-for-agent

- [ ] Launch pads (**Mothership Breach**, **2P Co-op** Pod 1 & Pod 2, **4P Co-op** Squad A & Squad B, **PvP Arena** duel pads) expose clean interactable pad zones (`IsInteractable = true` / `IsTrigger = true`) with visual ready feedback and clean stub callbacks ready for matchmaking wiring.
- [ ] Meta & social stations (**Command Tablet**, **Units**, **Classes**, **Charms**, **AFK Patrol**, **Shop**, **Battlepass**, **Clan Hall**, **Leaderboards**) expose walk-up `ProximityPrompt` interactions (`IsInteractable = true`) opening clean stub UI panels / station focus states.
- [ ] Compact mobile-first **Vide 0.4.1 Lobby HUD** shortcut bar (`>= 48x48` logical-pixel touch targets, `ScreenInsets.CoreUISafeInsets`, root `UIScale`, `Theme.luau` tokens) provides 1-tap access to **Units, Classes, Charms, Shop, Battlepass, Clans, and Command Tablet (Spectate/Lobbies)** plus a companion `*.story.luau` UI Story.
- [ ] `qa_tour.luau` covers `spawn_photo`, `command_tablet`, `north_launch`, `nw_pier`, `west_loadout`, `east_patrol`, `se_rewards`, and `clan_hall` benchmark stations; all connections and instances clean up deterministically via `Trove` with proper `__STUDIO_DEV__` guards.
- [ ] Full production gate passes green: `WorldAuditCore` (`overallVerdict == "PASS"`), `verify.ps1`, and stripped release `build-release.ps1`.
