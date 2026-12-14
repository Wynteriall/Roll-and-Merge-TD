# 01: Protect saved lobbies

**What to build:** A designer can press Play in a place containing a saved Sky-Carrier and see their edits intact. During migration an empty test place still gets the generated lobby.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] In a disposable place, use a valid saved HQ fixture with a distinctive marked part. Play uses that same root exactly once, including after a second start. Lighting and spawn still initialize.
- [ ] Try an unrecognized root with the same name, an incomplete HQ and duplicate roots. Each produces an actionable diagnosis without deleting, overwriting or building over the content.
- [ ] Studio rebuild actions, shutdown and cleanup leave the saved hierarchy intact. Unrelated baseplates and spawn locations survive. Only runtime-owned objects are eligible for cleanup.
- [ ] In a separate empty fixture, generation still produces one playable HQ. Repeating the test leaves no accumulated objects or connections.
- [ ] Cover the selection and invalid-input cases with regression tests. Record the marked part and root count before, during and after a Studio Play cycle.
