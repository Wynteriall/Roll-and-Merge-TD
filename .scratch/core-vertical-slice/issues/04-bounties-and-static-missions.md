# 04: Player-Spawned Bounties & Static In-Match Missions

**What to build:** Add the two locked mid-match risk/reward economy loops—manually triggered escalating **Bounties** (cooldown-gated special target with Match Gold/Dice payout and non-lethal timeout) and static **In-Match Missions** (Defender collection, alike Defenders, bad-luck pity)—wired end-to-end through server validation, Blink snapshots, and compact mobile HUD controls.

**Blocked by:** 01 (Damage Types, Enemy Shields & 6 Core Debuffs)

**Status:** ready-for-agent

- [ ] Players can manually trigger the current **Bounty** tier from the HUD whenever off cooldown and no Bounty is already active; clearing the Bounty before its timer expires pays out Match Gold/Dice and unlocks the next escalating tier.
- [ ] Failing a Bounty timer is strictly non-lethal (never triggers game over), removes the Bounty target cleanly, grants no payout, and keeps the player on the same tier.
- [ ] Static **In-Match Missions** (Defender collection sets, alike-unit milestones, and bad-luck pity triggers) track progress deterministically on the server and award their one-time match payouts automatically (or via claim button) without duplicate payouts.
- [ ] Compact mobile HUD panels/pills display Bounty readiness/cooldown/timer and Mission completion progress with `>= 48x48` touch targets and companion UI Stories.
- [ ] Offline Lune unit tests verify Bounty cooldowns, tier progression, non-lethal expiry, and Mission one-time payout invariants; `bash scripts/verify.sh` passes green.
