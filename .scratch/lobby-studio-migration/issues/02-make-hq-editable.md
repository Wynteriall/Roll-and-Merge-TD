# 02: Make HQ editable

**What to build:** Open a saved Studio copy and immediately see the complete, selectable carrier. Edit a railing, save, reopen and play on the same ship without rerunning construction.

**Blocked by:** 01 · Protect saved lobbies

**Status:** ready-for-agent

- [ ] Record a recoverable place backup and matching code revision before conversion. Work in an isolated local copy. Confirm the original can be reopened unchanged.
- [ ] Convert the current shared lobby once in Edit mode. Organize the hull, three decks, stairs, rails, four thrusters, arrival area and all 15 modules into sensible editable groups. Give movable stations pivots that carry their triggers and visual feedback with them.
- [ ] Preserve the 192 × 184 walking area, transforms, collision behavior, signs, tags, attributes, prompts and single active HQ spawn. Resolve conflicting default scenery only in the copy. Exclude scripts, players, client scenery and temporary runtime state.
- [ ] Save and reopen the pilot place. A visible railing edit survives two Play/Stop cycles. Walk both sides of the arrival stairs and visit the north launch pier without gaps, duplicate geometry or obstructed routes.
- [ ] Compare the converted hierarchy with the baseline and explain any differences. Provide a reusable ship model for the interaction and build tickets, plus a repeatable conversion procedure that refuses to overwrite a designer's saved work.
