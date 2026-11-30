# photon-integrations

Builds Roben's apps into Plasma instead of shipping them next to it. Installed by `photon-desktop`. No daemon: every piece is a file that Plasma, pacman or systemd already reads, and each one skips an app that is not installed.

| Piece | Files | How it works |
|---|---|---|
| KRunner (Alt+Space) | `/usr/lib/photon/photon-krunner`, `/usr/share/krunner/dbusplugins/photon-apps.desktop`, D-Bus service `org.photon.krunner` | D-Bus runner (`org.kde.krunner1`), started on the first query, exits after 10 idle minutes. Lists each app, Savefile's clip actions (worded from `savefile status --json` when Savefile runs: clipping on or off, the session and its bookmarks, "Play last clip" with Trim and Show in folder), Luma's games (`luma games --json`; Steam games play through `steam://rungameid`, others and the "Open in Luma Modman" action open that game's mods with `luma open`) and Scanline's library (`scanline library`, played with `scanline launch`). App output is cached and refreshed in the background every 2 minutes. |
| Global shortcuts | `/usr/share/kglobalaccel/photon-*.desktop` | Meta+Alt+N Nightgrid, Meta+Alt+L Lightcone, Meta+Alt+B Savefile bookmark, Meta+Alt+R Savefile session. Save clip and clipping on/off are listed without keys (Savefile registers its own save shortcut through the portal). |
| Dolphin | `/usr/share/kio/servicemenus/photon-scanline.desktop`, `photon-luma.desktop`, `/usr/lib/photon/photon-servicemenu` | "Add to Scanline library" on folders, with a notification of the result. "Install mod with Luma" on archives (`luma install`; Luma asks for the game and a confirmation). |
| App updated | pacman hook `photon-app-updates.hook`, `/var/lib/photon/app-updates`, user units `photon-app-updates.path` and `.service` | After pacman installs or updates one of the five apps, each user sees "Savefile updated, version 0.55.0 is installed" with a "What's new" button. A user's first run marks older entries seen. Without a notification server (Game Mode) entries wait for the next desktop session. |
| Steam library | user unit `photon-steam-shortcuts.service` | At login, once per user and app: `lightcone steam-add`, `luma steam-add` (which also sets launch options for modded games), `scanline steam add --app` + `steam apply`. Waits until Steam is closed, since Steam rewrites its shortcuts on exit. Does nothing before a Steam user exists. Stamps in `~/.local/state/photon/steam-shortcuts/`. |

Tested by `ci/vm/integrations.sh` in the install test. Not verified on a real desktop yet: whether kglobalaccel registers the shortcut files without a re-login, that the shortcut keys are free in Plasma 6's defaults, and the Steam entries (no Steam login in CI).

App-side changes that would let this go further are in `docs/upstream-requests/` (batch 2).
