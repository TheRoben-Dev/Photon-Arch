# Decisions

ADR-style log. Every entry at M0 has status **Proposed**: it is a recommendation waiting for Roben's review. After review each becomes Accepted, Changed or Rejected, with the date.

## How state was verified

Brief rule 4: verify, don't assume. Checks were made on **2026-11-29**. Each entry lists what was checked and how.

- **Checked (page)**: the package or news page on archlinux.org was read.
- **Checked (source)**: the upstream git repository was cloned and read.
- **Checked (search)**: a web search result showed the package page and version, but the page itself was not read.
- **Not verified**: stated from prior knowledge. Must be checked before the milestone that relies on it.

Limits of this environment: `aur.archlinux.org` and `wiki.archlinux.org` refused automated reads, and Arch mirrors are not reachable from the build sandbox, so AUR package details and wiki content are **not verified** here. No package was installed or run. Everything below is desk research.

| Fact | Result | How |
|---|---|---|
| `shairport-sync` in `extra` | 5.0.4-4, depends on `nqptp`, `libpipewire`, `avahi`, `ffmpeg` (AirPlay 2 build with PipeWire backend) | Checked (page) |
| `nqptp` in `extra` | 1.2.8-1 | Checked (page) |
| `umu-launcher` in `multilib` | 1.4.4-1 | Checked (page) |
| `plasma-login-manager` | 6.8.3-1 in `extra-testing`, so it is packaged by Arch | Checked (page) |
| NVIDIA packaging | News of 2025-12-20: `nvidia` → `nvidia-open`, `nvidia-dkms` → `nvidia-open-dkms`, `nvidia-lts` → `nvidia-lts-open`; Pascal and older need `nvidia-580xx-dkms` from the AUR | Checked (page) |
| PipeWire RAOP sink | Man page for 1.6.12: PCM only, UDP or TCP, encryption `none`, `RSA` or `auth_setup`; no AirPlay 2 mention | Checked (page) |
| UxPlay | 1.74 upstream, active (commit 2026-11-28). Legacy ports TCP 7000, 7001, 7100 and UDP 6000, 6001, 7011; `-p n` moves them. Does not do AirPlay 2 multi-room audio | Checked (source) |
| `uxplay` on Arch | AUR (`uxplay`, `uxplay-git`), not in official repos | Checked (search) |
| ChimeraOS `gamescope-session` | Active, last commit 2026-01-06 | Checked (source) |
| ChimeraOS `gamescope-session-steam` | Last commit 2024-12-05. `steamos-session-select` delegates to `/usr/lib/os-session-select` when present | Checked (source) |
| CachyOS `gamescope-session` | Last commit 2026-11-27, tag 1.1.6, supports SDDM and Plasma Login Manager autologin switching | Checked (source) |
| `gamescope-session-git`, `gamescope-session-steam-git` | AUR | Checked (search) |
| CachyOS packaging | `CachyOS-PKGBUILDS` has `limine`, `cachyos-snapper-support`, `nvidia/nvidia-580xx`, `handheld`, `umu-launcher`, `chwd`, `cachyos-calamares` | Checked (source) |
| `limine-snapper-sync`, `limine-mkinitcpio-hook` | AUR, and `limine-snapper-sync` is in the CachyOS repo | Checked (search) |
| `ananicy-cpp` in `extra` | 1.2.0-1 | Checked (search) |
| `gpu-screen-recorder-ui` in `extra` | 1.11.6-1 | Checked (search) |
| Everything else (Bottles, ProtonPlus, Calamares, grub-btrfs, paru, fonts, PackageKit guidance, shairport-sync ports and MPRIS, Plasma Login Manager features) | | Not verified |

---

## D-01 · Distro name and slug

**Status:** Accepted 2026-11-29 (Roben).

**Decision.** The distro is **Photon Orchestrator**. Slug and package prefix: `photon`. Repos: `[photon]`, `[photon-testing]`, `[photon-dev]`. Paths: `/usr/share/photon/`, `/etc/photon/`. `ID=photon-orchestrator` in os-release, so it cannot be confused with VMware's Photon OS (`ID=photon`).

**Notes.** The name contains no "Arch" and uses no CD Projekt Red material. The prefix `photon` was chosen by Claude as the short form; changing it later is a mechanical rename plus one migration. "Photon OS" is an existing VMware distribution, so the full name "Photon Orchestrator" is always used in user-facing text. No trademark search has been done.

## D-02 · CachyOS repos or pure Arch

**Status:** Proposed.

**Options.** (a) Pure Arch `core`/`extra`/`multilib` plus `[photon]`. (b) Add the CachyOS repos above Arch as CachyOS intends, with x86-64-v3/v4 picked by the installer. (c) Pure Arch, and vendor only the specific CachyOS packages wanted into `[photon]`.

**Recommendation.** **(a) for v0.1, with (c) for individual packages.** Reasons: CachyOS repos override `core` packages (pacman, glibc builds, mesa) and add a second rolling source that the upgrade acceptance test cannot control; v3/v4 packages need the ISO and VM path to stay on baseline, which doubles the test matrix; the measurable gaming gain from v3 userland is small next to the kernel and scheduler. Vendoring single packages (for example `limine-snapper-sync`) keeps one trust root. Re-evaluate after v0.1 as an opt-in "performance repos" switch in the installer, with CPU detection.

**Consequence.** No `linux-cachyos` unless it is built in our CI (see D-03).

## D-03 · Default kernel

**Status:** Proposed.

**Recommendation.** **`linux-zen` default, `linux-lts` fallback**, both from official repos, both with headers. NVIDIA uses **`nvidia-open-dkms`** so one driver package covers both kernels (the prebuilt `nvidia-open` only matches `linux`, `nvidia-lts-open` only `linux-lts`). The legacy path uses the 580xx DKMS package (D-02 (c), vendored).

**Alternative.** `linux-cachyos` gives BORE/sched-ext defaults and is the brief's first suggestion. It needs D-02 (b), or a kernel build in our CI on every release. Not worth it before the rest works. Revisit with D-02.

**Cost.** DKMS builds on every kernel or driver update add a few minutes to updates and are a failure point. The upgrade acceptance test covers it, and the LTS entry plus snapshots are the fallback.

## D-04 · Bootloader

**Status:** Proposed.

**Options.** (a) **Limine** + `limine-snapper-sync` + `limine-mkinitcpio-hook` (AUR, vendored). (b) **GRUB** + `grub-btrfs` (official repos).

| | Limine | GRUB |
|---|---|---|
| Snapshot entries | Synced by `limine-snapper-sync`, the path CachyOS ships by default | `grub-btrfs` regenerates a submenu; read-only snapshot boot needs its overlay hook |
| Theming | Wallpaper, colours, font. Limited layout control | Full graphical themes |
| Packages | Two AUR packages to vendor | All official |
| Config model | One small `limine.conf`, entries generated per kernel | `grub-mkconfig`, slower and more fragile |
| Firmware | UEFI and BIOS | UEFI and BIOS |

**Recommendation.** **Limine.** Cleaner snapshot integration and a simple config that suits drop-in ownership. The theming limit is acceptable: a dark wallpaper with the grid and token colours matches Nightgrid. The cost is two vendored AUR packages, pinned and rebuilt in our repo. UEFI only for v0.1 (the desktop and UTM both use UEFI).

**Checked at M3 (source and CI build).** `limine-mkinitcpio-hook` 1.41.0 (provides `limine-entry-tool`; depends on `limine`, `mkinitcpio`, `efibootmgr`) and `limine-snapper-sync` 1.33.1 (depends on `limine`, `snapper`, `btrfs-progs`, `libnotify`). Both are Java tools compiled to native binaries with Gradle and GraalVM, so they need the network at build time; they build in our CI in about 3 minutes and are cached. The AUR is readable through its GitHub mirror (`github.com/archlinux/aur`, one branch per package). Upstream recommends a FAT32 boot partition of 4 GiB or more because every bootable snapshot keeps its kernel and initramfs there; the installer creates that. Restore method: `replace` (upstream default).

**Verified at M3 (CI run 46303915006, QEMU with KVM, UEFI).** After an update with pre and post snapshots and a deliberately broken desktop, the pre-update snapshot boots read-only from Limine (root is an overlay over the snapshot), `limine-snapper-sync --restore` replaces `@` with it and keeps the broken system as a new snapshot, and the next normal boot runs the old version with the desktop up. Two things learned: the restore tool is interactive (choice, a description, then a reboot question) and has no unattended mode, and in a snapshot boot `systemd-remount-fs.service` fails, which is expected for a read-only root.

**Not verified.** Choosing the snapshot by hand in the menu (the test sets Limine's default entry instead of pressing keys), and booting the LTS entry.

## D-05 · Display manager

**Status:** Changed 2026-11-29 at M2. Was "SDDM for v0.1".

**Decision.** **Plasma Login Manager** (`plasma-login-manager`, service `plasmalogin.service`).

**Why it changed.** Checked on archlinux.org on 2026-11-29: `plasma-login-manager` 6.8.3-1 is now in `extra` (it was in `extra-testing` at M0), and `plasma-meta` 6.8-1 depends on it. `plasma-meta` no longer depends on SDDM; `sddm-kcm` is only optional. SDDM 0.21.0-7 was last built in May 2026 and still pulls in `xorg-server`. Staying on SDDM would mean shipping two login managers and an X server for the greeter, against what Plasma and Arch now ship by default.

**Verified from the source** (`KDE/plasma-login-manager`, commit of 2026-11-26): configuration is read from `/etc/plasmalogin.conf`, then `/usr/lib/plasmalogin/plasmalogin.conf.d/`, then `/etc/plasmalogin.conf.d/`. Autologin is `[Autologin]` with `User`, `Session` and `Relogin`, the same shape as SDDM's. A Wayland session is looked up first. The list of configuration files is built once when the daemon starts; each login re-reads those files but does not pick up new ones (`MainConfigLoader.cpp`; seen in CI run 46316025051, where a drop-in added at run time was ignored and the greeter appeared). Files that change at run time are therefore created empty at boot by tmpfiles. The unit carries `Alias=display-manager.service`.

**Consequences.**

- The live medium autologs in through a drop-in in `/etc/plasmalogin.conf.d/`, written at boot by `photon-live`.
- Session switching (D-06) must write Plasma Login Manager's autologin drop-in. The vendored CachyOS session's `steam-set-session` helper already supports it (read from its source at M0); to be exercised at M7.
- The login screen theme (M4) targets Plasma Login Manager, not an SDDM QML theme. How far it can be themed is open and must be read from its source at M4.

## D-06 · gamescope session flavor

**Status:** Changed 2026-11-29 after Roben questioned the ChimeraOS choice. Accepted direction: CachyOS's session.

**Decision.** Use **`CachyOS/gamescope-session`** (their `gamescope-session-cachyos` package), vendored into `[photon]` from its release tags, plus the desktop-side pieces from `CachyOS/CachyOS-Handheld` as reference for "Return to Game Mode".

**Evidence, from the git repositories on 2026-11-29.**

| | Last commit | Notes |
|---|---|---|
| ChimeraOS `gamescope-session` | 2026-01-06 | Quiet for almost 11 months |
| ChimeraOS `gamescope-session-steam` | 2024-12-05 | Quiet for two years |
| CachyOS `gamescope-session` | 2026-11-27 | Tagged releases (1.1.6), tracks a pinned upstream SteamOS (jupiter) commit |
| CachyOS `CachyOS-Handheld` | 2026-11-26 | Latest commit is "Fix switching between Game Mode and Desktop" |
| Bazzite's fork | not readable from here | Not evaluated |

The CachyOS session already does most of what R4 asks: `steamos-session-select` with `gamescope`, `plasma`, `persistent` and `oneshot` modes; a polkit-authorized `steam-set-session` helper that writes the autologin session for **SDDM or Plasma Login Manager**, so no password prompt; and it is MIT licensed. Steam's "Switch to Desktop" history of regressions is the main risk in this area, so following the fork that fixes them weekly matters more than taking the original upstream.

**Built at M7 (2026-11-29).** Vendored as `packages/aur-vendored/gamescope-session-cachyos` from CachyOS-PKGBUILDS commit d98e8dfd (tag 1.1.6 plus the two cherry-picks their package applies). Read before vendoring, which changed three things:
- `jupiter-hw-support` is only called on Valve boards (`steamos-firmware-update`), so the dependency is removed instead of vendoring it.
- The session script deletes the least recently used games when less than 500 MB is free. Patched out (it warns instead).
- `steam-set-session` runs as root for any local user (polkit `allow_any`) and wrote its argument into the login manager's configuration unchecked, so a line break in the argument could add keys such as `User=`. Patched to accept only a plain session name. Worth reporting to CachyOS.
- Arch's `gamescope` is 3.17.0, the same version CachyOS builds against.
- Plasma Login Manager reloads its configuration at every login (`Seat::maybeSetupAutoLogin` in its source), which is what makes switching by rewriting the autologin session work. `Relogin` is reread too, so Photon turns it on only while Game Mode is in use.
- CachyOS's `cachyos-gamescope-autologin.service` (boot into Game Mode every time) is not enabled: the vendored package ships it switched on for every graphical session (it ran in CI run 46318750623), so the PKGBUILD removes that link. Photon's default is the desktop; `photon-gamemode boot game` is the setting.

**Costs.**
- It depends on `jupiter-hw-support` (Valve's Steam Deck hardware scripts, which CachyOS patches). On a desktop most of it is unused. Either vendor it too or patch the dependency out. Decide at M7 after reading what the session calls from it.
- Names such as `cachyos-gamescope-autologin.service` and the `org.cachyos.set.session` polkit action come along. Keep them as they are in the vendored package so tag bumps stay mechanical; Photon-specific behaviour (fallback to Plasma after a failed Game Mode start, boot-to-Game-Mode setting, theming) goes in `photon-gamemode` on top.
- Their package assumes the CachyOS `gamescope` build (3.17.0 in their repo). Check against Arch's `gamescope` version at M7.

**Still true.** NVIDIA under gamescope can only be judged on the real desktop (M8).

## D-07 · shairport-sync as system or user service

**Status:** Proposed.

**Recommendation.** **Per-user service** (systemd user unit, enabled for all users by a user preset), with the PipeWire backend. `nqptp` stays a **system** service because it needs privileged PTP ports. Reasons: PipeWire runs per user, so a system-level shairport-sync cannot reach the logged-in user's audio graph without workarounds, and would fight it. A user unit starts with the session in both Plasma and Game Mode, since both run as the same user.

**Trade-off.** No AirPlay receiver at the login screen or before login. With autologin this is not noticeable.

**Verified at M6 (2026-11-29, CI "Package facts" run 46309147564).** Arch's `shairport-sync` 5.0.4-4 reports `AirPlay2-smi10-OpenSSL-Avahi-dns_sd-ALSA-jack-PulseAudio-PipeWire-stdout-pipe-soxr-convolution-metadata-mqtt-dbus-mpris`: AirPlay 2, the PipeWire back end, D-Bus and MPRIS are all built in, so no rebuild is needed. The package ships both a system and a user unit; `nqptp` 1.2.8 ships a system unit with `DynamicUser=yes`. Photon uses its own user unit (`photon-airplay-audio`) with a generated configuration, and puts the D-Bus and MPRIS interfaces on the session bus, since a user service cannot own a name on the system bus.

**Built as recommended.** The receivers are linked into the user targets by the package and switched in the settings (the unit asks `photon-airplay enabled audio` before it starts).

## D-08 · shairport-sync and UxPlay coexistence

**Status:** Proposed.

**Recommendation.** **Run both, with distinct names and ports.** shairport-sync advertises as `<Host>`. UxPlay advertises as `<Host> Screen` and is moved off its legacy ports with `-p <base>` so it cannot overlap shairport-sync's AirPlay 2 port. Both read `/etc/photon/airplay.conf` through a small generator. UxPlay runs as a toggleable user service that opens fullscreen when a client connects.

**Fallback.** If real-hardware testing shows the two confuse Apple clients, switch to an explicit mode (Speaker or Screen) in the settings UI. The config format allows either.

**Verified at M6 (2026-11-29, from the sources at the packaged versions).** shairport-sync 5.0.4 (`TROUBLESHOOTING.md`) lists for AirPlay 2: TCP 3689, 5000 and 7000, UDP 319 and 320 (NQPTP), UDP 6000 to 6009, mDNS, and TCP and UDP 32768 to 60999. UxPlay 1.73.7 with `-p n` uses TCP and UDP n, n+1, n+2; Photon uses 7200. `-m <mac>` gives UxPlay its own device ID, which Photon derives from the machine ID. UxPlay is not in the Arch repositories and is vendored from the AUR. PipeWire's RAOP sink binds its UDP control and timing ports from 6001 upwards.

**Firewall, decided by Roben on 2026-11-30:** "only devices connected to the same home network". Built as: the service is open in firewalld's `home` zone only; the network the computer is on at first boot is marked as home, later networks are not until `photon-airplay home on`. Zones bind to the connection, so public IPv6 addresses on the home network work. This replaces the paragraph that follows.

**Firewall (first version, replaced).** One firewalld service (`photon-airplay`) with those ports, added once as rich rules that accept only private source addresses, because the 32768 to 60999 range is wide. This replaces "trusted zones only" from the plan: it works on a fresh install without the user assigning a zone. **For Roben to confirm**, the alternative is to enable it only in firewalld's `home` zone and pick that zone per network.

**Not verified.** Behaviour with an iPhone and a Mac, and both receivers at once (hardware checklist in `docs/testing.md`).

## D-09 · Kvantum or Breeze-derived styling

**Status:** Proposed.

**Recommendation.** **Breeze-derived, no Kvantum.** Generate a color scheme, a Plasma style, an Aurorae window decoration (for the chamfered corners), and GTK 3/4 colours from `tokens.json`. Qt widgets keep the Breeze widget style with Nightgrid colours.

**What this gives up.** Chamfered buttons and inputs inside Qt apps. Those would need Kvantum or a custom QStyle. Kvantum is a third-party engine with a history of breaking on Plasma and Qt updates, which conflicts with R10. The chamfer shows in decorations, panels, the login screen, the boot path and wallpapers. Revisit after M4 screenshots if it looks too stock.

**Changed 2026-11-30 (Roben, after booting the ISO):** "too yellow as opposed to cyan & red. and it doesnt feel very deep-going" and "icons etc should also be redesigned to fit the theme, as much as possible should have Nightgrids unique style". So:
- Colour roles on the desktop: cyan leads, magenta and red second, yellow out of the chrome (Nightgrid's own accent stays yellow inside Nightgrid).
- **Changed again 2026-12-01 (Roben, on the screenshots):** "The red & cyan is too prevalent to look professional. They're accents, not primaries" and "Cyan is also not a primary accent of Nightgrid, its primarily black, red and white". Roles now: black surfaces, white and grey lines, icons and focus, red (the `magenta` token) as the only accent and used sparingly; cyan and yellow have no desktop role. Details in `packages/photon-theme/README.md`.
- Pass 1 (built): Aurorae decoration, Plasma style for panel, popups and tooltips, an icon theme with folders and the main applications redrawn, wallpaper, splash, login and lock background. All generated from `tokens.json` by `photon-theme`.
- Pass 2: a Kvantum theme for the controls inside applications. This reverses "no Kvantum" above; Roben's "as much as possible" outweighs the maintenance risk, which is contained by shipping Breeze as the fallback style. Kvantum 1.1.9 is in Arch `extra` (probe, 2026-11-30).

## D-10 · AUR helper

**Status:** Proposed.

**Recommendation.** **Provide `paru` in `[photon]`, do not preinstall it.** AUR packages are outside the update channel, the acceptance test and migrations, so they are the most likely thing to break an update. Offering it as a one-click install keeps it available without making it a default dependency. Roben can flip this to preinstalled; it is his machine.

## D-11 · Package repo hosting

**Status:** Accepted 2026-11-29 (Roben said yes to publishing signed packages on public GitHub Releases). Hosted in this repository, one rolling pre-release tag per channel: `repo-stable`, `repo-testing`, `repo-dev`.

**Options.** (a) GitHub Releases: one rolling release tag per channel, packages and the repo database as assets. (b) GitHub Pages. (c) Object storage with a CDN (for example Cloudflare R2).

**Recommendation.** **(a) GitHub Releases.** Pages has size limits (about 1 GB per site and 100 MB per file, not verified today) that NVIDIA and vendored packages will exceed. Releases allow large assets and need no extra account. pacman uses `Server = https://github.com/<owner>/<repo>/releases/download/<channel>`.

**Known limits.** Asset replacement is not atomic, so the publish script uploads packages first and the database last. Avoid package epochs, because `:` in file names is altered by GitHub. Unauthenticated pacman access requires the hosting repository to be public. Move to (c) if download speed or the non-atomic updates become a problem.

## D-12 · App repo visibility

**Status:** Proposed.

**Finding.** All six app repos, the `Cnema-releases` mirror, and `Photon-Arch` itself are **public** today. Distro CI can fetch release artifacts with no token.

**Recommendation.** Keep the app repos public. If one goes private later, add a fine-grained, read-only token for that repo as an Actions secret and switch its `-bin` package to authenticated downloads. Note for Roben: `Photon-Arch` is already public, so everything committed here is visible. The brief's "ask before making repos public" does not apply to it, but the no-secrets rule matters from the first commit.

## D-13 · Channel model and promotion

**Status:** Proposed.

**Recommendation.**
- `[photon-dev]`: every commit on `main` that passes package builds. Optional on installed systems.
  Changed 2026-11-30 (Roben): until PR #1 merges, every push to the work branch `claude/project-thread-sbgrva` that passes build and verify is published to dev as well, so that his test install gets fixes with `pacman -Syu` (`sudo photon-channel set dev` once). Testing and stable are untouched by this.
- `[photon-testing]`: built from `main` on demand or nightly, after packages pass `namcap`, clean-chroot builds and the ISO smoke test.
- `[photon]` (stable): promoted **manually** by a workflow run. Promotion copies the exact signed files from testing. Nothing is rebuilt.
- **Gate:** the upgrade acceptance test (previous stable in a VM, switch to testing, `pacman -Syu`, reboot, verify services, theme and migrations).

**Open sub-question.** Arch itself keeps rolling underneath all three channels, so an Arch update can break a stable system without any change of ours. The acceptance test catches it only when it runs. Option: stable pins Arch to a dated Arch Linux Archive snapshot that advances with each promotion. That makes stable reproducible but delays security updates. Recommendation: do not pin in v0.1, run the acceptance test nightly against current Arch, and decide after a few months of data.

## D-14 · Update UI

**Status:** Proposed. Extended by D-21 (proposed 2026-11-30): the "System Update" view becomes the Photon Update app, which also takes over app, Flatpak and firmware updates from Discover.

**Recommendation.** **Discover plus a custom "System Update" view.** Discover handles Flatpaks and app browsing. System package updates go through our own small updater, which runs pacman, shows channel, version, pending migrations, changelog and the latest snapshot, and notifies. Reason: Arch has long advised against updating the system through PackageKit, which is what Discover uses for pacman packages (not verified today; confirm at M1). Order: a CLI (`photon-update`) and notifier in M1, the graphical view at M9, sharing a look with the AirPlay settings module.

## D-15 · `.exe` handler building blocks

**Status:** Proposed.

**Recommendation.** **As briefed: Bottles (Flatpak) for apps, `umu-launcher` for games, system `wine` + `winetricks` as fallback.** `umu-launcher` 1.4.4 is in `multilib` (checked).

**Built at M7 (2026-11-29), with one change:** no system `wine`. "Run once" also goes through umu (Proton), which saves about 1 GB of 32-bit Wine packages. The handler is `photon-winapps`; it is written but has not been run anywhere yet.

**To verify at M7.** Bottles' current maintenance state and whether its command-line interface can create a bottle and run an installer unattended from the Flatpak; how Bottles exports desktop entries from the sandbox (it needs access to `~/.local/share/applications`); and that the handler never registers binfmt auto-run.

---

## Additional decisions found during M0

### D-16 · Lightcone and Savefile roles

**Status:** Accepted 2026-11-29 (Roben), with changes.

- **Lightcone** landed on `main` on 2026-11-29 and is analyzed in `app-integration.md`. It is a controller-first media hub (local folders, Jellyfin, Plex, embedded libmpv) on Godot, like Luma Modman. It is packaged as `lightcone-bin` in `/opt/lightcone`, is in the default install, gets a Steam shortcut for Game Mode, and becomes the default media handler once it can open a file from the command line (upstream request). Hardware decoding on NVIDIA is an open question for M8.
- **Savefile must be able to clip on this distro.** Its own Linux capture uses `x11grab`, which does not record a Wayland session. Interim: the distro ships `gpu-screen-recorder` (Arch `extra`) with a replay buffer and a global save-clip shortcut, writing into Savefile's library folder, so Savefile handles everything after capture. Proper fix: upstream request for Wayland capture in Savefile. Savefile is in the default install. Not tested yet: verify the recorder in the VM at M5 and on NVIDIA at M8, including inside the gamescope session.

### D-17 · App self-updaters under pacman

**Status:** Proposed. All four packaged apps update themselves in place. Recommendation: request a packaged-install switch upstream (`upstream-requests/README.md`), and until it exists install to root-owned paths so the updater cannot modify package files.

### D-18 · Nightgrid Node

**Status:** Proposed. Recommendation: not packaged, not installed by default. It is a server agent with its own install and upgrade model.

### D-19 · Firmware and boot mode

**Status:** Changed 2026-11-30. UEFI only stands. "No Secure Boot" is replaced by the plan below, after Roben's install on his desktop stopped at a Secure Boot error (Secure Boot was on; the ISO and the installed boot chain are unsigned). Roben decided on 2026-11-30 that both parts are in v0.1. Both are built (see "Built" below); neither has run on hardware.

**Why it matters here.** A gaming desktop that dual boots Windows often has Secure Boot on, because Windows 11 and some anti-cheat on the Windows side expect it. Turning it off to install works, but it is the first thing a new install runs into.

**Plan, in two parts.**

1. *Installed system: own keys with `sbctl`* (official repos). A command `photon-secureboot` and a page in Photon Settings: check that the firmware is in Setup Mode, `sbctl create-keys`, `sbctl enroll-keys --microsoft` (Microsoft's keys stay enrolled so that Windows and the option ROMs of graphics cards keep working; enrolling without them can leave a board without display output), sign Limine's EFI binary and the kernels, and keep them signed on every update. Limine reads its config and kernels from the ESP unverified unless the config's hash is enrolled into the binary (`limine enroll-config`), so the plan is unified kernel images, signed, plus the enrolled config hash; snapshot entries must keep working with that. Opt-in: it changes firmware key storage, so the user starts it, and the install itself still happens with Secure Boot off or in Setup Mode.
2. *ISO that boots with Secure Boot on: a Microsoft-signed shim* taken from another distribution (Fedora's or Ubuntu's, as `shim-signed` does) in front of systemd-boot, with a one-time key enrollment in MokManager at first boot. A shim signed for Photon itself is not realistic for a personal distro (Microsoft's shim review). After part 1.

**Checked 2026-11-30 (source of `limine-entry-tool` 1.41.0, the vendored version).** The tool has the pieces: it signs boot files through `sbctl` when that is installed (optional dependency), `ENABLE_UKI=yes` builds unified kernel images in `EFI/Linux/`, `ENABLE_ENROLL_LIMINE_CONFIG=yes` with the hooks `limine-reset-enroll` and `limine-enroll-config` re-enrolls the config checksum after each kernel change, and its notes cover Snapper together with Secure Boot (snapshot entries pass the command line from `limine.conf`). Its warning stands: with enrollment on, a `limine.conf` edited by hand without `limine-enroll-config` does not boot. Not run yet.

**Not verified, to check when the work starts.** Whether `limine-snapper-sync` re-enrolls after it rewrites the snapshot entries. Whether Arch's kernel refuses unsigned DKMS modules under Secure Boot (expected: no, Arch does not enforce module signatures or lockdown by default, which would make the NVIDIA concern in the first version of this decision moot). Whether Roben's board offers Setup Mode and which Microsoft CA generation it trusts (2011 or 2023), which decides which third-party shim still boots. Testing: OVMF with Secure Boot and enrolled keys in CI for part 1; the firmware steps themselves only on his hardware (M8).

**Built 2026-11-30, part 1.** `photon-secureboot status|setup|disable` in `photon-boot`: own keys with `sbctl`, Microsoft's keys kept, Limine and the kernels signed, `limine.conf` carries file hashes and its own hash is enrolled into Limine after every change (the same hooks serve `limine-snapper-sync`). Not unified kernel images after all: Limine's enrolled config with per-file hashes covers kernel, initramfs and command line. Off until the user runs `setup` with the firmware in Setup Mode.

**Built 2026-11-30, part 2 (`ci/iso-shim.sh`, `ci/build-iso.sh`).** The live medium starts as: firmware, then Fedora's shim 16.1-7 (the version and checksum the AUR package `shim-signed` pins, downloaded from Fedora's build server at ISO build time), then systemd-boot under the name `grubx64.efi`, then one unified kernel image per menu entry. Shim refuses anything without an SBAT section, which a bare kernel lacks, so the entries became unified kernel images. systemd-boot and the images are signed with a key made for that one ISO build; the private half is deleted when the build ends, and the certificate is on the medium as `EFI/BOOT/PHOTON-MOK.cer`. With Secure Boot on, the first start shows shim's blue MokManager screen: "Enroll key from disk", pick `EFI/BOOT/PHOTON-MOK.cer`, reboot. With Secure Boot off nothing changes. `mkarchiso` has no hook for this, so the build patches a copy of it in two places and stops if a new archiso no longer matches.

*Choices by Claude, open to change.* (a) A key per ISO build means one enrollment per ISO, and no long-lived signing secret exists anywhere. A fixed key in a GitHub Actions secret would mean one enrollment for all future ISOs, at the price of a secret that can sign boot code for every machine that enrolled it. (b) The shim download is a build-time dependency on Fedora's server; it cannot block OS updates (D-32), only an ISO build. (c) The installed system does not use shim: after the install, `photon-secureboot setup` (part 1) is the path, or Secure Boot stays off.

*Verified in CI 2026-12-01 (run on 1fea495).* Fedora's shim 16.1-7 carries two signatures, Microsoft's UEFI CA 2011 and UEFI CA 2023, so it suits boards that trust either. The ISO boots to the desktop on firmware that enforces Secure Boot with Microsoft's keys and the build's certificate enrolled as a MOK, and the installed system passes part 1 on enforcing firmware: `photon-secureboot setup` from Setup Mode, a boot with Secure Boot on, and another boot after the boot entries were rewritten. *Not verified:* MokManager's enrollment screen and both parts on real firmware.

### D-20 · System-level Proton

**Status:** Accepted 2026-11-30 (Roben: "Proton support should also be a system level implementation. Not reliant on downloading extras from steam etc"). The choice of build below is Claude's and is open to change.

**Built:** `proton-ge-custom-bin` (GE-Proton, vendored from the AUR at the commit in its `VENDOR` file) is a dependency of `photon-gaming`. It installs to `/usr/share/steam/compatibilitytools.d/proton-ge-custom`, which Steam reads, registers as "Proton-GE" (a name that does not change between versions), and updates through `pacman -Syu` and the channels like everything else. `PROTONPATH` points umu-launcher at the same directory, and `photon-winapps` sets it explicitly.

**Why GE-Proton and not proton-cachyos or Valve's Proton.**
- Arch's repositories have no Proton package (probe, 2026-11-29).
- GE-Proton ships a prebuilt archive per release (GE-Proton11-15, 599 MB, checked 2026-11-30) and the AUR package was last updated 2026-11-29. The build is an unpack, about a minute in CI.
- `proton-cachyos` is built from source by CachyOS (hours of build, not feasible in this CI) or taken from CachyOS's binary repository, which D-02 rules out.
- Valve's own Proton is only distributed through Steam, which is what this decision avoids.

**Verified from the source** (umu-launcher, commit e2b203a): with `PROTONPATH` set to a directory, umu does not download a Proton. It still downloads the Steam Linux Runtime to `~/.local/share/umu` unless `UMU_NO_RUNTIME=1`.

**What is still downloaded at first use, and why.** Proton runs inside Valve's Steam Linux Runtime container. Steam downloads it as a tool the first time a Proton game starts, and umu downloads its own copy. It is not packaged for Arch. **Decided 2026-11-30 (Roben: "Dont bundle valves archive"):** the runtime is not packaged or redistributed. Steam and umu fetch it from Valve at first use; that one download is accepted. umu keeps the container (no `UMU_NO_RUNTIME=1`).

**Open.**
- Making Proton-GE Steam's default for all games without a click needs an entry in each user's Steam `config.vdf`. To do and test at M8 with a real Steam login.
- Not verified: a game actually starting with it (needs a GPU, M8).
- The package adds about 600 MB to the repository and to a gaming install.

### D-21 · Photon system apps and their toolkit

**Status:** Toolkit decided 2026-11-30 by Roben: **Qt 6 QML with Kirigami** (the alternative below, not the Tauri recommendation). The app set is proposed and waiting on his go-ahead to build. Asked for by Roben: "the OS will need its own version of the typical system apps (or reskins, but new apps where applicable), i want dedicated AirPlay settings, an updater app that includes OS updates etc".

**The set.** New: Photon Update, AirPlay, Photon Welcome for v0.1; Game Mode settings and a proper Windows-programs window after v0.1. Everything else is reskinned through the theme rework (D-09 pass 2). Table and reasons in PLAN.md, "Photon system apps". The app store stays parked (After v0.1).

**Toolkit as recommended before Roben's choice (not taken): Tauri 2 + Svelte 5 on Nightgrid's own design system**, as one app (`photon-apps`) with one window and menu entry per tool.
- It looks exactly like Nightgrid, because it uses the same components and `tokens.json`, which is what Roben asked of the theme ("as much as possible should have Nightgrid's unique style").
- It is the stack Roben already maintains in Nightgrid and the one the app store sketch uses, so the store can later reuse it.
- One codebase for several tools keeps the cost of a new tool low.
- Privileged work (pacman, snapper, firewalld) happens in a small Rust system service that D-Bus starts on demand, with polkit asking for the password. The UI never runs as root. `photon-update` and `photon-airplay` stay as the command line for the same functions.

**What it costs.** WebKitGTK per open window (roughly 100 MB of memory while a tool is open; the tools are short-lived), and the NVIDIA DMA-BUF workaround Nightgrid already carries. The tools are not native System Settings pages: System Settings gets entries that open them. CI gains a Rust and Node build (Nightgrid's CI shows it is done in minutes).

**Chosen: Qt 6 QML with Kirigami.** Native to Plasma, light, can become real System Settings pages, and gets Kvantum's styling for free. Nightgrid's look would have to be rebuilt as QML components (chamfers, glow, type), and it shares nothing with Nightgrid's code or the store. Better choice if native System Settings pages matter more than an exact Nightgrid look.

**Not verified.** That Plasma 6 System Settings can list an entry that opens an external app (to check before relying on it; otherwise the entries live in the application menu and the panel only). Memory figures for WebKitGTK windows are an estimate, to be measured.

**Visual style** follows the theme rework in D-09: cyan leads, magenta and red second, yellow kept out of the chrome.

**Consequences of the QML choice (Claude's plan, open to change).**
- Settings-type tools become real System Settings pages (KCMs: QML plus a small C++ plugin): AirPlay, and later Game Mode settings. Photon Update and Photon Welcome are standalone Kirigami apps with their own windows.
- A shared QML module, `org.photon.ui`, carries Nightgrid's look as components (chamfered cards and buttons, section headers, glow, type), with colours and sizes generated from `tokens.json` by `photon-theme`'s generator.
- C++ (Qt 6, CMake) for the plugins and back ends; privileged work through KAuth/polkit helpers. This makes these the first compiled `photon-*` packages: CI's package build has to install `makedepends` (today it builds with `--nodeps`).


### D-22 · Who may AirPlay to Photon

**Status:** Decided 2026-11-30 by Roben: "it should accept all devices that have previously connected, new devices need to link with a PIN".

**Screen mirroring.** Always on: UxPlay runs with `-pin` and `-reg`. A device that mirrored before connects straight away; a new device enters a four-digit PIN once. The PIN is the user's own (`AIRPLAY_SCREEN_PIN`) or, by default, one made once per user and kept, so it can be shown on the AirPlay page instead of only in UxPlay's log. "Forget" on the page (`photon-airplay forget-screen-devices`) makes every device pair again. There is no longer a "no PIN" setting.

**Audio.** shairport-sync has no pairing or allow list for AirPlay 2 senders, so a PIN is not possible there. Audio receiving stays limited to the home network by the firewall: D-08 opens AirPlay only in firewalld's `home` zone, on networks marked as home. If shairport-sync gains pairing, audio follows the same rule.

**Not verified.** The pairing flow with a real iPhone (`docs/testing.md`).

### D-23 · OpenSSH in the box, switched on in Welcome

**Status:** Decided 2026-11-30 by Roben: "it should ship with OpenSSH and include it in the Welcome setup". The defaults below are Claude's proposal, open to change.

**Shipped.** `openssh` is installed on every Photon system, so `ssh` works as a client and the server is ready to switch on.

**Off until chosen.** `sshd.service` is not enabled by the preset. Photon Welcome has a "Remote access" step: leave it off, or turn it on. Turning it on enables `sshd` and offers to paste a public key (or import one from GitHub by user name). It can be changed later with `photon-ssh` (`status`, `on`, `off`, `passwords on|off`, `add-key <key | file | github:USER>`), built in `photon-settings`.

**Home network only.** Like AirPlay (D-08), the `ssh` service is opened only in firewalld's `home` zone, so a café or hotel network cannot reach it.

**Hardening.** A drop-in in `/etc/ssh/sshd_config.d/` turns off root login. Passwords stay allowed when no key was added in Welcome, so the step never locks Roben out; once a key is added, Welcome offers to turn password login off.

**Not verified.** That firewalld's home-zone default already allows `ssh` (it does on upstream firewalld; Photon's zone setup must keep it). The Welcome step is built with Welcome at M9.

### D-24 · Photon Control Center

**Status:** Decided 2026-11-30 by Roben: "these update channels should also be in our control center app (id like a custom system settings app similar to Windows Control Center)" and "it should essentially replace the base settings app, every setting + our own settings in one place". How it is built (below) is Claude's plan, open to change. Replaces D-21's "settings pages live in KDE System Settings".

**What it is.** Photon Control Center replaces KDE System Settings as the one settings app: every desktop setting and Photon's own, in one Nightgrid-style window (Kirigami, sidebar, `org.photon.ui`). It opens on an overview: update state and channel, the network and whether it is home, AirPlay and SSH, Secure Boot and the GPU driver.

**How: one shell, KDE's modules inside.** Every KDE settings page is a KCM plugin, and KCMUtils can host any KCM in any window. Control Center is a shell that lists Photon's own pages and KDE's pages (display, sound, network, Bluetooth, keyboard, mouse, users, power, printers and the rest) in one sidebar, under Photon's own grouping and search. Nothing has to be rebuilt to have every setting on day one, and KDE's pages keep getting KDE's fixes.

**The cost.** KDE's pages are drawn with Kirigami and the desktop style, so inside Control Center they get Photon's colours and fonts (D-09) but keep Breeze shapes: no chamfers. Photon's own pages are fully Nightgrid. Pages people use most can be rebuilt in Photon's style over time (candidates: sound, display, network); that is optional polish, not needed for v0.1.

**Sections (Photon pages, Nightgrid style).**
- Updates and channel: what is waiting, the channel (stable, testing) and switching it, snapshots and "go back to before this update", schedule. Replaces the separate Photon Update app; the tray notifier opens this section.
- Network and home network: which network is home (D-08) and what home allows (AirPlay, SSH), next to KDE's network page.
- AirPlay (built). Remote access (SSH, D-23). Gaming (Game Mode at boot, Proton, MangoHud, gamescope). Graphics and drivers (NVIDIA, Secure Boot; D-19). Photon apps (Roben's apps and their OS integrations, each on or off). Appearance (Nightgrid theme, accent, wallpaper, splash, next to KDE's appearance pages). About (version, channel, hardware, "copy system report").

**System Settings itself.** Stays installed, because it ships with Plasma and other parts of Plasma open it, but its menu entry is hidden and "Settings" in the menu, the panel and KRunner opens Control Center. Plasma's own shortcuts into a specific page (for example "Configure display settings" in the display applet) still open System Settings at first; sending those to Control Center is a later step, to check how Plasma 6 launches them before relying on it.

**Built (2026-11-30, first version).** Package `photon-control-center`: a Qt Widgets window (KCMUtils needs one to host KDE's widget pages) with the sidebar and overview in QML through `org.photon.ui`. It finds every KCM System Settings would show (`plasma/kcms/systemsettings`, `systemsettings_qwidgets`, `kinfocenter`), places KDE's pages by walking their category up to a Photon section (`kde-categories.json`; anything unmatched lands in System), and Photon's pages by `X-Photon-Section` in their metadata. Section files (`/usr/share/photon/control-center/sections/*.json`) let other packages add a section. One window per session; `photon-control-center PAGE|SECTION` opens a page, `--list` prints the catalogue and `--check` loads every page off screen (both used by the VM test). Photon pages so far (`photon-kcms`): AirPlay, Updates and channel (backend `photon-update`, in this package), Remote access, Game Mode, Idle Node (D-34), Peripherals (D-26), Home network (D-08), Graphics and drivers (read-only; Secure Boot setup stays a command, D-19), Photon apps and About. System Settings is hidden by a copy of its desktop file with `NoDisplay=true` in `/usr/share/photon/xdg`, which `environment.d` puts first in `XDG_DATA_DIRS`; a pacman hook refreshes the copy.

**Not verified.** That every KDE KCM loads cleanly outside System Settings (a few rely on System Settings' sidebar or are sub-pages); CI will open each one in the shell and list those that fail. That hiding the menu entry survives Plasma updates (done with a desktop file in a Photon data directory earlier in XDG_DATA_DIRS, not by editing Plasma's file).

### D-26 · Apps for detected peripherals

**Status:** Decided 2026-11-30 by Roben: "in the welcome installer, also offer to download OpenLogi app for Logitech peripherals", "offer other open source apps for different common detected peripherals like gaming stuff (Razer Headsets etc etc)", and "incl if they are detected AFTER install, if i were to for instance buy a razer headset later and plug it in, the OS should detect on boot". The list and the mechanism are Claude's, open to change.

**How.** `photon-peripherals` (package of the same name, in `photon-desktop`) reads `/usr/share/photon/peripherals.json`: USB or Bluetooth vendor ids, optional product ids or name patterns, and the app to offer. It reads devices from sysfs (USB devices and HID devices on any bus, so Bluetooth mice count). Three places use it:
- Photon Welcome: a step listing what it found, each with Install.
- Control Center: the same list on a Devices page (D-24).
- Later: a user service runs at each login, and a udev rule starts it when a recognised device is plugged in (`SYSTEMD_USER_WANTS`). It sends one notification per device type: Install, Not now (asks again next login), Don't ask again.

**The list (first version).** Logitech: OpenLogi (`openlogi-bin`, repackaged into `[photon]` from its signed Arch release; conflicts with Solaar, as upstream says). Razer: OpenRazer with OpenRGB as the app (Polychromatic, Razer's usual front end, is AUR-only and needs `python-colour`, itself an unmaintained AUR package from 2017; parked until it is worth vendoring both). Gaming headsets (SteelSeries, Corsair, HyperX, Logitech, Razer): HeadsetControl. Corsair keyboards and mice: ckb-next. RGB (ASUS Aura such as Roben's 0b05:19af, MSI, Gigabyte, Corsair): OpenRGB. Liquid coolers and fan hubs (NZXT, Corsair): CoolerControl. Elgato Stream Deck: StreamController from Flathub. Controllers need nothing: Steam and the kernel handle them.

**Installing.** pacman packages through `pkexec pacman -S` in a terminal window so progress and questions are visible; Flathub apps with `flatpak install --user`. Nothing is installed without the user choosing it.

**Checked in CI (2026-11-30):** every pacman package in the list installs from Arch's repositories or `[photon]`; Polychromatic was the only one missing, hence the change above.

**Not verified.** OpenLogi on Linux is young (upstream calls it "in active development"). The name patterns for shared vendors (Corsair, SteelSeries, ASUS) are a first guess and need real devices.

### D-27 · Steam sign-in in Welcome

**Status:** Asked for by Roben 2026-11-30: "the welcome setup should also have an embedded Steam Sign In step for the user, themed after the OS ofc", then "yes, QR code only, or a button to \"log in later in steam\"". Built as below: the step points to the QR code and has "Log in later in Steam". Steam's own window also shows the password fields next to its QR code and Photon cannot hide them; Roben accepted that on 2026-11-30 ("Steam's window, point to QR") over Photon drawing its own QR.

**Rule.** Photon never asks for or sees the Steam password or a Steam Guard code. Sign-in happens in Steam's own window, so Valve's login (password, Steam Guard, QR code for the Steam app) is what the user types into.

**The step.** A Photon-styled Welcome page: "Sign in to Steam", what it is for (Game Mode, the Steam library, adding Roben's apps to Steam), and one button. The button starts Steam if needed and brings its sign-in window up beside the page; the page waits, and when Steam reports an account signed in (`~/.local/share/Steam/config/loginusers.vdf` gains an account marked most recent) it shows the account name with a tick and moves on. Instead of Skip, the page has "Log in later in Steam", and Control Center (Gaming) offers the same step later. The page's text and picture point to the QR code: open the Steam app on the phone and scan it.

**Why not truly embedded.** Steam's sign-in is part of the Steam client: it cannot be drawn inside another app's window on Wayland, and Photon re-creating it (for example a QR code from Steam's web sign-in API, then handing the result to the client) would mean Photon holding Steam login tokens and depending on an undocumented hand-over. Not worth the risk to anyone's account.

**Why it matters for Game Mode.** Game Mode's "Switch to Desktop" is in Steam's menu, which needs a signed-in Steam. Signing in during Welcome, on the desktop, means the first Game Mode boot is never stuck at Steam's sign-in screen.

**Not verified.** That `loginusers.vdf` is written as soon as sign-in completes (to check with a real account), and how Steam's sign-in window can be brought to the front from Welcome on Plasma 6 Wayland.

### D-28 · Game Mode at 4K with the NVIDIA driver

**Decision (Roben, 2026-11-30): Game Mode runs at 1080p on 4K screens with the NVIDIA driver until upstream fixes it.** No forked driver, no forked gamescope. (D-21 to D-27 are on the app integration branch.)

| What was checked | Result | How |
|---|---|---|
| Symptom on an RTX 4070 Super, driver 620.73.04, gamescope 3.17.0, 4K TV over HDMI | Bands of garbage whenever Steam animates. Clean when Game Mode starts straight from boot, broken once the desktop has used the GPU | Roben, hardware, video |
| Nested gamescope on the desktop | Clean | Roben, hardware |
| HDR | Not the cause: still broken with HDR really off (gamescope display script, no HDR logo on the TV) | Roben, hardware |
| `--force-composition` | No effect | Roben, hardware |
| `NVreg_RegistryDwords=RMDisableNoncontigAlloc=1` | No effect on Arch's driver (clean only on the first start after boot, which is clean anyway) | Roben, hardware |
| `-W 1920 -H 1080` | Clean, three starts from the desktop | Roben, hardware |
| Upstream | CachyOS/gamescope-session#29: scattered scanout buffers at large modes; the fixes are an unmerged driver patch (NVIDIA/open-gpu-kernel-modules PR 1305) or an unmerged gamescope patch (PR 2348) | Read 2026-11-30 |

**What Photon ships.** `photon-gamemode output auto|native|WIDTHxHEIGHT`; `auto` halves the mode when the NVIDIA driver is loaded and the screen is 2160 lines or more. `native` is there to test a new driver. Revisit when either upstream patch is released.

Also found on the way: Steam turns HDR on through gamescope for every HDR-capable screen and ignores `STEAM_GAMESCOPE_HDR_SUPPORTED`. `photon-gamemode hdr off` therefore links a gamescope display script (`gamescope-sdr.lua`) that reports no HDR; verified on the same TV.

### D-29 · Web browser

**Decision (Roben, 2026-11-30): Zen Browser replaces Firefox.** His first choice was Orion; he asked for Zen if nobody maintains Orion on Linux.

| What was checked | Result | How |
|---|---|---|
| Orion for Linux | Kagi ended development in October 2026; last release 0.4.3 beta; Kagi does not recommend it as a main browser, security issues stay unpatched | omgubuntu.co.uk and alternativeto.net reports, the repository README, read 2026-11-30 |
| Orion's source | Published 2026-11-26/27 at `kagisearch/orion-linux`, Apache-2.0, one commit, "as-is", no maintainer. No releases. 6 forks, four days old; none found with releases | Repository page and piunikaweb.com report, read 2026-11-30. The fork list itself could not be read |
| Zen Browser | Not in the Arch repositories; `zen-browser-bin` in the AUR packages the project's own release archive (MPL-2.0), 1.25b on 2026-11-29 | AUR mirror on GitHub, PKGBUILD read |

**What Photon ships.** `zen-browser-bin` vendored (`packages/aur-vendored`), so updates reach users when CI rebuilds it at a new pin: slower than a browser from Arch's own repositories, which matters for security fixes. To do: a scheduled check that bumps the pin when Zen releases. `/etc/xdg/mimeapps.list` makes Zen the handler for web links and keeps PDFs, pictures, media and JSON/XML with Okular, Gwenview, Haruna and Kate, because Zen's desktop file offers to open those too. Existing installs keep Firefox until it is removed by hand (`sudo pacman -Rns firefox`); Photon does not remove packages on its own. Revisit Orion if a fork ships real releases.

### D-30 · Apple Music in Welcome: Cider recommended, Sidra as the free choice

**Status:** Decided 2026-11-30 by Roben: "Cider is indeed paid, recommend it on welcome but offer a free Apple Music alternative". The free app and how it is installed are Claude's choice, open to change. Numbered after D-28 and D-29 (Game Mode resolution and Zen Browser, from the Game Mode thread).

**The step.** A Welcome page "Apple Music", shown to everyone (it is not tied to finding an Apple device). Two cards side by side:
- **Cider** (recommended): the fuller app (its own player, lyrics, themes, plugins). Paid, so the card says so and links to its store page. Installed from Flathub (`sh.cider.Cider`); Cider's terms don't allow Photon to ship it.
- **Sidra** (free, open source, Blue Oak licence): Apple's own music.apple.com in a desktop window, with media keys and the Plasma player (MPRIS), notifications and tray controls. Installed from `[photon]` as `sidra-bin`.
- "Not now". Both stay available later on the Apple Music page in Control Center.

Either app needs an Apple Music subscription. Photon never handles the Apple ID: sign-in happens inside the app.

**One implementation.** Welcome and the Apple Music page in Control Center (`kcm_photon_apple_music`) both call `photon-apple music` from the Apple devices work (D-25): `status --json` reports Flatpak, Cider and Sidra; `install cider` (Flathub, per user) or `install sidra` (`sidra-bin` through pkexec); `open cider|sidra`.

**Not verified.** Sidra's playback on Linux uses CastLabs' Widevine without Apple's production signing, so Apple may limit it to lower quality (no lossless); to try with a real subscription.

### D-31 · Fluxer

**Decision (Roben, 2026-11-30): ship Fluxer, repackaged into `[photon]`.** Roben first chose Fluxer's own pacman repository, then reversed it the same day once the cost was on the table: pacman stops `-Syu` when any configured repository is unreachable (rule D-32). The repository variant (`photon-fluxer`) was never published to a channel.

| What was checked | Result | How |
|---|---|---|
| License | AGPL-3.0-or-later (client and server, one repository); artwork CC BY-SA 4.0; "Fluxer" is a trademark of Fluxer Platform AB | github.com/fluxerapp/fluxer, fluxer.com, read 2026-11-30 |
| Linux client | Yes: deb, rpm, AppImage, tar.gz, Flatpak (Flathub `app.fluxer.Fluxer`), and a signed pacman repository with package `fluxer` | fluxer.com/download |
| Arch repositories | Not in them. The ArchWiki page could not be read from here | |
| Signing key | Fingerprint `09D01339EE128925F75E675C855C5BDE34D205D2`, from the download page only | fluxer.com/download |

**What Photon ships.** Package `fluxer` in `[photon]` (`packages/aur-vendored/fluxer`): Fluxer's own signed Arch package at a pinned version, signature and checksum verified in CI, repacked and signed with Photon's key. `photon-desktop` depends on it. Fluxer's key is trusted by nothing on an installed system. Cost: Fluxer updates reach users when the pin is bumped, not when Fluxer releases.

### D-32 · No third-party repositories

**Rule (Roben, 2026-11-30): "we never want anyone elses outage to prevent OS updates".** `pacman.conf` on a Photon system holds Arch's repositories (`core`, `extra`, `multilib`) and Photon's, nothing else. Software from anywhere else is built or repackaged in CI at a pinned version and signed into `[photon]`.

| What was checked | Result | How |
|---|---|---|
| Why a repository matters | pacman refreshes every configured repository on `-Syu` and aborts if one fails, whatever packages come from it | pacman behaviour |
| Repositories configured today | Arch's and Photon's only | `ci/vm/theme.sh` fails the install test if `pacman-conf --repo-list` shows any other |
| Other outside sources at update time | None: the vendored packages (`packages/aur-vendored`, `packages/*-bin`) fetch their sources in CI, not on the user's machine | `ci/build-vendored.sh` |

Not covered by the rule: Photon's own repository host (GitHub Pages) and Arch's mirrors, which an update needs by definition; Flatpak remotes, which `pacman -Syu` does not touch.

### D-33 · Decky Loader in Game Mode

**Decision (Roben, 2026-11-30): Decky Loader is part of Game Mode and on by default; if it is found switched off, Photon suggests turning it on.**

| What was checked | Result | How |
|---|---|---|
| Upstream install | An installer script that downloads the loader to `~/homebrew/services`, writes `/etc/systemd/system/plugin_loader.service` (root, enabled at boot) and creates `.cef-enable-remote-debugging` in Steam's folder | `SteamDeckHomebrew/decky-installer`, `cli/install_release.sh`, read 2026-11-30 |
| Packages | Not in the Arch repositories. AUR `decky-loader-bin` is at 3.1.3 (2025-02); upstream is at 3.3.1 | AUR mirror; upstream tags |
| License | GPL-2.0 | `LICENSE` in the repository |
| How the loader finds its user and folder | Environment: `UNPRIVILEGED_USER`, `UNPRIVILEGED_PATH`, `PRIVILEGED_PATH` | `backend/decky_loader/localplatform/localplatformlinux.py` |
| Self-update | Replaces `PluginLoader` in its working directory and, unless `KEEP_SYSTEMD_SERVICE=1`, the unit in `/etc`; restarts the unit named `plugin_loader` | `backend/decky_loader/updater.py` |
| Steam's side | Decky talks to Steam's CEF debugger on localhost:8080, which Steam opens when the marker file exists at its start | `backend/decky_loader/injector.py`, the installer |
| Does the packaged loader start on Photon | Checked in the install test: started through the Game Mode helper, must listen on port 1337 | `ci/vm/gamemode.sh` |

**What Photon ships.** Package `decky-loader` in `[photon]` (D-32), a dependency of `photon-gamemode`: upstream's release binary, pinned, in `/usr/lib/decky-loader`, and a unit with upstream's name that is not enabled. The Game Mode session creates `~/homebrew` and the marker file and starts the service for its user through `photon-session-helper`; it stops when Game Mode ends. `photon-gamemode decky on|off` is the switch. When it is off, each desktop login shows a notification with "Turn on" and "Keep it off"; the second one ends the asking until Decky is turned on and off again.

**Differences from upstream, on purpose.** The root service runs the binary from `/usr/lib`, not from the user's folder, and Decky updates come with OS updates; "Update Decky" inside Decky does nothing. Plugins still come from Decky's store at the user's request.

**Open.** Not yet seen on hardware: that Steam picks the marker file up on its very first start (Steam's folder does not exist before; the session keeps trying for ten minutes), and the Decky menu itself. Decky runs as root and loads plugins from the user's folder, so the user's programs can become root without a password; that is Decky's design and Roben's choice. A Control Center switch belongs to the apps work.

### D-34 · Idle Node and Wake-on-LAN

**Decision (Roben, 2026-11-30): a low-power mode that keeps the computer on and reachable ("Idle Node"), and sleep with Wake-on-LAN as the deeper option. Idle Node must come back as fast as possible when the computer is used.**

**How (Claude).** Because of the fast return, Idle Node freezes the graphical session (cgroup freezer through `systemctl freeze`) instead of ending it, and switches the display to a blanked empty console. Leaving is a thaw and a console switch. Alternatives considered: ending the session and the display manager (saves no more once the screen is off and nothing runs, and coming back means a full login); DPMS through the compositor (Plasma only, nothing equivalent in gamescope). System services are not stopped: they cost little and stopping them delays the return.

| What was checked | Result | How |
|---|---|---|
| Freeze, console switch, return with the same plasmashell | In the install test | `ci/vm/gamemode.sh` |
| NVIDIA suspend prerequisites | `photon-nvidia` enables the suspend/resume services and preserved video memory | `packages/photon-nvidia` |
| Wake-on-LAN default | NetworkManager `ethernet.wake-on-lan=64` (magic) for `type:ethernet` | `50-photon-wol.conf` |

**Not verified:** everything that needs the real machine; see `packages/photon-idle/README.md`. The GPU has no extra low-power switch on a desktop card: its idle power is what it draws with the screen off and no program rendering.

**Open for Roben.** Idle Node does not lock the session (fast return was the requirement). No automatic entry after a time without input yet.

