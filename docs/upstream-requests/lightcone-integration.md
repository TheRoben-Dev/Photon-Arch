# Lightcone: built into the OS (batch 2)

Status: written 2026-11-30, batch 2 of the app integration. Follows [lightcone.md](lightcone.md) (opening files, packaged installs, NVDEC), which comes first. To hand to Roben for the Lightcone repo.

## What the distro does once this ships

- Nothing for MPRIS: Plasma's media controls, the lock screen, media keys, the volume applet and KDE Connect pick up any MPRIS player.
- The Photon KRunner runner searches the library through `lightcone search --json`.
- `/usr/share/lightcone/defaults.json` adds `~/Videos/Savefile Clips` as a "Clips" library folder on first run, so Savefile's clips are watchable from the couch.

## Prompt for the Lightcone repo

```text
Make the native Linux app part of the desktop on KDE Plasma 6 and inside a gamescope session.
Keep Windows, macOS, the server and the TV clients unchanged.

Before you start, read how playback state flows out of Lightcone.Playback, how the app handles
input actions (play/pause, seek, next), how the library is stored and searched in Lightcone.Core,
and how first-run settings are created. Name the files you changed in the PR.

1. MPRIS
- Register on the session bus as org.mpris.MediaPlayer2.lightcone (add .instance<pid> only if a
  second copy can exist) with the MediaPlayer2 and MediaPlayer2.Player interfaces: Play, Pause,
  PlayPause, Stop, Next, Previous, Seek, SetPosition, OpenUri (same handling as a command-line
  item), PlaybackStatus, Metadata (mpris:trackid, mpris:length, xesam:title, xesam:artist,
  xesam:album, xesam:url, mpris:artUrl as a file:// path to a cached image), Position, Volume,
  Rate, CanGoNext/CanGoPrevious/CanPlay/CanPause/CanSeek/CanControl, Shuffle and LoopStatus where
  the queue supports them. Raise brings the window to the front; Quit quits. DesktopEntry is the
  shipped desktop file id; Identity is "Lightcone".
- Emit PropertiesChanged for every state change and Seeked after jumps, so the Plasma applet's
  progress bar stays right without polling. Position is not emitted continuously (MPRIS rule).
- Works in desktop mode, controller mode and inside gamescope. If no session bus exists, log once
  and carry on.
- Use a managed D-Bus library (Tmds.DBus.Protocol or similar, MIT) in Lightcone.Host; Linux only.

2. Library search for the desktop
- `lightcone search --json <text>`: up to 20 items [{ "id", "kind": "movie|episode|show|album|
  track|clip", "title", "subtitle", "year", "source": "local|jellyfin|plex", "art" (file path or
  null), "uri" }] from the local library index, matching title, show and artist case- and
  accent-insensitively. Never starts the UI, takes no single-instance lock, no network, answers in
  under a second. `lightcone play <id>` plays that item in the running copy (or starts one).

3. System defaults on first run
- If /usr/share/lightcone/defaults.json exists, read it once when a user's settings are created:
  { "localFolders": [{ "path": "~/Videos/Savefile Clips", "name": "Clips", "kind": "videos" }] }.
  Paths with ~ expand to the user's home; folders that don't exist are kept and show as empty until
  they appear. Never read it again after first run; the user's settings win.

Tests and verification
- Unit tests: MPRIS metadata mapping per item kind, search matching (accents, case, empty),
  defaults parsing.
- Manual on Plasma 6: media keys, the Plasma media applet, the lock screen, and KDE Connect if
  available; in a gamescope session: that MPRIS registers. Say what you ran; do not claim untested
  paths work.

Constraints
- No new background service, no root, nothing downloaded at runtime in a packaged install.
- Update the README (Linux section) and the changelog.
```
