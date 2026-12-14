# Sky-Carrier HQ migration to Studio

**Plan approved 2026-12-14.** See [migration progress](../../docs/PROGRESS.md) for the current handoff. A designer should be able to open HQ in Edit mode, move a station as one unit, save, reopen and press Play. The player should see the same station and interact with it at its new position. A teammate should be able to reproduce that result from Git without access to the designer's open place.

## Ticket map

Start **01** and **05** independently in separate test places. After **02**, the interaction and build work can proceed independently. Reserve **06** for switching the default after all three paths work together.

| Ticket | Blocked by | Demonstration |
| --- | --- | --- |
| [01 · Protect saved lobbies](./issues/01-protect-saved-lobbies.md) | None | A marked test lobby survives Play and rebuild requests. An empty test place still boots. |
| [02 · Make HQ editable](./issues/02-make-hq-editable.md) | 01 | Reopen a saved Studio copy with the complete ship visible before Play. |
| [03 · Make interactions follow edits](./issues/03-make-interactions-follow-edits.md) | 02 | Move the spawn, a station and a pad. Play a solo match and return to the moved spawn. |
| [04 · Rebuild HQ from Git](./issues/04-rebuild-hq-from-git.md) | 02 | A saved change survives live sync and appears in a clean stripped build. |
| [05 · Make the sky editable](./issues/05-make-the-sky-editable.md) | None | Edit the skyline and lighting, then watch one player enter a match while another stays at HQ. |
| [06 · Switch to the saved lobby](./issues/06-switch-to-the-saved-lobby.md) | 03, 04, 05 | Open, play, rebuild and restore the complete place with automatic generation retired. |

## Starting point

The [original lobby track](../lobby-sky-carrier/spec.md) built real Roblox instances on demand. The server creates `Workspace.SkyCarrierLobby`. Each client creates `SkyCarrierClientVisuals`. The Studio inspection on 2026-12-14 counted **1,082 physical parts** in the shared lobby and **217** in the local backdrop. Use these counts to investigate missing or duplicated groups during conversion. Later art changes can legitimately change them.

| Current behavior | Migration consequence |
| --- | --- |
| [LobbyWorldBuilder](../../src/shared/Modules/LobbyWorldBuilder.luau) destroys an existing lobby and removes root objects by name. [LobbyService](../../src/server/Services/LobbyService.luau) also exposes Studio rebuild actions. | Protect saved content before the first conversion. Only clean up instances owned by the running session. |
| The server calculates spawn from layout coordinates. The [interaction controller](../../src/client/Controllers/LobbyInteractionController.luau) already discovers tagged prompts and uses each pad's local bounds. | Read the saved spawn transform on join, respawn and return. Keep the existing tag contract and move anchors with their stations. |
| [LobbyVisualController](../../src/client/Controllers/LobbyVisualController.luau) owns local cloud drift, camera and session visibility. [ArenaController](../../src/client/Controllers/ArenaController.luau) also uses the shared lighting helper. | Keep the two clients independent. Separate reusable lighting behavior from the old construction code before retiring it. |
| The [live Rojo project](../../default.project.json) and [release project](../../build.project.json) map scripts and packages. Neither includes the saved world. | Keep live sync away from designer-owned geometry. Include reviewed exports explicitly when assembling a fresh place. |

## Authoring and recovery

1. **Protect the original.** Save a restorable pre-migration place outside disposable build output and record the matching source revision. Use an isolated local copy. Confirm the Studio target and mode before writing. Keep the original place and its published version untouched.
2. **Author in Edit mode.** Group visible parts with their interaction anchors and give each group a sensible pivot. Preserve the three decks, 15 module identities and existing routes. Keep the shared ship and the client backdrop separate. Never export the running client, a player's character or temporary effects as the saved ship.
3. **Keep behavior in Luau.** Studio supplies transforms, appearance and tagged anchors. The catalogs supply identities, labels, capacities and allowed actions. The server owns spawning and session decisions. Clients own UI, camera, local visual feedback and animation. Test the exported model as well as the catalogs so an obsolete coordinate table cannot certify a broken place.
4. **Version deliberate exports.** Use script-free Roblox model exports (`.rbxm` or `.rbxmx`) for the ship and backdrop, plus the lighting settings needed to reproduce the preview. Studio is the editing surface. Reviewed exports in Git are the inputs for fresh builds. Keep them outside `dist`, which release preparation recreates. Coordinate edits to binary assets and re-export after changes. Verify a known moved or recolored part in the reopened build.
5. **Recover as a pair.** Until the switch, use generation only when the corresponding authored content is absent in a migration test. Reject ambiguous or incomplete content without replacing it. After the switch, validate missing exports before distribution. Restore the matching place and code revision in a separate copy if validation fails.

## Scope and evidence

Preserve the [current gameplay and visual baseline](../../docs/design/lobby-and-liveops/lobby-and-spectating.md). The [larger hull and twilight redesign](../../docs/design/lobby-and-liveops/lobby-and-spectating.md#carrier-redesign), new matchmaking modes and gameplay changes follow separately. Ticket 05 can use the existing generated ship while 01–04 are underway.

Record the tested revision, place or artifact, checks run and remaining failures with each ticket. For implementation changes run the platform verification gate. For build changes also produce a stripped release. The [offline audit](../../scripts/perf/audit_rbxl.luau) can skip when it finds no snapshots, so point it explicitly at the actual model or built place and retain its verdict. Compare the live Studio tour at mobile graphics levels 1–3 and high before switching over.
