# App integration

Analysis of the six linked app repos, read on 2026-11-29 from their default branches (shallow clones, read-only). Nothing was pushed to them. Proposed upstream changes are in [`upstream-requests/`](upstream-requests/).

The distro is Photon Orchestrator, with the package and repo prefix `photon` (D-01).

## Summary

| App | What it is | Stack | Linux release artifact today | Package | In default install |
|---|---|---|---|---|---|
| Nightgrid | Homelab command center over SSH | Tauri 2, Rust, Svelte 5, Go sidecar | `.deb`, `.rpm`, AppImage on GitHub Releases | `nightgrid-bin` | Yes |
| Lightcone | Controller-first media hub (local, Jellyfin, Plex) | Godot 4.7.2 (.NET 8), embedded libmpv | `Lightcone-linux-x86_64.tar.gz` + `SHA256SUMS` (test builds so far) | `lightcone-bin` | Yes |
| Luma Modman | Controller-first mod manager | Godot 4.7.2 (.NET 8) | `Luma-linux-x86_64.tar.gz` + `SHA256SUMS` | `luma-modman-bin` | Yes (gaming) |
| Scanline | Controller-first emulator frontend | Godot 4 (.NET), C++ Vulkan layer | `Scanline-linux-x86_64.tar.gz` + `SHA256SUMS` | `scanline-bin` | Yes (gaming) |
| Savefile (repo `Cnema`) | Game clip recorder and library | Avalonia 11, .NET 8, libVLC, ffmpeg | `Savefile-v<ver>-linux-x64.tar.gz` on `Cnema-releases` | `savefile-bin` | Yes, with interim capture through `gpu-screen-recorder` (D-16) |
| Nightgrid Node | Optional server-side agent for Nightgrid | Rust, static musl | `nightgrid-node-<ver>-x86_64-linux` binary | None (recommended) | No |

All six repos are public and MIT licensed, so CI needs no access token to fetch release artifacts (D-12).

Three findings change the brief's assumptions and need Roben's input:

1. **Lightcone** had no code at the first read. Its source landed later the same day and is analyzed below: it is the media player, so the brief's Lightcone items apply to it.
2. **Cnema is not a media player.** It is Savefile, a clip recorder. It should not become the default video handler. Its Linux screen capture uses ffmpeg `x11grab`, which does not capture a Plasma Wayland session. A fix is in progress app-side (see `upstream-requests/savefile.md`).
3. **Every app updates itself in place.** A file owned by pacman must not be rewritten by the app. Each app needs a way to turn its updater off when it is installed from a package. Until then the packages work, but the in-app updater has to be neutralized in the package or by a default setting.

## Cross-cutting rules

- **`-bin` packages from release artifacts**, pinned by version and `sha256sums`. No Tauri or Godot builds in distro CI.
- **Install location.** Nightgrid follows its `.deb` layout under `/usr`. The Godot and .NET apps are self-contained trees and go to `/opt/<app>/` with a launcher in `/usr/bin`.
- **Desktop entry, icon and AppStream** metainfo are written in the distro package when upstream does not ship them, and requested upstream so they can move there.
- **Self-update off for packaged installs.** Requested upstream as one convention for all apps: if `/usr/share/<app>/packaged` exists (or `<APP>_PACKAGED=1` is set), hide the updater and never write to the install directory.
- **Defaults** ship in `/etc/skel` or `/usr/share/photon/defaults`. No personal data, hosts or tokens.
- **NVIDIA and WebKitGTK.** Only Nightgrid uses WebKitGTK. No system-wide `WEBKIT_DISABLE_DMABUF_RENDERER`.

## Nightgrid

**What it is.** Desktop app for managing a homelab over SSH: terminals, SFTP, Docker, monitoring, services, Proxmox, alerts, and a local LLM helper (DRIFT, llama.cpp). Version 1.27.1 at the time of reading.

**Stack.** Tauri 2, Rust core (`core/`, `app/`, `llm/`), Svelte 5 + TypeScript UI, and a Go sidecar `nightgrid-tailnet` built on `tailscale.com` (tsnet, userspace). App identifier `dev.nightgrid.Nightgrid`, binary `nightgrid`.

**Build and release.** GitHub Actions builds `deb,rpm,appimage` on `ubuntu-latest`, plus macOS and Windows. Releases carry `Nightgrid_<ver>_amd64.deb`, `Nightgrid-<ver>-1.x86_64.rpm`, `Nightgrid_<ver>_amd64.AppImage` and a signed `latest.json` for the Tauri updater. Checked: the 1.27.1 `.deb` and `.rpm` URLs return 200. Upstream decision D-061 deliberately skips Flatpak and AUR, so the distro package is the only pacman path.

**Runtime dependencies (Arch names, from the README's Arch line and Tauri's needs).** `webkit2gtk-4.1`, `gtk3`, `libayatana-appindicator` (tray), `librsvg`, `openssl`, `dbus`, plus a Secret Service provider for the keychain (KWallet's Secret Service interface on Plasma). Exact `depends` are confirmed at M5 by running `namcap` and `ldd` on the unpacked `.deb`.

**Integration.**

- Package `nightgrid-bin` repackages the `.deb`: `/usr/bin/nightgrid`, the `nightgrid-tailnet` sidecar, the Tauri-generated desktop entry and icons. Add AppStream metainfo in the package.
- **NVIDIA: already handled upstream.** `app/src/platform.rs` sets `WEBKIT_DISABLE_DMABUF_RENDERER=1` at startup when `/proc/driver/nvidia/version` exists, with `NIGHTGRID_FORCE_DMABUF` and `NIGHTGRID_DISABLE_DMABUF` overrides. The distro adds no wrapper. Verify on real hardware at M8.
- **Autostart to tray.** The app has `tray_enabled` and `close_to_tray` settings but no start-hidden flag and no launch-at-login setting. Upstream request: a `--hidden` flag. The distro ships a user-toggleable XDG autostart entry (`/etc/xdg/autostart/`, overridable per user) that uses the flag once it exists.
- **Pinned in the panel** through the Plasma default layout in `photon-theme` / `photon-settings`.
- **Updater.** The Tauri updater targets the AppImage on Linux. Upstream request: disable it for packaged installs. Interim: ship a default setting with `update_check` off, if the settings store allows a system default (to check at M5).
- **Tailscale.** The built-in tailnet client is userspace and separate from the system `tailscale` package. They can coexist. The distro installs system Tailscale but does not join it.
- **DRIFT** runs on CPU on Linux. The 2.5 GB model is downloaded by the user on demand, never by the package.

**Design system.** Nightgrid is the source of truth for the theme. Tokens live in `ui/src/lib/theme/themes.ts` (source of truth) and `ui/src/styles/tokens.css` (first-paint copy, kept in sync by a test).

| Token | Value | | Token | Value |
|---|---|---|---|---|
| `bg-0` | `#07080B` | | `accent` | `#F3E600` |
| `bg-1` | `#0D0F14` | | `cyan` | `#00E5FF` |
| `bg-2` | `#141821` | | `magenta` | `#FF2A6D` |
| `line` | `#1F2633` | | `danger` | `#FF003C` |
| `text-0` | `#E6EDF3` | | `ok` | `#2BFF88` |
| `text-1` | `#8B98A9` | | `warn` | `#FF9F1C` |
| `on-accent` | `#07080B` | | `mint` | `#BDF5EC` |

- Typography: mono `JetBrains Mono`, display `Rajdhani`, icon glyphs from Symbols Nerd Font Mono. Sizes 11, 12, 13, 16, 22 px. Label tracking `0.14em`.
- Geometry: chamfer 10 px and 6 px, minimum hit target 28 px, spacing scale 2, 4, 6, 8, 10, 12, 16, 24 px.
- Motion: 120, 160, 200 ms with `cubic-bezier(0.2, 0.8, 0.2, 1)`. All durations go to 0 with reduced motion. Glow effects can be switched off.
- Alternative themes in the app: `ice`, `bloodline`, `custom`. The distro generates from `nightgrid` and can generate variants from the same script later.
- Font licenses: JetBrains Mono and Rajdhani are OFL 1.1, Symbols Nerd Font is MIT (license file is in the Nightgrid repo). All three allow redistribution. License files get bundled in `photon-theme` at M4.

## Lightcone

Re-read on 2026-11-29 after the source landed on `main` (0.12, test builds).

**What it is.** A controller-first media hub: movies, shows and music from local folders and from Jellyfin or Plex, played through an embedded libmpv. Controller mode for Game Mode and TVs, desktop mode elsewhere, picked automatically. The repo also holds Lightcone Server (a headless Jellyfin plus companion, installed with Docker on a separate Ubuntu or Debian machine), and TV clients for Samsung Tizen and Android TV. Only the native app concerns the distro.

**Stack.** Godot 4.7.2 .NET 8, the same foundation as Luma Modman: `Lightcone.App` (Godot), `Lightcone.Core`, `Lightcone.Host`, `Lightcone.Playback` (libmpv binding through mpv's render API, drawn into a Godot texture on an EGL context), and a CLI `lightcone`.

**Build and release.** `ci.yml` builds the native app. Stable releases are tagged `v<version>` and test builds `v<version>-test.<run>` (pre-releases). `tools/release/package.sh` produces `Lightcone-linux-x86_64.tar.gz` (a `Lightcone/` folder with `Lightcone.x86_64`, `lightcone`, `steam-art/`, `install.sh`) and `SHA256SUMS`. `install.sh` installs to `~/Applications/Lightcone`, writes a desktop entry and adds a Steam shortcut. Updates install in-app with one-step rollback. Server and TV releases use other tags, which the package must ignore.

**Runtime dependencies.** .NET and libmpv are bundled (an LGPL build: mpv with `-Dgpl=false`, FFmpeg LGPL v3, libplacebo; notices in `tools/libmpv/NOTICE.txt`). A different libmpv can be selected with `LIGHTCONE_LIBMPV=<path>`. Needs GL/EGL drivers, and VA-API drivers for hardware decoding on AMD and Intel.

**Integration.**

- Package `lightcone-bin`: tree in `/opt/lightcone/`, `/usr/bin/lightcone` launcher, desktop entry, icon, AppStream metainfo. The package `license` lists MIT plus the LGPL components, and ships `NOTICE.txt`. Pin a specific `v*` tag and checksum. Until a stable `v*` release exists, the package tracks a named test build and lives in the testing channel only.
- **Default media handler.** It is a player, so the brief's plan applies: register it for video and audio MIME types. Blocker: no way was found to hand it a file or URL on the command line (`--open=` only opens a settings screen). Upstream request: `lightcone <file-or-URL>` plays it, in a running instance if there is one. Until then a stock player (proposal: Haruna or mpv) stays the default handler and Lightcone is the library and couch app.
- **Game Mode.** `lightcone steam-add` adds the Steam shortcut with artwork. Run it from the first-login migration, as for Luma and Scanline. Controller mode is selected automatically in Game Mode.
- **NVIDIA hardware decoding.** The hwdec policy asks for VA-API first, and the bundled libmpv is built with automatic features off, with no NVDEC or CUDA option visible in `tools/libmpv/build.sh`. On the NVIDIA desktop this likely means CPU decoding. Two options, to test at M8 with `Lightcone --bench`: point the launcher at Arch's own libmpv (`LIGHTCONE_LIBMPV=/usr/lib/libmpv.so.2`, package `mpv`, which supports NVDEC), or request NVDEC in the bundled build. The first needs no app change but swaps an LGPL-only build for Arch's GPL build, which is fine for a system package.
- **Pinned** next to Nightgrid in the panel, and present in the default Steam library through the shortcut.
- **Updater.** Same packaged-install switch as the other apps.
- **Lightcone Server** is not installed on the desktop. It targets a separate server and manages Docker itself. Nightgrid is the tool for looking after that machine.

## Luma Modman

**What it is.** A mod manager for Steam, Heroic, Lutris and Flatpak game installs with a controller layout and a desktop layout. Version 0.24.0.

**Stack.** Godot 4.7.2 .NET (`Luma.App`), .NET 8 libraries (`Luma.Core`, `Luma.Host`) and a CLI (`Luma.Cli`, binary `luma`).

**Build and release.** One CI workflow exports the Linux and Windows builds. `tools/release/package.sh` produces `Luma-linux-x86_64.tar.gz` (a `Luma/` folder with `Luma.x86_64`, `luma`, `steam-art/`, `install.sh`) and `SHA256SUMS`. `install.sh` copies to `~/Applications/Luma`, writes a desktop entry in `~/.local/share/applications`, and runs `luma steam-add`. Updates install in-app with rollback.

**Runtime dependencies.** The .NET runtime is bundled in the Godot export. Needs Vulkan or GL drivers, and `protontricks` for adding Windows runtimes to prefixes (package source to verify at M5; vendor it if it is AUR-only). Archive unpacking is built in since 0.24.0.

**Integration.**

- Package `luma-modman-bin`: tree in `/opt/luma/`, `/usr/bin/luma` and `/usr/bin/luma-modman` launchers, desktop entry, icon, AppStream, and an `x-scheme-handler/nxm` registration that calls `luma nxm %u`.
- **Stable path matters.** Luma writes its absolute path into Steam launch options (`"<path>/luma" run -- %command%`). A fixed `/opt/luma/luma` is better than the per-user path for this.
- **Game Mode.** `luma steam-add` adds the Steam shortcut with artwork. Run it from the first-login migration when Steam has a user config, never from the package install.
- **Updater.** Needs the packaged-install switch. `/opt/luma` is root-owned, so the in-app updater would fail rather than corrupt anything, but it should be hidden.

## Scanline

**What it is.** A controller-first frontend for emulators. The README still describes it as an Eden (Switch) frontend in pre-alpha, but the source has backends for Eden, PCSX2, DuckStation, mGBA, melonDS, RPCS3 and xemu, and the version is 0.13.3. Formerly "Eden Deck".

**Stack.** Godot 4 .NET app (`EdenDeck.App`), .NET libraries per backend, a headless launcher (`scanline`), and a C++20 Vulkan layer (`VK_LAYER_SCANLINE_overlay`) for the overlay and CRT effect. The release bundles `lsfg-vk` (GPL-3.0, with source tarball published alongside).

**Build and release.** `release.yml` builds and publishes `Scanline-<ver>-linux-x86_64.tar.gz`, an unversioned `Scanline-linux-x86_64.tar.gz`, `SHA256SUMS`, and `install.sh` (installs to `~/Applications/Scanline`, adds a menu entry and `~/.local/bin/scanline`). The release job pulls licensed 3D models from a private repo, which only affects upstream CI, not the distro.

**Runtime dependencies.** .NET bundled. Vulkan loader and drivers. Emulators are downloaded and managed by the app itself. Scanline never ships keys, firmware or games, and the distro must not either.

**Integration.**

- Package `scanline-bin`: tree in `/opt/scanline/` (including `vulkan/`), `/usr/bin/scanline`, desktop entry, icon (`scanline.svg`), AppStream. Use the versioned tarball and pin its checksum.
- **Vulkan layers stay private.** The layer manifests use relative paths and are enabled by the app per launch. Do not install them into `/usr/share/vulkan/` where they would load into every Vulkan program.
- **GPL-3.0 component.** The package must ship the lsfg-vk license and `SOURCE.txt`, and the package `license` array must list both MIT and GPL-3.0-only.
- **Game Mode.** Works best started from Steam for controller input. Add the Steam shortcut from the first-login migration, like Luma. Per-game shortcuts are created by the app.
- **Updater.** Same packaged-install switch.

## Savefile (repo `Cnema`)

**What it is.** A game clip recorder and local clip library with trimming, captions, montage, search and backup. Renamed from Cnema at v0.22, with the repo, binary and release mirror still using the old name. Version 0.53.0.

**Stack.** Avalonia 11 on .NET 8, self-contained publish. LibVLCSharp for playback, bundled ffmpeg in `tools/`, Whisper.net and ONNX Runtime for optional local models.

**Build and release.** `scripts/package.sh linux-x64 <ver>` produces `Savefile-v<ver>-linux-x64.tar.gz` (a `Cnema/` folder). Releases are published to a separate public repo, `TheRoben-Dev/Cnema-releases`. That repo is reachable over git from here, but its release page was blocked by this environment's proxy, so asset names are taken from the packaging script and need a check at M5.

**Runtime dependencies.** System libVLC (`vlc` or the split `libvlc` package on Arch, to verify at M5) and its plugins. ffmpeg and libgomp are bundled. `xdg-utils`.

**Integration.**

- Package `savefile-bin`: tree in `/opt/savefile/`, `/usr/bin/savefile`, desktop entry named "Savefile", icon from `packaging/cnema.svg`, AppStream.
- **Capture on Wayland is the blocker.** `CaptureProbe.cs` selects `x11grab` on Linux. On Plasma Wayland that records only XWayland content or a black frame, and it does not work inside the gamescope session. Upstream request: capture through the xdg-desktop-portal ScreenCast + PipeWire path, or by driving `gpu-screen-recorder` (packaged in Arch `extra`). Until that lands, the library, editing and playback features work, and recording does not. Recommendation: build the package at M5, keep it out of the default install until capture works.
- **Autostart.** The app writes its own `~/.config/autostart/cnema.desktop` with `--background` when the user enables it. Leave that to the app; the distro ships no autostart entry for it.
- **Not a default handler.** Do not register it for video MIME types.
- **Updater.** Same packaged-install switch.

## Nightgrid Node

**What it is.** An optional agent for servers that Nightgrid manages. It records metrics, uptime and events while the app is closed and hands them over when the app reconnects. Version 0.45.0. It includes a second binary, `nightgrid-hub`.

**Stack and release.** Rust workspace, static musl binaries for five architectures, published as `nightgrid-node-<ver>-<arch>-linux` with a manifest, checksums and optional minisign signatures. Installation is `sudo ./nightgrid-node-… install`, which copies itself to `/usr/local/bin`, creates a system account with `systemd-sysusers`, writes `/etc/nightgrid-node/config.toml` and its units, and is normally driven by the Nightgrid app over SSH. It also upgrades itself with checksum verification and automatic rollback.

**Integration.** Recommendation: **do not package it and do not install it by default.** It is meant for servers, the desktop is the machine running the app, and its self-install and self-upgrade model would conflict with pacman ownership. If Roben wants this desktop monitored from another device, Nightgrid can install the node here over SSH exactly as on any other host, into `/usr/local/bin`, which is outside pacman's tree. The firewall and sshd defaults in `photon-settings` should not block that.

## State at M5 (2026-11-29)

Checked against the release artifacts themselves, downloaded and unpacked.

| Package | Version | Installed by | Notes |
|---|---|---|---|
| `nightgrid-bin` | 1.27.1 | `photon-desktop` | From the `.deb`: `/usr/bin/nightgrid`, `nightgrid-tailnet`, `Nightgrid.desktop`, icons. `ldd` shows no OpenSSL; depends are WebKitGTK 4.1, GTK 3, libayatana-appindicator, D-Bus. No updater switch upstream yet |
| `lightcone-bin` | 0.12.0-test.83 | `photon-desktop` | `/opt/lightcone`, launchers `lightcone` (CLI) and `lightcone-app`. Tracks a test build: there is no stable release. No updater switch and no file argument upstream yet |
| `savefile-bin` | 0.54.0 | `photon-desktop` | `/opt/savefile`. The release ships its own launcher, desktop entry, icon and AppStream file, reads `/usr/share/savefile/packaged`, and records through `gpu-screen-recorder` on Wayland |
| `luma-modman-bin` | 0.25.2 | Nothing yet (M7, `photon-gaming`) | `/opt/luma`, launchers `luma` (CLI, the path Steam launch options use) and `luma-modman`, `nxm` link handler |
| `scanline-bin` | 0.13.3 | Nothing yet (M7, `photon-gaming`) | `/opt/scanline`, Vulkan layers kept private, lsfg-vk licence and source pointer shipped |

Not verified yet: that each app starts on the installed system (needs a look at a screen), and Savefile recording on real hardware.

## Follow-ups for M5

- Confirm `depends` for each package with `namcap` and `ldd` on the real artifacts.
- Confirm the Arch package names for libVLC and `protontricks`.
- Confirm Savefile's release asset names on `Cnema-releases`.
- Write `docs/upstream-requests/<app>.md` in full once Roben agrees with the requests summarized in [`upstream-requests/README.md`](upstream-requests/README.md).

## photon-apps (2026-12-04)

`photon-apps` (in `photon-integrations`) is the one desktop-facing surface over Roben's apps. Control Center's Photon apps page reads it, and panel widgets and scripts may too. It runs as the user, never asks for a password, and never starts an app.

| Command | What it does |
|---|---|
| `photon-apps status [--json]` | Every app: version, running, live state, this user's switches |
| `photon-apps set nightgrid.autostart on\|off` | Nightgrid in the tray from login. Writes the same `~/.config/autostart/dev.nightgrid.Nightgrid.desktop` override that Nightgrid's own "Start at login" switch writes |
| `photon-apps set lightcone.player on\|off` | Video and music open in Lightcone (Photon's default) or in Haruna. Only the user's lines for those types in `~/.config/mimeapps.list` change |
| `photon-apps steam-add lightcone\|luma\|scanline` | Adds the app to Steam again, the next time Steam is closed |
| `photon-apps tunnel start\|stop <id>` | Starts or stops a saved Nightgrid tunnel (needs Nightgrid running) |

`status --json` fields (version 1; new fields may be added, none renamed or removed without a new `version`):

| Field | Meaning |
|---|---|
| `version`, `at` | Format version (1) and Unix time of the reading |
| `apps[].id` | `nightgrid`, `lightcone`, `savefile`, `scanline`, `luma`, `screening` |
| `apps[].name`, `package`, `desktop` | Display name, pacman package, desktop file id |
| `apps[].installed`, `version`, `running` | From pacman and the user's processes |
| `apps[].live` | The app's own state, or `null` when it gave none within 4 s. Nightgrid: `hosts` (`up`, `down`, `unknown`, `total`, `list[]` of `id`, `name`, `state`), `alerts` (`active`, `critical`, `latest[]`), `tunnels[]` (`id`, `label`, `running`). Savefile: its `savefile status --json` as is. Scanline: `games`, `systems` (count per system), `lastPlayed`. Luma: `games`, `moddable`, `stores` |
| `apps[].settings` | Nightgrid `autostart`, Lightcone `player` (booleans) |
| `apps[].steam` | Lightcone, Luma, Scanline: `added`, `at` (when Photon added it to Steam) |

Defaults that go with it (`/etc/xdg/mimeapps.list` in `photon-desktop`): video and music open in Lightcone, with Haruna as the fallback; disc images (`.iso`) open in Ark, never in Scanline (Roben, 2026-11-30). KRunner shows each Nightgrid host as up or down and starts or stops saved tunnels ("tunnel grafana").
