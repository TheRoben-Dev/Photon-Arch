# photon-winapps

What happens when a `.exe`, `.msi` or `.bat` file is opened from Dolphin or the desktop (M7, D-15).

A dialog names the file and asks what to do. Nothing runs before that, and there is no binfmt registration, so a Windows file never starts by being "executed".

| Choice | What it does |
|---|---|
| Install as an app | Hands the file to Bottles (Flatpak, `com.usebottles.bottles`), which asks for the bottle. Offers to install Bottles from Flathub the first time |
| Run as a game | `umu-run` (Proton) with its own prefix in `/games/<name>/prefix` (or `~/Games` if `/games` is not writable) |
| Run once | `umu-run` with a shared scratch prefix in `~/.local/share/photon-winapps/scratch` |

`.msi` files go through `msiexec /i`, `.bat` through `cmd /c`. Proton runs in a Konsole window that stays open, because the first start downloads Proton and errors would otherwise be invisible.

`/usr/share/applications/kde-mimeapps.list` makes this the default handler in Plasma. A user's own choice in System Settings wins.

## Differences from the plan

- No system `wine`: "run once" also uses Proton through umu, which avoids about 1 GB of 32-bit Wine packages. Easy to add back if something needs it.

## Not verified

Written without a way to run it: the CI checks only that the package builds, installs and that its dependencies resolve. To check on a real install: the dialog appears on double-click, each of the three paths, Bottles' `-e` hand-over from the Flatpak sandbox, and a `.msi`.
