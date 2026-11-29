# Upstream requests

The app repos are read-only for this project. Changes an app needs for distro integration are written up here as proposed patches or issue text, one file per app. This index is the M0 summary. The per-app files are written at M5, after Roben agrees with the list.

| App | Request | Why | Priority |
|---|---|---|---|
| All | Packaged-install switch: if `/usr/share/<app>/packaged` exists or `<APP>_PACKAGED=1` is set, hide the in-app updater and never write to the install directory | pacman owns the files; updates come from the distro repo | High |
| All | Ship a `.desktop` file, a scalable icon and AppStream `metainfo.xml` in the release artifact | First-class entries in the launcher and Discover without distro-side copies | Medium |
| Nightgrid | `--hidden` start flag (start in the tray with no window) | Autostart to tray | High |
| Nightgrid | Optional system-wide default settings file | Ship defaults such as `update_check = false` without touching user data | Low |
| Luma Modman | Document or add `luma steam-add` behaviour for a system install path | Stable Steam launch options at `/opt/luma/luma` | Medium |
| Scanline | Update the README to match the multi-emulator state | Accurate AppStream description | Low |
| Savefile | Wayland screen capture (portal ScreenCast + PipeWire, or `gpu-screen-recorder`) instead of `x11grab` | Recording does not work on Plasma Wayland or in gamescope | High, blocks default install |
| Savefile | Linux release naming and binary name `savefile` | Avoids a package that installs `Cnema` under a different name | Low |
| Lightcone | None. The repo has no code yet | | |
| Nightgrid Node | None. Not packaged (see app-integration.md) | | |
