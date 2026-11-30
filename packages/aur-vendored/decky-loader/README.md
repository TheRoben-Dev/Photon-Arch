# decky-loader

[Decky Loader](https://decky.xyz) for Photon's Game Mode (decision D-33), from `[photon]` like everything else (D-32).

| Part | Where |
|---|---|
| The loader (upstream's release binary, pinned) | `/usr/lib/decky-loader/PluginLoader` |
| The service, started by Game Mode | `plugin_loader.service` (upstream's name: Decky restarts itself by it) |
| Plugins, settings, logs | `~/homebrew`, as on a Steam Deck |
| Steam's side | the file `.cef-enable-remote-debugging` in Steam's folder, which Game Mode creates at every start |

Switch: `photon-gamemode decky on|off` (default on).

## Differences from Decky's own installer

- Nothing is downloaded on the user's machine. A new Decky version arrives with an OS update when the pin in `PKGBUILD` is raised.
- The service runs the binary from `/usr/lib`, so "Update Decky" inside Decky's settings has no effect: it downloads a copy to `~/homebrew/services` that is never started.
- The service is not enabled at boot. It runs while Game Mode runs, for the user in Game Mode.

## What it means for security

Decky runs as root and loads plugins from `~/homebrew/plugins`; plugins can ask to run as root. Anything that can write to that folder can therefore become root. That is how Decky works everywhere. Starting it needs no password (the Game Mode helper does it), like switching to Game Mode. Steam's remote debugging port (localhost:8080) is open while Steam runs.
