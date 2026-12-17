# 04: Rebuild HQ from Git

**What to build:** A teammate can reproduce the saved ship from a clean checkout. A designer can sync scripts into an open place without losing a newer local geometry edit.

**Blocked by:** 02 · Make HQ editable

**Status:** ready-for-agent

- [ ] Document the exact steps to edit, save, export, review, import and restore a script-free ship model. Commit the pilot export outside generated build output. Make ownership of the live place and the reviewed snapshot explicit.
- [ ] Make a visible local edit after exporting. Reconnect live Rojo and sync a script change. The newer Studio edit survives, and only one HQ remains. Re-export it deliberately.
- [ ] Build a playable development place and a stripped release from the reviewed export in a clean checkout without the original Studio session. Inspect the saved edit, spawn, station tags and prompts before Play. Confirm Play uses the saved root.
- [ ] Reject a missing, invalid or duplicated ship export during assembly. Validate the actual built hierarchy against the expected catalog and run the world audit on the artifact. A successful fallback or skipped audit cannot satisfy this check.
- [ ] Verify the platform checks and stripped build. Show the same ship in both builds with developer-only tools absent from the release. The current client sky can remain generated for this ticket.
