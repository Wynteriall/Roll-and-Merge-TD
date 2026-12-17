# 04: Customizable Co-op Modifiers & Stacking Friends Bonus

**What to build:** Add the **Customizable Co-op Modifier** selection pipeline and **Stacking Play-with-Friends Bonus** (`+25%` per Roblox friend in squad: `+25%` in 2P, `+25%/+50%/+75%` in 4P) so players can configure Co-op difficulty/trait modifiers before launch for higher Lobby Gold, Charm, and Unit Scroll multipliers.

**Blocked by:** 02 (`8` Core Enemies & 3-Layer Modular Enemy Engine), Core Vertical Slice `09` (Profile Wallet/Progression RPCs)

**Status:** ready-for-agent

**Design Refs:** `docs/design/multiplayer/game-modes.md`, `docs/design/match-flow/enemy-modifiers.md`, `docs/design/match-flow/end-of-match-and-rewards.md`

- [ ] Extend match launch config (`SessionLogic.luau`, `SessionService.luau`, `blink.blink`) to accept validated Co-op modifier selections (`MOD_Intensity` tier + toggled `MOD_*` mutators) and replicate active modifiers into the match HUD.
- [ ] Implement pure Luau modifier reward-multiplier math and stacking Friends Bonus calculation (`+25%` per verified friend in squad, server-authoritative via `Player:IsFriendsWith` cached on match start) inside `MatchRewards.luau`.
- [ ] Update `LobbyHud` / match-launch modal with a mobile-friendly (`>= 48x48` touch targets) **Modifier Picker** showing live difficulty preview, active modifier badges, and total reward multiplier (`Modifiers × Friends × 2x Ticket`), plus a companion UI Story.
- [ ] Add offline Lune unit tests verifying modifier sanitization, reward multiplier math, stacking friend bonuses (`0/1/2/3` friends), and end-of-match Profile crediting; `bash scripts/verify.sh` passes green.
