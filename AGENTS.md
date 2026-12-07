# Project Instructions

- Read [CONTEXT.md](./CONTEXT.md) first to route tasks, load local folder contracts, and check change-impact boundaries.
- Run `powershell -ExecutionPolicy Bypass -File scripts/sync-packages.ps1` after changing `wally.toml`.
- Run `powershell -ExecutionPolicy Bypass -File scripts/build-release.ps1` to verify stripped release `.rbxl` builds.
- Follow the linked `roblox-devkit` plugin rules, skills, and `CODING_STANDARDS.md`.
- Before committing in a cloud VM, set local git identity to `Wynteriall <133357270+Wynteriall@users.noreply.github.com>` (`git config user.name` / `user.email`) so commits don't attribute to `@web-flow`.
