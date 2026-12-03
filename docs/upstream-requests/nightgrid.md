# Nightgrid: built into the OS

Status: shipped in Nightgrid 1.28.0 "Rusted Alley" (2026-11-30); Photon uses it from `nightgrid-bin` 1.28.0 (autostart, link handlers, KRunner hosts). The Plasma widget is still to do. Nightgrid stays a homelab tool for other machines; it is not the control centre for the PC it runs on (Roben, 2026-11-30).

## What the distro does once this ships

- An autostart entry in `/etc/xdg/autostart/` starts `nightgrid --hidden` at login (the user can turn it off), so the tray and alerts are there from the start.
- `ssh://`, `sftp://` and `nightgrid://` links open in Nightgrid (default handler through `/etc/xdg/mimeapps.list`).
- The Photon KRunner runner lists hosts from `nightgrid hosts --json`: "ng proxmox" opens that host's terminal.
- A Plasma widget reads `nightgrid status --json` (hosts up or down, alerts, tunnels).

## Prompt for the Nightgrid repo

```text
Make Nightgrid easy for a Linux distribution to build into the desktop (KDE Plasma 6 on Arch,
installed as a system package from the .deb layout). Keep macOS and Windows behaviour unchanged
unless a point says otherwise. Nightgrid remains a tool for managing OTHER machines; do not add
management of the local machine.

Before you start, read how app/src/main.rs and lib.rs start the app (the --mcp branch), how the
tray (app/src/tray.rs) and close-to-tray work, how notifications are sent (app/src/notify_cmd.rs,
alerts), how hosts are stored (nightgrid_core::hosts), and how the status page builds its data
(app/src/status_cmd.rs, nightgrid_core::status_page). Name the files you changed in the PR.

1. Start in the tray
- `nightgrid --hidden` starts with no window, with the tray icon, alerts loop and tunnels running
  as if the window had been closed to the tray. If tray is disabled in settings, --hidden still
  starts without a window and the next launch shows it.
- A second launch (with or without arguments) never starts a second copy: it hands its arguments
  to the running one (tauri-plugin-single-instance or equivalent) and exits 0. Without --hidden the
  running copy shows and focuses its window.
- Settings gets "Start Nightgrid at login (in the tray)" on Linux. It writes or removes
  ~/.config/autostart/dev.nightgrid.Nightgrid.desktop with Exec=nightgrid --hidden. If a
  system-wide entry exists in /etc/xdg/autostart with the same file name, the switch shows its
  state and turns it off per user with Hidden=true in the user's copy (the freedesktop way).

2. Links
- `nightgrid nightgrid://host/<name-or-id>[/terminal|/files|/docker|/services]`,
  `nightgrid ssh://[user@]host[:port]` and `nightgrid sftp://[user@]host[:port][/path]` open the
  matching host's view in the running copy. A host is matched by saved name, then address and
  port; if none matches, ask in the app whether to open a one-off terminal (no saving without the
  user's say). Never run a command or start a connection from a link without the window showing
  what is about to happen.
- Register the schemes on Linux in the shipped desktop file: MimeType=x-scheme-handler/nightgrid;
  x-scheme-handler/ssh;x-scheme-handler/sftp; and Exec=nightgrid %u. macOS and Windows: register
  nightgrid:// only.

3. Read-only command-line output for the desktop
- `nightgrid hosts --json`: [{ "id", "name", "address", "group", "tags", "kind" }] from the saved
  hosts. No secrets, no key paths, no usernames.
- `nightgrid status --json`: { "hosts": [{ "id", "name", "state": "up|down|unknown", "since" }],
  "alerts": { "active": n, "critical": n, "latest": [{ "id", "host", "title", "severity", "at" }] },
  "tunnels": [{ "id", "label", "running" }] }. Read what the running copy knows, through the
  single-instance channel or a user-only Unix socket in $XDG_RUNTIME_DIR (0600); if no copy is
  running, print what the store has with every state "unknown" and exit 0.
- Both must not open a window, start the UI, take the GUI's single-instance lock, or touch the
  network, and must answer in under a second. Document the fields in the README.
- `nightgrid tunnel start|stop <id>` toggles a saved tunnel in the running copy (exit non-zero
  with a message if none is running).

4. Notifications
- Every desktop notification (alerts and notify_cmd) sets the `desktop-entry` hint to
  dev.nightgrid.Nightgrid and uses the app icon, so Plasma groups them under Nightgrid and lets the
  user set sound and popups for it. Critical alerts use urgency critical.
- Clicking an alert notification opens that alert in the app.

5. Packaged installs
- If /usr/share/nightgrid/packaged exists or NIGHTGRID_PACKAGED=1 is set: the Tauri updater never
  checks, downloads or installs; Settings shows "Updates are handled by your system" instead of
  the update controls.

Tests and verification
- Unit tests: link parsing (all three schemes, IPv6, ports, user@, percent-encoding), host
  matching, the JSON shapes of hosts and status (snapshot tests), packaged detection.
- Manual on Plasma 6 Wayland: --hidden at login, a second launch focusing the window, ssh:// from
  Dolphin's location bar or a browser, KRunner-style call of `nightgrid hosts --json`. Say in the
  PR what you ran and what you could not test; do not claim it works otherwise.

Constraints
- No new always-running process, no root, no network listener beyond those that exist and are off
  by default. Keep the security rules in the repo (strict CSP, no IPC from remote webviews).
- Update the README (Linux section) and CHANGELOG.
```

## Not verified

Whether Nightgrid already uses a single-instance plugin was not established; the prompt asks the app-side session to check first. The status data shape is a proposal for the widget, not read from an existing API.
