# 01: Damage Types (Physical / EMP / Elemental), Enemy Shields & 6 Core Debuffs

**What to build:** Upgrade in-match combat from flat HP damage to the locked 3-damage-type model (**Physical**, **EMP**, **Elemental**), enemy **Shield** pools (bonus EMP effectiveness with zero hard damage-type immunities), and all 6 canonical debuffs (**Wounded**, **Acid**, **Burn**, **Chill → Freeze**, **Stun**, **Root**), complete with deterministic offline unit tests and readable Shield/debuff indicators on enemies in the arena.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Combat resolution routes every attack through `Physical`, `EMP`, or `Elemental` damage rules: **Shields** absorb damage before HP, **EMP** deals bonus damage to Shields, and no enemy specialization grants hard immunity to any damage type.
- [ ] All 6 canonical debuffs (**Wounded** Physical amplification, **Acid** damage/armor shred, **Burn** Elemental DoT, **Chill** slow stacking into **Freeze**, **Stun**, and **Root** immobilize) apply, refresh/stack, tick, expire cleanly on enemy death/wave end, and respect clean boss control-diminishing guardrails.
- [ ] Enemy network frames replicate Shield values and active debuff flags compactly without breaking existing enemy interpolation or hot-loop budgets.
- [ ] Enemy overhead bars display a distinct Shield segment alongside HP and colorblind-safe shape/tag indicators for active debuffs (respecting `PlayerSettings.colorblindMode` and `shapeBadges`).
- [ ] Offline Lune unit tests cover Shield absorption, EMP shield bonus, every debuff lifecycle/interaction, and non-negative HP/Shield clamping; `bash scripts/verify.sh` passes green.
