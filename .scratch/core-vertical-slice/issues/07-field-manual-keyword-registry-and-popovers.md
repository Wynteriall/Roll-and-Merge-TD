# 07: Field Manual (Codex), Single-Source Keyword Registry & Tap-to-Explain Popovers

**What to build:** Deliver the locked **Zero Guesswork** clarity layer: a single-source-of-truth Luau **Keyword & Formula Registry** driven directly from live game constants, reusable inline **tap-to-explain keyword popovers** across HUD/unit/boss cards (honoring `PlayerSettings.keywordTooltips`), and a searchable **Field Manual (Codex)** modal covering How to Play, Keywords/Damage/Debuffs, Bestiary structure, and Recipes/Odds.

**Blocked by:** 01 (Damage Types, Enemy Shields & 6 Core Debuffs)

**Status:** ready-for-agent

- [ ] A pure-Luau Keyword Registry defines every canonical combat and match keyword (`Physical`, `EMP`, `Elemental`, `Shield`, `Energy`, `Tech Skill`, all 5 attack shapes, all 6 debuffs, `Peel-Reroll`, `Merge 3`, `Board Unit Cap`, `Overflow Countdown`, `Boss Chapters`) with plain-English summaries and live formula numbers pulled from config constants so text never drifts from balance tuning.
- [ ] Tapping or holding highlighted keyword chips opens a lightweight mobile-safe popover card (respecting `PlayerSettings.keywordTooltips` `Tap` / `Hold` / `Off`, `textSize`, `highContrastText`, and `colorblindMode`).
- [ ] A non-blocking **Field Manual (Codex)** modal accessible from the HUD provides search/filter across 4 sections (**How to Play**, **Keywords & Debuffs**, **Enemy & Boss Intel**, **Recipes & Odds**) and pairs with a companion UI Story.
- [ ] Offline Lune unit tests verify every locked keyword exists with non-empty plain-English copy, exact formula bindings, and search/filter matching; `bash scripts/verify.sh` passes green.
