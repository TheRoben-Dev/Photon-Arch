# Savefile: built into the OS (batch 2)

Status: written 2026-11-30, batch 2 of the app integration. Savefile 0.54.0 already has the clip commands (`--save-clip`, `--bookmark`, `--toggle-session`, `--toggle-clipping`), its own GlobalShortcuts portal shortcut, the packaged marker and `--background`. To hand to Roben for the Savefile (`Cnema`) repo.

**Shipped in Savefile 0.55.0** (2026-11-30). Packaged as `savefile-bin` 0.55.0; the KRunner runner reads `savefile status --json`. Notifications and "Open with" come from the app and its desktop file, so the distro adds nothing for them. A Plasma widget is not built yet (planned with the Control Center, D-24).

## What the distro does once this ships

- Plasma notifications for saved clips with Open, Trim and Show in folder.
- A Plasma widget and the KRunner runner read `savefile status --json`.
- Dolphin's "Open in Savefile" on video files in the clips folder.

## Prompt for the Savefile repo

```text
Let Savefile on Linux (KDE Plasma 6, Wayland and gamescope) talk to the desktop. Keep Windows and
macOS unchanged.

Before you start, read how the app shows "clip saved" today, how SingleInstance forwards
commands (Program.cs, MainViewModel.Remote.cs), and how clipping and session state are held.
Name the files you changed in the PR.

1. Notifications with actions
- On Linux, "clip saved", "session saved" and capture errors go through
  org.freedesktop.Notifications with the desktop-entry hint set to Savefile's desktop file id, the
  app icon, and actions: Open (plays it in Savefile), Trim (opens the editor on it), Show in folder
  (org.freedesktop.FileManager1.ShowItems, falling back to xdg-open on the folder). Respect the
  existing "notify on save" setting. Inside gamescope, where no notification server may exist,
  keep today's in-app or overlay feedback.

2. Status for the desktop
- `savefile status --json`: { "running": bool, "clipping": bool, "bufferSeconds": n,
  "session": { "active": bool, "startedAt": iso|null, "bookmarks": n }, "backend":
  "gpu-screen-recorder|x11grab", "lastClip": { "path", "at", "seconds" }|null }. Asks the running
  copy through SingleInstance; with none running, prints { "running": false } and exits 0. Never
  starts the UI and answers in under a second.

3. Open a file
- `savefile <path>` and `savefile --edit <path>` open a video in the player or the editor of the
  running copy (or start one). Ship `%F` in the desktop file's Exec and MimeType=video/mp4;
  video/x-matroska;video/webm; so it shows under "Open with". Do not make it a default handler.

Tests and verification
- Unit tests: status JSON shape (snapshot), argument parsing for paths and --edit.
- Manual on Plasma 6: each notification action; status with and without a running copy. Say what
  you ran.

Constraints
- No new always-running helper, no root, nothing leaves the computer. Update README and CHANGELOG.
```
