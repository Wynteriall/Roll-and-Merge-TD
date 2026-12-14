# 05: Make the sky editable

**What to build:** A designer can preview and edit the existing Mothership, fleet, outposts, clouds and twilight in Studio. A player's match transition affects only that player's view. This can be tested with the generated carrier.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] In a separate local copy, save an editable backdrop and lighting preset. Move one scout and adjust a lighting value. Reopen in Edit mode and verify both changes before pressing Play.
- [ ] Preserve one source for the saved scenery and a distinct client-owned runtime view. Play shows the saved changes exactly once. Exclude preview helpers and avoid duplicating the sky through replication or the old builder.
- [ ] Cloud drift starts from the authored positions. Motion pauses in matches and resumes on return without accumulating update loops. Preserve the current moon, sun and cloud appearance for comparison.
- [ ] With two clients, send one into a solo match. The other keeps the lobby sky, camera and lighting. Repeat the return twice and check for duplicate effects, missing ships or a leaked match preset.
- [ ] Provide a reproducible backdrop export and lighting settings for final assembly. Compare Edit and Play at spawn and the east rail, including low graphics. Preserve the existing generated backdrop for places without the preview during migration.
