# Packaged-app contract (all apps)

Status: written 2026-11-30 for batch 2 of the app integration (proposal: the "Photon Orchestrator: app integration proposal" doc). Each per-app prompt below includes the parts of this contract that the app does not meet yet, so each one can be run on its own.

Photon Orchestrator builds the apps into Plasma (KRunner, global shortcuts, Dolphin menus, notifications, widgets) through small, stable command-line and D-Bus surfaces. Read from the apps' default branches on 2026-11-30.

| Rule | Nightgrid | Lightcone | Savefile | Luma Modman | Scanline |
|---|---|---|---|---|---|
| Honours `/usr/share/<app>/packaged` | Requested | Requested | Yes (0.54.0) | To check | To check |
| Start hidden or in the background | No (`--hidden` requested) | n/a | `--background` | n/a | n/a |
| Actions forwarded to a running instance | No | Yes (open items) | Yes (`--save-clip` and others) | `nxm` | No |
| `--json` for the lists the OS shows | No | No | No | No | No |
| Notifications carry the `desktop-entry` hint | To check | n/a | To check | n/a | n/a |

## The contract

1. **Packaged installs.** If `/usr/share/<app>/packaged` exists or `<APP>_PACKAGED=1` is set: no in-app updater, nothing written to the install directory, "Updates are handled by your system" where the update controls were.
2. **Actions reach the running copy.** A command-line action (open this, do that) is forwarded to the running instance, which acts and comes to the front when the action shows something; the command exits 0. With no instance running, actions that need one exit non-zero with a one-line message, and actions that show something start the app.
3. **Machine-readable lists.** Every list the OS shows (games, hosts, library items, status) has a `--json` form: one JSON document on stdout, UTF-8, stable field names documented in the README, exit 0 with `[]` when empty. It must not start the UI, open a window, take the single-instance lock, or touch the network, and should answer in under a second from the app's own data.
4. **Notifications.** Desktop notifications set the `desktop-entry` hint to the app's desktop file id and use the app's icon name, so Plasma groups them under the app and lets the user configure them per app.
5. **Desktop file and icons** ship in the release with stable ids, and the desktop file lists the MIME types and URL schemes the app handles.
