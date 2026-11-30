# photon-gamemode

Game Mode: a full-screen Steam session (gamescope) next to the Plasma desktop (M7, D-06).

```
photon-gamemode switch game      # also "Game Mode" in the application menu
photon-gamemode switch desktop   # leave Game Mode; also Ctrl+Alt+Backspace inside Game Mode, or from a text console (Ctrl+Alt+F3)
photon-gamemode boot game        # start in Game Mode at every boot
photon-gamemode boot desktop     # default
photon-gamemode status
```

## Parts

| Part | Where it comes from |
|---|---|
| The session itself (gamescope, Steam in Deck UI, MangoHud overlay, `steamos-session-select`) | `gamescope-session-cachyos` 1.1.6, vendored from CachyOS with a small patch (`packages/aur-vendored/gamescope-session-cachyos`) |
| "Game Mode" login session with the fallback | `photon-gamemode-session` (this package) |
| Switching and the boot setting | `photon-gamemode`, and the root helper `photon-session-helper` behind a polkit action that asks for no password |

## How switching works

The login manager (Plasma Login Manager, or SDDM) re-reads its autologin settings at every login, but Plasma Login Manager only re-reads the files that existed when it started. So both files below are created empty at boot (`/usr/lib/tmpfiles.d/photon-gamemode.conf`) and are emptied, never deleted. Right after installing the package on a running system, restart once before the first switch. The helper writes two small files in `/etc/plasmalogin.conf.d/`:

- `zz-steamos-autologin.conf`: which session comes next (the same file the vendored session writes).
- `zy-photon-gamemode.conf`: "log this user in again without the greeter". It has content only while Game Mode is in use, or permanently with `boot game`.

1. **Desktop to Game Mode.** The helper sets the next session to Game Mode, then Plasma is asked to log out (applications with unsaved work can still object).
2. **Game Mode starts.** Unless the computer is set to boot into Game Mode, the next session is set back to the desktop at once. So "Switch to Desktop", a crash and a power cut all lead to the desktop.
3. **Back on the desktop.** A user service removes the automatic re-login, so logging out of Plasma shows the greeter as usual.

Switching needs no autologin choice at install time: the helper names the calling user for the one re-login. With `boot game`, that user is logged in automatically at every boot, since Game Mode has no greeter.

## Fallback

If gamescope does not come up (driver problem, missing Vulkan), the session ends, the next login is the desktop, and a notification says that Game Mode did not start. A start that hangs is caught at the next attempt through a marker in `~/.local/state/photon-gamemode/`.

## Changes to the vendored session

- It no longer deletes the least recently used games when less than 500 MB is free (SteamOS behaviour). It only warns.
- `steam-set-session`, which any local user can run as root, rejects session names that could add lines to the login manager's configuration.
- No dependency on `jupiter-hw-support` (Steam Deck hardware scripts).

## Decky Loader

On by default (D-33). The session makes `~/homebrew` and Steam's `.cef-enable-remote-debugging` file, then asks the helper to start `plugin_loader.service` (package `decky-loader`) for its user, and stops it when Game Mode ends. `photon-gamemode decky off` switches it off; the desktop then offers to turn it back on at each login until answered with "Keep it off".

## Security notes

The helper also starts Decky Loader for the caller without a password. Decky runs as root and loads plugins from `~/homebrew/plugins`, so this gives the user's programs a way to root. See `packages/aur-vendored/decky-loader/README.md`.

The polkit action allows any local user, because the callers are user services and the session start, which polkit does not treat as an active session. The helper therefore accepts only three fixed words, requires the caller to have a login session on this computer's screen, and can only ever name the caller as the autologin user.

## Verified, and not

Verified in the CI install test (`ci/vm/gamemode.sh`): the stack installs, the helper refuses bad input, switching leaves Plasma and enters the Game Mode session without a password, and the desktop is back afterwards with normal login settings (through "Switch to Desktop" if gamescope starts in the VM, through the fallback if not).

Not verified without a GPU: Steam's Game Mode UI, performance, controllers, HDR and VRR, NVIDIA. See the hardware checklist in `docs/testing.md`.
