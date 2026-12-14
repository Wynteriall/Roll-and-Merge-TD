# 06: Switch to the saved lobby

**What to build:** The saved ship and sky become the standard HQ in Studio and clean builds. A teammate can restore the last working version without reconstructing the lobby by hand.

**Blocked by:** 03 · Make interactions follow edits, 04 · Rebuild HQ from Git, 05 · Make the sky editable

**Status:** ready-for-agent

- [ ] Assemble the reviewed ship, backdrop and lighting together in development and stripped release places. Open each and verify a saved ship edit and a saved sky edit before and during Play. Confirm the same module identities, tags, prompts and spawn.
- [ ] Retire automatic ship and sky generation and destructive rebuild actions. Keep shared lighting or interaction utilities still used by the arena. Missing or malformed authored assets fail validation with a clear recovery path. Document how to open a new editable place from Git.
- [ ] Validate actual model geometry and anchor locations alongside offline catalog tests. Run the eight-stop lobby QA tour and inspect the three-quarter view on desktop and mobile layouts at low and high quality. Record world audit and performance results against existing budgets.
- [ ] Verify join, respawn, shortcuts, pad feedback, solo launch and return with another player remaining at HQ. Check for duplicate scenery, stale callbacks, lobby effects in the arena and missing lighting after return.
- [ ] Run platform verification and the stripped release build. Rehearse restoring the prior place and matching code in an isolated copy, then reopen the migrated build. Record both outcomes and update the authoring guide and progress tracker. Publishing the live experience is outside this ticket.
