# Project Instructions

- Read [CONTEXT.md](./CONTEXT.md) first to route tasks, load local folder contracts, and check change-impact boundaries.
- Run `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1` after changing `wally.toml`.
- Run `scripts/build-release.ps1` (Windows) or `bash scripts/build-release.sh` (Linux/macOS) to verify stripped release `.rbxl` builds.
- Follow the linked `roblox-devkit` plugin rules, skills, and `CODING_STANDARDS.md`. When `.agents/plugins.json` is absent (such as cloud Linux VMs), load [`.agents/skills/roblox-luau-devkit/SKILL.md`](./.agents/skills/roblox-luau-devkit/SKILL.md) and [`.agents/skills/roblox-vide-ui/SKILL.md`](./.agents/skills/roblox-vide-ui/SKILL.md).
- **Auto-ship on task completion:** Whenever a task's approved file edits are complete, set local git identity to `Wynteriall <133357270+Wynteriall@users.noreply.github.com>` (`git config user.name` / `user.email`), commit with a conventional message, and push in the same turn (skip while mid-interview or awaiting confirmation):
  - **Docs-only edits (`docs/`, `*.md`):** push directly to `master`.
  - **Code/config edits:** push to `master` only after the platform verify gate passes (`powershell -ExecutionPolicy Bypass -File scripts/verify.ps1` on Windows, or `bash scripts/verify.sh` on Linux/macOS); otherwise push to a new feature branch and open a PR.
