# 03: Telegraphed Boss Chapters, Mini-Boss Pulls & Post-Boss Draft

**What to build:** Implement the 10-wave **Chapter** structure across Waves `1–50`, early Chapter Boss announcements (**Colossus**, **Blitz**, **Swarm**, **Disruptor** archetype fixtures until final boss sheets are drafted), the lethal **Chapter Boss Timer** (`BossTimer` loss reason), Mid-Chapter Wave 5 **Mini-Boss Enhanced Pull** rewards, and the **Defender-only Post-Boss Draft** picker modal after clearing Waves `10 / 20 / 30 / 40`.

**Blocked by:** 01 (Damage Types, Enemy Shields & 6 Core Debuffs)

**Status:** ready-for-agent

- [ ] Waves `1–50` organize into 5 Chapters of 10 waves each; an early **Boss Warning** banner announces the upcoming Chapter Boss archetype and recommended soft counters well before Wave `10 / 20 / 30 / 40 / 50`.
- [ ] Spawning a Chapter Boss starts a visible countdown timer; failing to defeat the Boss before expiration transitions the match cleanly to `Lost` with `EndReason = "BossTimer"` and credits eligible partial-loss rewards once.
- [ ] Defeating the Wave `5 / 15 / 25 / 35 / 45` Mid-Chapter Mini-Boss grants an immediate **Enhanced Pull** reward (server-authoritative).
- [ ] Defeating a Chapter Boss opens a non-blocking **Post-Boss Draft** modal (Defender-only choices, never Champions; `>= 48x48` mobile touch targets + companion UI Story) backed by authoritative server pick validation and timeout auto-pick safety.
- [ ] Wave 50 Victory triggers only after all Wave 50 enemies including the Wave 50 Chapter Boss are defeated.
- [ ] Offline Lune unit tests verify Chapter cadence, Mini-Boss rewards, `BossTimer` loss trigger, Post-Boss Draft selection validation, and Wave 50 Victory gating; `bash scripts/verify.sh` passes green.
