# Luma Modman: built into the OS (batch 2)

Status: written 2026-11-30, batch 2 of the app integration. `luma games`, `steam-add`, `steam-setup` and the `nxm` handler exist. To hand to Roben for the Luma-Modman repo.

**Shipped in Luma Modman 0.26.0** (2026-11-30). Packaged as `luma-modman-bin` 0.26.0. The KRunner runner reads `luma games --json` and opens a game's mods with `luma open`; Dolphin has "Install mod with Luma" on archives (`luma install`).

## What the distro does once this ships

- Dolphin: "Install mod with Luma" on archives.
- KRunner: "Open in Luma" goes straight to that game's mods; the runner reads `luma games --json` instead of parsing text.

## Prompt for the Luma-Modman repo

```text
Give Luma Modman's Linux command line what a desktop needs to call it. Keep Windows unchanged.

Before you start, read src/Luma.Cli/Program.cs (games, nxm, StartAppIfNeeded), how the app opens
a game's page, and how archives are imported. Name the files you changed in the PR.

1. `luma games --json`: [{ "key", "title", "store": "steam|heroic|lutris|flatpak", "appId"
   (Steam app id or null), "moddable": bool, "folder" }]. Same scan as `luma games`, nothing
   written, no UI.
2. `luma open <game-key>`: the running app (or a new one) opens that game's mod page. Unknown key:
   open the game list with a one-line message.
3. `luma install <archive> [--game <key>]`: hands a local archive to the running app (or a new
   one), which shows the same install flow as a downloaded mod, with the game preselected when
   given or when only one installed game matches. Nothing is installed without the user confirming
   in the window.
4. If /usr/share/luma/packaged exists or LUMA_PACKAGED=1 is set, hide the updater (check whether
   this exists already; if so, say so in the PR and skip).

Tests: unit tests for the JSON shape and argument parsing; manual run of each command on Plasma 6.
Say what you ran. Update README and CHANGELOG.
```
