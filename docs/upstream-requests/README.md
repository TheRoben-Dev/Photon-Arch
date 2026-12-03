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
| Savefile | Wayland capture and hotkeys, see [savefile.md](savefile.md). **Done in 0.54.0** (gpu-screen-recorder backend, packaged marker, desktop entry and AppStream in the release), read from the tag on 2026-11-29 | Recording does not work on Plasma Wayland or in gamescope | High |
| Savefile | Linux release naming and binary name `savefile` | Avoids a package that installs `Cnema` under a different name | Low |
| Lightcone | Open a file or URL from the command line, packaged-install switch, NVDEC, desktop entry and AppStream: see [lightcone.md](lightcone.md). Prompt handed to Roben 2026-11-29 | Needed to register it as the default handler for video and audio files | High |
| Lightcone | NVDEC in the bundled libmpv, or confirm `LIGHTCONE_LIBMPV` with the system libmpv is supported | Hardware decoding on NVIDIA; the policy is VA-API first | Medium, test at M8 |
| Nightgrid Node | None. Not packaged (see app-integration.md) | | |

## App integration, batch 2 (2026-11-30)

Building the apps into Plasma beyond packaging. Shared rules in [integration-contract.md](integration-contract.md); one prompt per app: [nightgrid.md](nightgrid.md), [lightcone-integration.md](lightcone-integration.md), [savefile-integration.md](savefile-integration.md), [luma-modman.md](luma-modman.md), [scanline.md](scanline.md). Handed to Roben 2026-11-30.
