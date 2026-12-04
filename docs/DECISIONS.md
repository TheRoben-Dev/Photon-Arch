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

*Fixed 2026-12-03, after Roben's PC stopped at "Secure Boot Violation" in Windows UEFI mode* (expected: `setup` had not run). Two tools added on 2026-12-02 edit `limine.conf` outside `limine-update`: the boot menu theme (`photon-limine-theme`, Looks) and the boot guard's default entry (`photon-rollback`). Once the config checksum is enrolled, Limine refuses a changed file ("CHECKSUM MISMATCH FOR CONFIG FILE") whether Secure Boot is on or off, so either would have left a set-up machine unbootable. Both now run `photon-secureboot reseal` (re-enroll, re-sign, refresh the fallback; nothing when not set up). The boot menu wallpaper now carries its checksum too, since Limine skips files without one under Secure Boot. The VM test changes the Look under Secure Boot and boots once more, and checks that unsigned modules may load (`sig_enforce` off, lockdown none), which is what NVIDIA's DKMS modules need.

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

### D-25 · Apple devices: iCloud, AirPods, iPad as a second screen, AirDrop, Magic Keyboard and Trackpad, Apple key glyphs

**Status:** Accepted 2026-11-30: Roben answered the three questions below in reply to the plan, which Claude took as the go-ahead. Build started with Magic devices, Mac-style shortcuts and key symbols. Asked for by Roben: "Add iCloud account support, AirPods, iPad Sidecar, AirDrop for compatible hardware (similar to how Google & Samsung phones have started supporting it) and Magic Keyboard & Trackpad support. If possible, id also like the on-screen hints to use the Apple glyphs for command, option etc if the user wants to." Nothing below is built. AirPlay (D-22) is already done and is not part of this.

**Where it lives.** One Control Center section, **Apple devices** (D-24), with a page per feature, and one optional Welcome step, "Your Apple devices", that only shows what applies (an Apple keyboard was detected, AirPods are paired, and so on). Command line and back ends in a new package `photon-apple`; the pages go into `photon-kcms`. UI is built with the Control Center thread, not separately.

**Summary.**

| Feature | Verdict | Needs | Effort |
|---|---|---|---|
| iCloud calendars and contacts | Works | App-specific password | Small |
| iCloud Reminders | Not possible for upgraded lists | - | - |
| iCloud Drive and Photos in Dolphin | Works, experimental upstream | 2FA approval on an Apple device, again every 30 days | Medium |
| AirPods | Works: battery, ear detection, noise modes | Bluetooth on the PC | Medium |
| iPad as a second screen | Works wirelessly, not real Sidecar | A VNC app on the iPad | Small to medium |
| AirDrop | Receive only, and only with special Wi-Fi hardware | A second, compatible USB Wi-Fi adapter | Large, experimental |
| Magic Keyboard, Trackpad, Mouse | Works | - | Small |
| Apple glyphs in shortcut hints | Photon's own UI: yes. All Qt/KDE apps: likely, to prototype | - | Small to medium |

**iCloud accounts.**
- *Calendars and contacts:* standard CalDAV (`caldav.icloud.com`) and CardDAV (`contacts.icloud.com`) with an app-specific password from account.apple.com. Set up through KDE's DAV groupware resource (Akonadi), so Merkuro, KOrganizer, KAddressBook, the panel calendar and KRunner see them. The Control Center page asks for the Apple ID and app password and creates the resource with the iCloud servers filled in.
- *Reminders:* iCloud Reminders lists upgraded since iOS 13 are no longer served over CalDAV, so they can't be synced. Shown as "not available" with the reason, not hidden.
- *Notes, Messages, Find My, Keychain:* no usable API. Not offered.
- *iCloud Drive and Photos:* rclone's `iclouddrive` backend (added in rclone 1.69, marked experimental upstream), mounted per user with a systemd user unit and shown in Dolphin's sidebar. Drive is read-write; Photos (`service=photos`) is read-only. Limits from rclone's documentation: app-specific passwords are not accepted, so it signs in with the real Apple ID plus a 2FA code; the trust token lasts 30 days, after which Photon sends a notification that reconnects with one click and a new code. Advanced Data Protection is supported only with "Access iCloud Data on the Web" turned on. Files are fetched on demand with a local VFS cache, not a full offline copy.

**AirPods.**
- *Audio:* AirPods speak only SBC and AAC. PipeWire with AAC is the default to check for (Arch's Bluetooth plugin and the AAC encoder it uses), and Photon prefers AAC over SBC for Apple headphones. The headset (microphone) profile drops quality on every Bluetooth headset; Photon keeps A2DP unless an app opens the microphone.
- *Battery, ear detection, noise control:* LibrePods (open source, Qt 6 on Linux, being rewritten in Rust upstream) talks Apple's own AirPods protocol: battery for each bud and the case, play/pause on taking a bud out, noise cancellation / transparency / adaptive, conversational awareness. It needs BlueZ to present an Apple device ID (`DeviceID = bluetooth:004C:0000:0000` in `/etc/bluetooth/main.conf`) and the AirPods paired again once. Photon ships that setting only when the user turns AirPods features on, packages LibrePods (vendored like the AUR packages, or from source), and shows the battery in the Bluetooth applet and the Control Center page.
- *Hardware:* the desktop needs Bluetooth. Many boards have it on the Wi-Fi card; a USB adapter works too.
- *Not possible:* automatic switching between Apple devices, spatial audio with head tracking, Siri.

**iPad as a second screen.** Real Sidecar is Apple-only. The closest equivalent: KDE's `krfb-virtualmonitor` (part of KRFB, works on Plasma 6 Wayland) creates a real extra virtual display on the PC at the iPad's resolution and serves it over VNC; the iPad connects with a VNC app. The Control Center page has "Use iPad as a display": pick a resolution (iPad models listed), set a password, and it shows the address to type. It is opened only in the home firewall zone like AirPlay (D-08). Wireless only; touch works as a mouse, no Apple Pencil pressure. A later option with much lower latency, for gaming or video, is Sunshine on the RTX 4070 Super with Moonlight on the iPad; it mirrors or streams rather than extends, and is a separate decision.

**AirDrop.** What exists, checked 2026-11-30:
- Google added AirDrop to Pixel 10 phones (November 2025) and Samsung to the Galaxy S26 (March 2026). Both work because the phone's Wi-Fi chip and firmware implement Apple's AWDL link with vendor support; Tarish, an open Android implementation, still depends on Google's closed kernel module on Pixel 10. The Apple device has to be set to "Everyone for 10 Minutes".
- On Linux the open implementations are OWL and OpenDrop (SEEMOO lab, original unmaintained) and newer Rust ports: `opendrop-rs` (minios-linux) and `owl_rs`. They need a Wi-Fi adapter in monitor mode with frame injection on channel 44 or 149. `opendrop-rs` reports receiving from an iPhone on iOS 18 working end to end with an Atheros carl9170 USB adapter; sending to an iPhone is not supported there, and Realtek rtw88 adapters fail to send data frames. `owl_rs` claims sending to an iPhone set to Everyone, with receiving off. Intel and most onboard cards are not usable.
- The adapter is taken out of normal use while AWDL runs, so it has to be a second adapter, not the one the PC is online with.

**Recommendation:** an experimental, off-by-default "AirDrop" page that probes adapters (`filin --check`-style test) and only offers AirDrop when a compatible one is plugged in, receive-first, with "Everyone for 10 Minutes" explained. Otherwise the page offers LocalSend (open source, apps for iPhone, iPad and Mac, works on the normal network with any hardware) as Photon's default way to send files to Apple devices, with a Dolphin "Send to device" entry. AirDrop is the last item to build.

**Magic Keyboard, Trackpad and Mouse.** The kernel drivers (`hid-apple`, `hid-magicmouse`) support all three over USB and Bluetooth, including battery levels. Photon adds a Control Center page and, when one is detected, the Welcome step:
- *Keyboard:* function keys or media keys first (`hid_apple fnmode`), swap ⌥ and ⌘ positions (`swap_opt_cmd`), and the ISO layout fix (`iso_layout`) that Swedish Magic Keyboards need so `§` and `<` land on the right keys. Set through a modprobe drop-in, applied live through sysfs.
- *Optional "Mac-style shortcuts":* ⌘C, ⌘V, ⌘Tab and so on, through a key remapper (keyd or Toshy, to choose). Off by default.
- *Trackpad:* tap to click, natural scrolling and Plasma 6's three- and four-finger gestures, with macOS-like defaults when a Magic Trackpad is detected. Force Touch and the haptic "deep click" are not supported on Linux; the normal click works.
- *Not possible:* Touch ID on the Magic Keyboard with Touch ID (it only works with Apple silicon Macs).

**Apple glyphs in shortcut hints (⌘ ⌥ ⌃ ⇧).** An Appearance or Keyboard setting, "Show Apple key symbols", off by default and suggested by Welcome when an Apple keyboard is found.
- *Photon's own UI* (Control Center, Welcome, KRunner plugin, OSDs) reads the setting directly from `org.photon.ui`: certain.
- *All Qt and KDE apps:* Qt builds shortcut text from translatable strings ("Ctrl", "Alt", "Meta", "Shift"). A Photon translation catalogue for English can replace those with the symbols, without patching Qt. To prototype: whether KDE apps load Qt's English catalogue at all, and the `+` between keys (macOS shows `⌘C`, Qt shows `⌘+C`).
- *GTK apps:* the same approach with GTK's "keyboard label" strings, lower priority.
- *Which symbol means which key:* on Linux the physical ⌘ key is Meta/Super, and Copy is the Control key. So without Mac-style shortcuts, Copy shows as `⌃C`, which is correct for the key you press. With Mac-style shortcuts on, Control shortcuts are shown as ⌘. The setting follows the remap automatically.

**Build order if accepted.** 1) Magic devices and glyphs in Photon's UI, 2) iCloud calendars and contacts, 3) AirPods, 4) iPad display, 5) iCloud Drive and Photos, 6) LocalSend, then AirDrop (experimental), then glyphs across all apps.

**Roben's answers (2026-11-30).**
- *Hardware:* Wi-Fi is a MediaTek MT7922 (PCIe `14c3:0616`, `mt7921e` driver), Bluetooth is the same combo chip over USB (`0489:e0e2`, `btusb`/`btmtk`), and the board also has a Realtek RTL8125 2.5 GbE port. Bluetooth is there, so AirPods need no extra hardware. For AirDrop this is better than expected: when the PC is online over Ethernet, the MT7922 is free for AWDL. The `mt76` family supports monitor mode, and USB variants of the same chip are commonly used for frame injection, but nobody reports AWDL on MT7922 yet. Photon's AirDrop page will test it (`filin --check`-style probe) and only fall back to "needs a USB adapter" when it fails. While AirDrop is on, Wi-Fi is not available for internet, so the page only offers it when the PC is on Ethernet.
- *Advanced Data Protection:* off. iCloud Drive and Photos through rclone work without the "Access iCloud Data on the Web" caveat.
- *Mac-style shortcuts:* yes, as an option. Built with keyd (`/usr/share/photon/apple/keyd-mac.conf`, based on keyd's macOS example): left ⌘ acts as Control for every key except the Mac specials (⌘C/⌘V/⌘X through Ctrl/Shift+Insert so they also work in terminals, ⌘Tab, ⌘Space for KRunner, ⌘←/→ line start and end, ⌘[ and ⌘] back and forward, ⌘⇧3/⌘⇧4 screenshots, ⌥←/→ by word); left ⌘ tapped alone does nothing, as on a Mac (keyd warns against sending Meta from it), right ⌘ stays Meta for the launcher and Plasma's shortcuts, ⌃ stays Control. CI runs `keyd check` on the file. System-wide, every keyboard (the Windows key is ⌘ on others). With it on, the key symbols show Control as ⌘.

**Built (first slice, 2026-11-30).** Package `photon-apple`: `photon-apple` (devices with battery, `detect` for Welcome, `status --json`, `keyboard set`, `mac-shortcuts`, `symbols`, `trackpad defaults`), the root helper `/usr/lib/photon/photon-apple-root` behind a polkit action (`org.photon.apple.configure`), the keyd config, and the Control Center section file `apple-devices.json`. `org.photon.ui` gained a `Prefs` singleton (reads `~/.config/photon/ui.conf`; `Prefs.shortcut("Ctrl+Shift+C")` gives `⇧⌘C` or `⌃⇧C`). Control Center page `kcm_photon_apple_keyboard` ("Magic Keyboard & Trackpad") in `photon-kcms/src/apple/`. Layout agreed with the Control Center thread: section `apple-devices`, pages `kcm_photon_apple_<page>` with `X-Photon-Section`/`X-Photon-Order`.

**Built (second slice, 2026-11-30): iCloud.**
- *Calendars and contacts:* Photon adds iCloud to KDE's own DAV provider list (`/usr/share/akonadi/davgroupware-providers/icloud.desktop`, next to Nextcloud and Fastmail; CI's probe showed the format), so the standard setup offers "iCloud" with the servers filled in. The page's Add button installs `akonadi`, `kdepim-runtime`, `kdepim-addons` and `merkuro` on first use (through polkit; about 70 MB, kept out of the default install), starts Akonadi, creates a DAV resource over D-Bus and opens its setup. Events appear in the panel calendar and Merkuro.
- *Drive and Photos:* `photon-apple icloud connect` signs in with rclone's non-interactive config (password through stdin and `rclone obscure -`, never on a command line), `icloud code` passes the 2FA code. Photos reuses the same sign-in (`service=photos` copy of the remote), so there is one code, not two. Mounted per user with `photon-icloud-mount@drive|photos.service` in `~/iCloud/drive` and `~/iCloud/photos` (VFS cache up to 10 GB). `photon-icloud-check.timer` checks daily and sends a notification with "Sign in again" when Apple's 30-day trust runs out. `rclone` and `fuse3` are installed on first use.
- *Page:* `kcm_photon_apple_icloud` (section `apple-devices`, order 20).
- *Not verified:* the whole sign-in against a real Apple ID (needs Roben), rclone's exact non-interactive question names for 2FA, that the copied remote works for Photos without a second code, iCloud's CalDAV/CardDAV discovery from the bare hosts in KDE's wizard.

**Built (third slice, 2026-11-30): AirPods.** LibrePods is in neither Arch nor the AUR, so Photon builds it (`packages/aur-vendored/librepods`, tag v1.0.4, the Qt app in `linux/`; upstream's Rust rewrite is still pre-release). `photon-apple airpods on` installs it on first use, adds BlueZ's `DeviceID = bluetooth:004C:0000:0000` to `/etc/bluetooth/main.conf` under a marker line (BlueZ has no drop-in folder; refused if the file already sets its own DeviceID) and restarts Bluetooth, adds WirePlumber's `bluez5.dummy-avrcp-player` for media keys, and starts LibrePods at login. `off` removes all of it. Page `kcm_photon_apple_airpods` (order 30) shows paired AirPods with BlueZ's battery and opens LibrePods for noise control. Not verified: that v1.0.4 builds with this PKGBUILD (CI will show), the DeviceID's side effects on other Bluetooth devices, and AAC on Arch's PipeWire with AirPods.

**Built (fourth slice, 2026-11-30): iPad as a second screen.** `photon-apple ipad start MODEL` installs `krfb` on first use, opens TCP 5901 in firewalld's home zone only (`photon-ipad-display` service), and runs `krfb-virtualmonitor` at the iPad's native resolution (half of it as the logical size, with scale 2; CI confirmed the option names and that `--resolution` is logical) as a transient user unit, with a per-user generated password. Page `kcm_photon_apple_ipad` (order 40): pick the iPad model, turn the screen on or off, and the address and password to type into a VNC app on the iPad. CI checks that `krfb-virtualmonitor` takes the options used. Not verified: latency and touch behaviour on a real iPad.

**Built (fifth slice, 2026-11-30): AirDrop and LocalSend.** LocalSend is installed from Flathub per user on the page's Install button (not in Arch's repositories). AirDrop: `opendrop-rs` is built for Photon from `main` (no upstream tags yet; commit to be pinned from the first CI log). `photon-apple airdrop status` lists Wi-Fi adapters with a verdict (`filin --check` once installed; before that by driver: carl9170 ok, mt76/mt79xx untested, iwlwifi and rtw88 no) and marks the adapter the PC is online through. `airdrop on DEV` refuses that adapter, starts `photon-airdrop-link@DEV.service` (filin as root with only CAP_NET_RAW and CAP_NET_ADMIN; NetworkManager takes the adapter back on stop) and the user's `photon-airdrop-receive.service` (luftlift into `~/Downloads/AirDrop`). Page `kcm_photon_apple_airdrop` (order 50). Not verified: anything with a real adapter; whether Roben's MT7922 works is the open question this page answers.

**Tested on Roben's MT7922 (2026-11-30): receive-only at the radio, so no AirDrop.** With the PC on Ethernet and NetworkManager not managing `wlp8s0`, `filin --check` passed and filin decoded AWDL channel sequences from three or four Apple peers on channel 44, so monitor mode and listening work. But `luftlift receive` never appeared in the iPhone's share sheet ("Everyone for 10 Minutes"), and its `/status` stayed at `mdns_query_rx 0`, `discover_count 0`. The iPhone never heard the PC, which means the injected data frames don't go out. So `filin --check` is not proof: the verdict now treats a pass as "untested", and a `NO_INJECT` table (`mt7921e`, `iwlwifi`, `rtw88_8822bu`) marks known-bad drivers "no" with a reason. When no adapter qualifies, the page says to plug in a carl9170 USB stick and use LocalSend meanwhile. For Roben: LocalSend now, and a carl9170 stick if AirDrop matters.

**Built (2026-11-30): Apple symbols in every KDE app.** KI18n, which every KDE app links, loads Qt's own catalogue `qt_<tag>.qm` from `/usr/share/qt6/translations` for the first UI language in `LANGUAGE`. `QKeySequence` builds its on-screen text from words in that catalogue's `QShortcut` context ("Ctrl", "Shift", "+", "Backspace"...). photon-apple ships two English variants that only rename those words: `qt_en_Psym` (Control ⌃, Meta ⌘) and `qt_en_Pmac` (with Mac-style shortcuts on: Control ⌘, Meta ❖). Joins use a hair space, because an empty translation counts as untranslated. `photon-apple symbols on|off` (and `mac-shortcuts`) put the matching tag first in Plasma's `plasma-localerc [Translations] LANGUAGE`. Plasma exports that at login, after the env scripts run, so an env script would be overwritten. Limits: English UI only (in another language the tag would replace Qt's real translations), takes effect at the next login, and the modifier order is Qt's (⌃⌥⇧⌘ for symbols, but ⌘⌥⇧ rather than macOS's ⇧⌘ with Mac-style shortcuts). Plain Qt apps that don't use KI18n (and GTK, Electron) keep the key names. Not verified: Plasma's Region & Language page with the tag in the list (changing the language there drops it until symbols are toggled again), and apps that parse shortcut text back with `NativeText`.

**Apple's iCloud app and iCloud Keychain (asked 2026-11-30; decided by Roben 2026-11-30: "no, lets just skip it for now").** Roben: "id also like a way for Photon to handle installing the iCloud app from apple if possible, for iCloud keychain etc". Findings:
- *iCloud for Windows under Wine or Proton: not feasible.* The current app, the only one with Passwords, is a Microsoft Store (UWP/MSIX) app; Wine does not run Store apps, and the one public attempt reports "little success - it's a UWP application" (au2001/icloud-passwords-firefox issue 34). Apple's browser extension (Chrome, Edge, Firefox v3.4.0) lists only macOS and iCloud for Windows as supported.
- *Apple's app in a Windows VM:* `icloud-passwords-linux` (deej1721) patches Apple's Chrome extension to talk to `iCloudPasswordsExtensionHelper.exe` inside a Windows 10/11 VM over SSH. Full autofill and saving, but needs a licensed Windows VM with TPM running and logged in whenever passwords are used, and the project has 2 commits.
- *Unofficial native client:* `iCloud-Keychain-for-Linux` (Sank6, MIT, about 70 stars, August 2026) signs in as a new Apple device through reverse-engineered APIs and an anisette server (Docker container), keeps a local encrypted copy, and fills passwords, TOTP codes and Hide My Email addresses in Chromium browsers and Firefox. Read-only (cannot save new passwords to iCloud), refreshes every 6 hours, stores its key in the GNOME keyring (needs porting to KWallet for Plasma), untested with Advanced Data Protection, and the author says it makes no attempt to hide from Apple.
- *Recommendation:* do not build it yet. Handing the whole keychain to a young reverse-engineered tool, or keeping a Windows VM running for autofill, are both poor trades on a daily desktop. Photon's iCloud page says plainly that Passwords is not available on Linux and points to the iPhone's Passwords app. Skipped for now (Roben); revisit if Apple or these projects change.

**Apple Music (asked and decided 2026-11-30).** Roben: "also include the Cider Apple Music client for music, unless making our own is somewhat viable?", then "ok no home-made app then". Cider is proprietary and paid (itch.io from $3.49; "distributed under a proprietary license", source not public; donor builds may not be redistributed), so Photon cannot put it in its repository or ISO. Cider Collective's own build is on Flathub (`sh.cider.Cider`, their .deb from repo.cider.sh), so Photon offers it as a one-click install from Flathub on an "Apple Music" page (`kcm_photon_apple_music`, order 35; `photon-apple music install|open`), and later in Welcome. Not built: an own client (MusicKit JS needs an Apple developer token and Widevine through a CastLabs Electron build; Apple's license terms for non-browser shells are unclear). Roben (2026-11-30): "recommend it on welcome but offer a free Apple Music alternative". The free option is Sidra (BlueOak-1.0.0, wraps music.apple.com with CastLabs Electron for Widevine), repackaged from its release .deb as `packages/sidra-bin` (1.3.2, checksum from the release page) and installed from Photon's repository on demand. Both are on the Apple Music page; the Welcome step (built by the apps thread) offers the same two, Cider first. Not verified: whether the Flathub build asks for the itch.io purchase or a Cider account.

**Not verified.** Everything above is from upstream documentation and source, not run: no Apple hardware, Bluetooth or monitor-mode Wi-Fi in CI. Arch package availability of LibrePods, LocalSend and KRFB's virtual monitor to check when building. AirDrop claims are the projects' own and not reproduced.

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

### D-35 · Own icons and sounds everywhere

**Asked (Roben, 2026-12-01):** "welcome doesnt have an icon, lots of system icons are still stock. i want everything to look & sound custom and suitable to Nightgrid".

**How (Claude).** One glyph set (about 140 line glyphs on a 64 grid, straight edges, square caps) shown three ways: a black tile for applications, settings pages and dialogs; a graphite sheet for file types; the bare glyph for devices, the panel and every size up to 24 px. Names are mapped to glyphs by rule, so each of Breeze's names in a context is covered instead of a hand-picked few: 242 settings pages, 36 categories, 194 devices, 522 file types, 369 status names, about 110 applications. Red stays an accent: the tick on Photon's own apps and on the error dialog. Sounds are synthesised in Python at build time (no samples, so no licence question): the first set (one glassy voice in D minor pentatonic) was turned down by Roben the same day: "the sounds should be more Nightgrid-like, terminal-ish cyberpunk inspiration. very tactile computer sounds". The second set (relay clacks, square-wave beeps and data chirps, still in a pentatonic scale) was "a step in the right direction, but they sound too upbeat. they need to be a bit more gritty and tactile". The third set is mechanism, not melody: relay thunks, switch ticks, drive-head seeks, a small motor running up or down, single low dull square-wave notes that never form a tune, a low buzz and static for errors; the whole mix low-passed near 4.5 kHz, saturated and reduced to 6 bits at 12 kHz. That mood was right ("great, now make it less chiptune, but keep the mood. make it digital without being chiptune or futuristic"), so the fourth set keeps the mechanism and drops what made it chiptune: no square waves, no bit crushing, no pitch sweeps. The one pitched voice is a muted sine knock with a little FM at its onset; drives and fans are band-limited noise at one pitch; errors are low overdriven thuds and noise grains. WAV, which libcanberra accepts next to Ogg.

| What was checked | Result | How |
|---|---|---|
| Names the desktop asks for, and Breeze's names per context | Listed | `ci/probe.sh`, "Package facts" run of 2026-12-01 |
| libcanberra reads `.wav` from a sound theme | Yes: suffixes `.disabled .oga .ogg .wav` | same run |
| Stock sound theme and its names | `ocean`, 40-odd names, all present in Photon | same run |
| Files installed, defaults set | Install test | `ci/vm/theme.sh` |

**Not verified:** how any of it sounds (no audio in CI; Roben rates the samples), and the small icons on a scaled 4K screen. **Not replaced:** Breeze's 4,350 action icons (one-colour line glyphs that already follow the colour scheme), third-party application icons (Steam, Zen, Fluxer keep their own), and Plasma's applet artwork. Plasma 6 does not play a login sound unless the user turns that notification on. Roben then asked for the login sound to be "a little longer (similar to Windows XP login sound length, and very symbolic of its identity)": it is 4.3 s and ends on Photon's motif (knock, knock-knock, one long low knock over a held fifth; E E B A, stepping down), and logout is the same motif going out in 2.2 s. Because it is the signature, Photon plays it itself at desktop start (`photon-login-sound`, an autostart entry using `pw-play`); `photon-login-sound off` silences it, and it respects "notification sounds off". The motif is Photon's own and quotes no other system's sound.

### D-36 · Animated backdrop with the name in it

**Asked (Roben, 2026-12-01):** "the background grid wallpaper should also have subtle glow animations following the grid lines", then "Photon branding should also be in it. and included in the subtle glow effect".

**How (Claude).** The wallpaper picture now carries the name ("// PHOTON ORCHESTRATOR", grey at rest, standing on the grid line one cell above the middle). A Plasma wallpaper plugin, `org.photon.grid` ("Photon Grid"), shows that picture and adds, on top: up to three short glow pulses that fade in at a crossing, run three to eight cells along a major line and fade out (white; about one in twelve is red), and a band of light that crosses the name every 11 to 25 seconds. It is the default wallpaper type for new users.

**Cost, and when it rests.** Plain Qt Quick rectangles and clipped images, no shader: nothing to compile and nothing GPU-specific. Between pulses nothing is redrawn. Everything stops while a maximised or fullscreen window is on the current desktop, on battery, and when desktop animations are switched off. In Idle Node the whole session is frozen, so it needs no rule. Game Mode has no desktop and so no wallpaper. The lock and login screens keep the still picture.

**Static fallback.** Wallpaper settings, "Glow pulses along the grid lines" off; or wallpaper type "Image" with the Photon picture, as before.

| Checked | How | Where |
|---|---|---|
| Plugin installed, new user's wallpaper type, no QML errors in the journal | Install test | `ci/vm/theme.sh` |
| Runs on a real Plasma session: picture drawn, wallpaper type `org.photon.grid`, nothing from the plugin in the journal, both optional parts loaded | Install test, run 46736189787 (44c459a), screenshots `theme-review/vm2-*.png` | `ci/vm/theme.sh` |
| Existing desktops with the plain Photon picture are switched over; other pictures are left alone | User migration `0002-grid-wallpaper.sh`, its file edit run locally on a sample | `packages/photon-migrate` |
| The look and timing | A rendered preview with the same numbers (`grid_wallpaper.py` constants), not the plugin itself | `theme-review/wallpaper-grid.mp4` |

**Not verified:** GPU and power cost on Roben's PC, the pause on battery (no battery in CI; it uses Plasma's `powermanagement` data source, loaded separately so that its absence cannot break the wallpaper), and per-screen behaviour with more than one monitor (a maximised window on any screen of the current desktop rests all of them).

### D-37 · Idle Node by itself

**Asked (Roben, 2026-12-01):** "a setting for Idle Node to trigger on its own under certain user defined conditions (for instance, after an extended period of inactivity)".

**How (Claude).** `photon-idle auto on|off|set` and a small root service, `photon-idle-auto`, that exists only while the setting is on. Idle Node starts when no key, mouse or controller button was used for the chosen time (default 30 minutes) and, for the last minute, nothing ran that freezing the session would interrupt: sound playing, a Steam or Wine game, network traffic above 250 kB/s, a busy processor or drive; optionally an SSH login; always a package transaction or a sleep/idle inhibitor. Each rule is a setting. An optional time window limits it to certain hours. Off by default, because Idle Node pauses everything in the session.

**Why input is read from /dev/input.** The service runs outside the session (it must work in Game Mode too, and survive the session being frozen). KDE's idle time is not available to a root service, and on Wayland `KIdleTime` only offers timeouts inside the session. `photon-idle-watch` already reads the input devices to end Idle Node; this uses the same source and keeps only "something was used, now".

| Checked | How | Where |
|---|---|---|
| Off by default; with a one minute limit an untouched VM enters Idle Node on its own; off again afterwards; the desktop survives | Install test | `ci/vm/gamemode.sh` |
| Schedule window across midnight, value checks | Run locally | this session |

**Not verified:** each hold-back rule against the real thing (a film in a browser, a Steam download, a running game) on Roben's PC; sound that goes only to Bluetooth or AirPlay is known not to be seen. The settings page in Control Center is the apps thread's part (`photon-idle auto --json`).

### D-38 · Classic AirPlay mode for media controls

**Asked (Roben, 2026-12-01):** music AirPlayed from the iPhone showed title, artist and art in Plasma's media player, but the progress bar stayed at 0:00 and pause and skip did nothing.

**Why.** shairport-sync in AirPlay 2 mode has no remote control ("Remote control facilities are not implemented", its `AIRPLAY2.md` at 5.0.4), and its MPRIS interface never sets `Position` (only `mpris:length`). Classic AirPlay has remote control through DACP and sends progress metadata.

**Decided (Roben, decision card):** add a classic mode as a setting, off by default. `AIRPLAY_AUDIO_MODE=classic` ("Classic AirPlay" on the AirPlay page) runs `shairport-sync-classic`, a classic-only build of the same version (new package, written for Photon), with a patch that sets MPRIS `Position` and `Rate` from the progress metadata and emits `Seeked`. It gives up AirPlay 2 grouping with HomePods, the Home app and buffered lossless audio.

**Not verified:** all of it on Roben's iPhone (needs the hardware).

### D-39 · The firewall survives a power cut after the first boot

**Seen (install test, runs on a4eecff and 0e36be4, 2026-12-01/02):** on a later boot, files written during the first boot were empty: once `/etc/firewalld/zones/home.xml` (firewalld then fails with `INVALID_ZONE: not a valid zone file: no element found` and stays failed on every boot), once the mark `/var/lib/photon/airplay-firewall-v2` together with the network's "home" setting (AirPlay then stays blocked, and the step never runs again because its mark exists).

**Cause.** The install test stops the first boot by killing the VM about 20 seconds after the desktop is up, which is a power cut. The first-boot firewall steps had written their files seconds before, and nothing had forced them to disk; btrfs keeps the file's name and loses its content. The same happens on a real computer that loses power right after its first boot. My first reading, two steps writing the home zone at once, was wrong: the second failure happened with the lock below already in place.

**Decided.**
- The first-boot steps (`photon-airplay firewall`, `photon-ssh firewall`) force their mark, firewalld's files and NetworkManager's to disk (`sync -f`) when done, and an empty mark counts as "not done" (`ConditionFileNotEmpty=!`, `-s` in the scripts).
- `photon-firewall-heal.service` runs before firewalld each time it starts and removes `.xml` files of size zero under `/etc/firewalld`; firewalld then uses its own default for that zone. Only empty files: a file with content is the user's, readable or not. `photon-firewall-repair.service` then puts back the rules whose first-boot step had finished. So a computer already hit repairs itself at the next boot.
- Kept from the first reading, as cheap insurance: everything of Photon's that changes the permanent firewall takes the lock `/run/photon-firewall.lock` around its changes and the reload, and a step writes its mark only when firewalld still runs afterwards.
- The install test keeps cutting the power after the first boot, on purpose: the later stages then prove that what the first boot wrote survived. (Pressing the VM's power button instead was tried and does nothing: Plasma takes the button and asks.) `photon-smoke` syncs before it reports.

**Limit:** the iPad display's port is not put back by the repair; it returns the next time the iPad display is switched on. Rules a user added by hand to a zone file that ended up empty are gone with it. Other first-boot marks of Photon's were not looked at for the same weakness.

**Verified (run on 9386ba4, all phases passed):** the first boot's files survive the power cut; the install test also empties `home.xml` and the AirPlay mark, starts firewalld and checks that it runs, that AirPlay and SSH are back in the home zone, SSH stays out of public and the network is in the home zone again (`ci/vm/airplay.sh`).

### D-40 · Power animations: login, wake, sleep, power off

**Asked (Roben, 2026-12-02):** "the startup sound is missing an appropriate and on-beat animation", then "one for when the computer wakes up, goes to sleep and powers down too", with "unique fitting sounds along with it, building on the same theme as the startup". He approved four previews ("these animations are good, push them to the next update").

**Decided.**
- One scene for all four (`packages/photon-theme/curtain.py`, generated to `/usr/share/photon/curtain/Curtain.qml`): two black shutters open from, or close to, one white line across the middle, moving with the sound's mechanism noise and resting on its clicks; the Photon name lights on each knock where the wallpaper has it, and a line of light runs along the grid. Red is in the name's `//` and in one line only. It is drawn over everything (layer shell, overlay layer), on every screen.
- Three new sounds in the login sound's family (`sounds.py`): `suspend-resume` (1.7 s, two rising knocks), `suspend-start` (1.8 s, two falling knocks), `system-shutdown` (3.1 s, the four knocks, a wind-down and a heavier last thunk). The scene's times are the sounds' event times, kept side by side in `curtain.py`.
- Sound and picture start together: `photon-curtain` brings the scene up in its first state, then starts the sound and tells the scene to go in the same moment.
- `photon-curtain.service` (user, with the Plasma session): the login scene at start, black until the desktop behind it is there; a delay lock at logind so sleep waits the 1.8 s of its scene; the wake scene on resume; the power-off scene as the session ends (the unit is ordered after the compositor, so it stops first). It replaces the autostart entry of `photon-login-sound`.
- Off with `photon-curtain off`; no pictures when the desktop's animations are switched off; the sounds follow the sound settings. Changing to Game Mode skips the power-off scene.
- A closing scene that is still black ends by itself (sleep after 8 s, power off after 20 s) if the computer did not go down, so a failed sleep cannot leave a black screen.

**Limits, not verified on hardware:** the power-off scene plays on logout and restart too (the session cannot tell them apart at that point). With "lock the screen after sleep" on, the lock screen is above everything and hides the wake scene; its sound still plays. The start of the login scene against the end of Plasma's own splash, and how tight sound and picture are on real audio hardware, need Roben's eyes and ears.

**Verified:** the install test (phase `curtain`) checks that the service runs and holds its delay lock, that the wake scene plays to its end, and takes a screenshot of the login scene stopped at 1.0 s.

**On Roben's computer (2026-12-03):** the sleep scene did not show at all, and
the wake scene was hidden behind the lock screen while its sound played.
Cause: Plasma locks the screen as the computer goes to sleep (`LockOnResume`,
on by default, also with automatic login), and from that moment KWin shows
only the lock screen's windows (`WindowItem` visibility in KWin: lock screen,
input method, or a window marked as a lock screen overlay). The VM test never
locked, so it never saw this.

- The scene's window is now opened by `photon-curtain-view` (photon-kcms,
  `src/curtain/`, a few lines of C++ around the same `Curtain.qml`). Right
  after each window is shown and before its first frame it sends KWin's
  `kde_lockscreen_overlay_v1.allow(surface)`, which marks the window as one to
  keep above the lock screen. The protocol is one request, so it is spoken
  with libwayland directly; `org.photon.curtain.desktop` names it in
  `X-KDE-Wayland-Interfaces` for KWin versions that ask for that. Without
  photon-kcms, `photon-curtain` falls back to the `qml` tool and the old
  behaviour.
- The sleep scene waits (up to 2 s) until the lock screen is up, then closes
  over it; started earlier, the lock screen would come up on top of it. The
  wake scene opens over the lock screen. With locking switched off both play
  over the desktop as before.
- logind's `InhibitDelayMaxSec` is raised to 10 s
  (`/usr/lib/systemd/logind.conf.d/50-photon-curtain.conf`): lock screen, first
  frame and 1.8 s of scene do not always fit the default 5 s.
- Install test: locks the session, plays the sleep scene, and leaves a
  half-open wake scene up for the screenshot, which must show the lock screen
  between the shutters. A real sleep and wake is still only tested on
  hardware (S3 in the CI VM is not dependable enough to gate on).

**Verified (2026-12-03, run 47202992168):** with the session locked in the
install test, the sleep scene reports "above the lock screen: yes", the wake
scene logs `PHOTON_CURTAIN_OVERLAY yes` (KWin 6.8 took the request), and the
screenshot shows the lock screen between the half-open shutters. Both checks
now fail the test instead of only reporting.

### D-41 · The wallet opens at a login without a password

**Asked (Roben, 2026-12-02):** "id also like KDE's wallet login request to be possible to set to 'remember password', so it doesnt keep asking every time the PC boots. its annoying". He logs in automatically.

**Checked.** On his computer `pam_kwallet5` is in `/usr/lib/pam.d/plasmalogin` and `plasmalogin-autologin` (his output, 2026-12-02), so the usual unlock is wired up. It opens the wallet with a key made from the password typed at login; an automatic login, and the login that brings the desktop back from Game Mode, type none. From kwallet-pam's and kwallet's sources (KDE/kwallet-pam `pam_kwallet.c`, KDE/kwallet `ksecretd/main.cpp`, read 2026-12-02): the key is PBKDF2-SHA512 of the password with the 56-byte salt in `~/.local/share/kwalletd/kdewallet.salt`, 50000 rounds, 56 bytes; the wallet service takes it with `--pam-login <pipe> <socket>` and then waits for the session's environment on that socket.

**Decided.** `photon-wallet` (photon-settings) keeps that key, not the password, in `~/.local/share/photon/wallet.key` (mode 600), and `photon-wallet.service` hands it to the wallet service at login through the same interface, before the desktop's own services start. `photon-wallet remember` asks for the wallet's password once and tries it before keeping anything; `forget` undoes it. A user with no wallet yet who logs in without a password gets one with a random password (kept in `wallet.password` beside the key), so a new automatic-login install never asks. A login with a password is left to kwallet-pam.

**What it is worth, plainly:** anyone who can read the user's files can open the wallet. That is the same exposure as an empty wallet password, and the same as the automatic login itself. It is not a protection against someone with the disk.

**Verified (install test, 2026-12-02/03, run 46987020512):** after a login
without a password the Secret Service collection `kdewallet` is unlocked
(`Locked` false) with the unit active; `remember` opens an existing wallet
from its password; a wrong password is refused and changes nothing. All three
are enforced in `ci/vm/integrations.sh`. Two things the first runs taught:
`org.kde.kwalletd6` `isOpen` is no measure (on a current kwallet it only knows
wallets opened through that layer), and the service that is started must not
inherit the caller's output, or a caller reading it never returns. Not yet seen
on Roben's own wallet, which has a password of his. A switch in Control Center
is the apps thread's part.

### D-42 · Photon Launcher replaces Kickoff

**Asked (Roben, 2026-12-02, photo of the menu on his TV):** Zen had no icon in the menu since the day before, and "the start menu could also see some sprucing up in style & features".

**Zen's icon.** Zen's "make Zen your default browser" prompt (Firefox's code) writes `~/.local/share/applications/userapp-Zen-*.desktop` (no icon, comment "Custom definition for Zen") and makes that copy the default browser. The menu's and the panel's browser pin is `preferred://browser`, so both showed the copy. Decided: `zen-browser-bin` sets the `DontCheckDefaultBrowser` policy (Photon already makes Zen the default, so the prompt has nothing to do), and user migration 0003 points the defaults back at `zen.desktop` and moves the copies to `~/.local/state/photon/migrate/0003-backup/`. Zen also gets a Photon icon (`zen-browser`: rings round a point, as Nightgrid lines).

**Launcher.** Kickoff's look comes mostly from its own QML, which a Plasma style can only recolour. Decided by Claude, shown to Roben with screenshots before merging: a launcher of Photon's own, `org.photon.launcher` (QML in `packages/photon-theme/launcher/`, on Plasma's kicker models, so search, favourites, recent use and app actions are Plasma's). Black, white and red from the theme's tokens, Nightgrid's cut-corner boxes, Rajdhani labels. Features: search over apps, files and settings with grouped results and Enter for the first; pinned apps (Kickoff's pins carry over) with pin, unpin and move in the right-click menu; recent apps and files; every app A to Z and by category ("Lost & Found" shown as "Other"); a red mark on newly installed apps; Game Mode and the session (lock, log out, sleep, restart, shut down) in the footer; Home folder and Control Center in the header. It provides `org.kde.plasma.launchermenu`, so the Meta key opens it.
- New users get it from the panel layout; user migration 0004 swaps Kickoff on existing panels (place, shortcut and pins kept). Panel edit mode, Show Alternatives brings Kickoff back.
- Restart and sleep have their own icons now (they shared the power symbol).

**Also found:** Plasma copies a colour scheme's colours into `~/.config/kdeglobals` when it applies it, so desktops set up before the palette changed (2026-12-01) kept the cyan-led colours. User migration 0005 copies the current Photon scheme's colours over that copy, for users on a Photon scheme only.

**Not verified:** the launcher on Roben's PC (VM screenshot only); drag and drop to reorder pins (not built; the menu has Move earlier/later).

### D-43 · Search by meaning, on this computer

**Asked (Roben, 2026-12-02):** "is it also possible to have natural language search?" Offered three ways (a local meaning-match, a small local language model, or a cloud model); Roben chose the local meaning-match: fast, on the CPU, nothing leaves the computer.

**Decided:** `photon-search`, a KRunner D-Bus runner, so the launcher and KRunner both get its results under "Suggested". The model is WordLlama's static word vectors (MIT, 16 MB, from its PyPI wheel, pinned): a sentence's vector is the average of its tokens' vectors, so a query costs milliseconds and needs only numpy. The tokenizer and pooling are reimplemented in Python (`photon_embed.py`); CI checks them against the real `wordllama` package. Indexed: installed apps, Control Center's pages (new `photon-control-center --list-json` with descriptions and keywords), and `intents.json`, plain phrases for pages and apps plus a few actions (Game Mode, lock, sleep, restart, shut down, log out, trash). Rejected: a language model on the CPU (seconds per query and hundreds of MB, for a menu); sending queries to a cloud model (Roben's choice, and a menu should work offline).

**Verified:** 38 of 39 test questions, worded differently from the phrases, find the right entry first on a miniature Photon desktop (`packages/photon-search/queries.json`); nonsense finds nothing. The install test asks the running service "make the screen warmer" and requires Night Light first.

**Limits:** English only (the vectors are English). Word vectors miss idioms ("touch up a photo" does not find GIMP). Results appear only for what is installed.

### D-44 · Tailscale built in

**Asked (Roben, 2026-12-02):** Tailscale built in at the OS level, reachable from Control Center.

**Decided (by Claude; confirmed by Roben 2026-12-03, all four points as written).**
- **Package:** Arch's own `tailscale` from [extra], not a copy in [photon]. It is Arch's base repository, not a third party, so D-32 holds, and it follows Tailscale's releases within days with no bump from us. New package `photon-tailscale` adds the Photon parts and comes with the desktop.
- **Off until turned on.** `tailscaled` is not enabled by default, like SSH (D-23). Control Center's Tailscale page (Network section, also linked from Home network) has "Turn on": one password, then it starts `tailscaled` now and at boot, makes that user Tailscale's *operator*, and opens the sign-in page in the browser. Because the user is the operator, every other switch on the page (connect, exit node, DNS, subnet routes, Tailscale SSH, sign out) works without a password afterwards. Reading the page never asks: `tailscaled`'s socket lets any user read state. Turning it off and offering this computer as an exit node ask again (`org.photon.tailscale.manage`, password kept for a few minutes).
- **DNS through systemd-resolved,** from the moment Tailscale is turned on. Without it Tailscale writes `/etc/resolv.conf` itself and NetworkManager overwrites it again, so MagicDNS names come and go. "On" starts `systemd-resolved`, points `/etc/resolv.conf` at its stub and tells NetworkManager to feed it (`/etc/NetworkManager/conf.d/50-photon-resolved.conf`). If names stop resolving after the switch, it is undone and the page says MagicDNS will not work. resolved's own mDNS and LLMNR are off: Avahi answers mDNS for AirPlay and printers.
- **The tailnet is the home network** in the firewall: `tailscale0` goes into the home zone, so what home allows (SSH when Remote access is on, AirPlay) is reachable from your own devices over Tailscale, and nothing else is. The firewall repair (D-39) puts it back.
- **Exit node:** using one of your devices as exit node is a dropdown, with "Allow local network access". Offering this computer as one turns on IP forwarding (`/etc/sysctl.d/90-photon-tailscale-exit.conf`) and a firewalld policy `photon-tailscale-exit` (from the home zone to any zone, accept); the admin console must still approve it. Turning the offer off removes the policy at once; forwarding itself stays on until the next restart, in case something else (a VM) relies on it by then.

**Not done:** Taildrop (sending files) and a panel icon. Tailscale's own tray (`tailscale systray`) draws Tailscale's logo, which D-35 rules out; a Photon tray icon or a Plasma widget can come later if wanted.

### D-45 · GPL-3.0, and work ported from Ryoku

**Asked (Roben, 2026-12-02):** after comparing Photon with Ryoku (his copy at `TheRoben-Dev/photon-meridian`, Ryoku 1.1.0): keep building Photon, "find design elements and features we can use in that repo and port it to Photon", credit it in the README, and switch Photon's license to GPL-3 to match. He also asked for a lot of Ryoku's look and customization, "with a Nightgrid coat of paint".

**Checked.** Ryoku is Arch, pacman, Btrfs, snapper and Limine like Photon, with Hyprland, niri or Wayfire and its own Quickshell shell instead of Plasma. Its desktop does not port as code, but its system pieces and ideas do. Ryoku is GPL-3.0; its own packages say GPL-3.0-or-later.

**Decided.**
- Photon is GPL-3.0-or-later from now on: `LICENSE`, every `photon-*` package, and the theme metadata. Packaged outside software keeps its own license. `NOTICE` lists what came from Ryoku.
- **Boot guard and `photon-rollback`** (photon-boot), after Ryoku's `ryoku rollback` and boot guard. Ryoku moves only its own package set and reverts it in place. A Photon update moves the whole system, so the revert is the snapshot from before the update. After an update, two finished boots without a desktop send the next boot to that snapshot, once. Nothing is restored unattended. `photon-rollback keep` makes it permanent when the person says so. `photon-rollback` also lists updates with the packages each changed, and `photon-rollback boot <id>` starts one by hand.
- **Hardware defaults** from Ryoku's `system/hardware`: Bluetooth autosuspend off (audio drops on MT7922 and similar), HDA codec power saving off (clicks, and HDMI audio losing its first second), Xbox controllers over Bluetooth (`disable_ertm`), `uinput` at boot, split-lock mitigation off for games, and the Wi-Fi country from the time zone so 5 GHz works.
- **Look and customization** are the theme thread's work ("Refine the Nightgrid theme style"), built on `org.photon.ui`.

**Not taken:** Ryoku's AUR set, its CachyOS repositories and its own package repository (D-32), Rashin, the Void, Fedora and NixOS editions, and the BlueZ restart workaround (a Bluetooth restart at every login is too blunt while the bug is not seen here).

**Not verified yet:** the boot guard on real hardware. CI covers its logic (`ci/tests/rollback.sh`) and the snapshot boot it starts (`ci/vm/rollback.sh` now goes through `photon-rollback`), not two real failed boots.

### D-46 · Looks: one switch for the whole desktop

**Asked (Roben, 2026-12-02):** "im absolutely in love with how Ryoku looks, so that but with a Nightgrid coat of paint", and take a lot of Ryoku's theming and customization. He picked five Looks from the mockup (`ryoku-port/looks-page.png`): "Go ahead with those, we might expand it in the future".

**Decided.**
- A **Look** is a palette over Nightgrid's shapes. `packages/photon-theme/looks.json` lists them: Dossier (default), Graphite, Blackout (pure black for OLED), Paper (light) and Mono (no red). Each starts from the dossier palette and replaces what it names. Neutrals lead and red stays the only accent (Mono has none).
- `generate.py` builds every piece that carries colour for each Look: colour scheme, Konsole colours, wallpaper and the animated grid, Kvantum, window frames, Plasma style, icons and the four folder styles, the boot menu, and photon-ui's `Look.qml`. A `look.json` manifest names them. Adding a Look is one entry in `looks.json`; the switcher and the page read the manifests and need no change.
- `photon-look` (photon-theme) switches it all in the user's own settings, live, with no log-out and no password. It also sets the panel style (top bar, rail, island, classic: where the main panel sits and how wide it is, widgets untouched), the folder style and motion (full, reduced, off). `photon-look undo` goes back one step. A wallpaper the user chose themselves is left alone; only Photon's own pictures follow the Look.
- **Control Center > Appearance > Looks** (`kcm_photon_looks`), after the Ryoku Hub's scheme picker: cards drawn in each Look's colours, panel style sketches, folder and motion chips, Ctrl+Z to undo.
- The **boot menu** is shared by every user, so it does not follow a Look by itself. The page has a button for it, which asks for an administrator's password (`photon-look boot`, polkit `org.photon.theme.boot`), and only when pressed.

**Desktop widgets** (2026-12-04, PR pending Roben's review): Photon Clock (figures or dial), Telemetry, Now Playing and System Status, in photon-ui (`org.photon.desk` faces, `org.photon.widget.*` plasmoids). They follow the Look live: `Tokens.useLook()` takes a new Look's file, and each widget's `LookWatch` calls it shortly after the colour scheme changes.

**Not yet:** "carry the Look into apps" (GTK, Flatpak, Zen) and a Red signal switch. The launcher follows the Look (its own change, 2026-12-03). The login screen, splash, power animations and Plymouth stay Dossier.

**Not verified yet:** switching on real hardware. CI covers the files and the switcher (`ci/tests/look.sh`) and a switch in a running Plasma session (`ci/vm/theme.sh`, phase `looks`).

### D-47 · Claude Code, installed per user

**Asked (Roben, 2026-12-03):** Claude Code on Photon, packaged into Photon's repo so it fits D-32 and updates without manual bumps.

**Checked.** Claude Code is proprietary: its license reads "© Anthropic PBC. All rights reserved", with use under Anthropic's Commercial Terms. Nothing there allows putting its binary on Photon's public GitHub Releases, so a repackaged `claude-code-bin` in [photon] is out. Anthropic does publish signed apt, dnf and apk repositories, but no pacman one, and D-32 rules out an outside repository anyway. The AUR packages download the binary on the user's machine at build time, which is not redistribution but would need a bump for every release.

**Decided (by Claude).**
- New package `photon-claude-code` puts `claude` on the PATH as a small launcher. The first time it runs, it installs Claude Code with Anthropic's own installer (`claude.ai/install.sh`, which checks the download's checksum) into that user's `~/.local`, then starts it. After that it only starts it.
- **Updates:** Claude Code's own background updater keeps it current, per user, on Anthropic's `latest` channel (`PHOTON_CLAUDE_CHANNEL=stable claude --photon-reinstall` switches to the week-old one, or `autoUpdatesChannel` in `~/.claude/settings.json`). The package has no version to raise, so `ci/check-updates.sh` does not track it, and pacman never reaches Anthropic: an outage there cannot hold up an OS update.
- **Optional,** not in `photon-desktop`: `sudo pacman -S photon-claude-code`. It `provides` and `conflicts` `claude-code` so an AUR copy cannot fight it over `/usr/bin/claude`.
- No menu entry or icon: it is a terminal program.

**Tradeoff:** Claude Code itself is not a pacman package, so `pacman -Syu` does not update it and removing the package leaves `~/.local/share/claude` behind (`rm -rf ~/.local/share/claude ~/.local/bin/claude` clears it). `claude --photon-reinstall` repairs a broken install.

### D-48 · Lock keys: Photon's own indicator, never focused

**Asked (Roben, 2026-12-03):** Caps Lock and Num Lock "pop up in the center and block additional typing until they go away (or are manually dismissed)".

**Found.** The popup is OpenLogi's (`openlogi-bin`, the Logitech settings app), not Plasma's or Photon's. Its overlay opens the lock-key indicator as an ordinary centred window (`crates/openlogi-overlay/src/lock_key.rs`, app id `openlogi-lock-key-osd`); on Wayland `focus: false` cannot be honoured for a toplevel, so KWin focuses it and key presses land in it. OpenLogi uses layer shell only for its battery notices.

**Decided.**
- `photon-lockkeys` (photon-kcms, user unit `photon-lockkeys.service`): a 264×52 dossier strip at the bottom centre of the active screen, 24 px above the panel, for 1.5 s on each change. Layer shell overlay, no keyboard interactivity, no input region: it cannot take focus or a click. Lock state from KModifierKeyInfo (KWin's `org_kde_kwin_keystate`, granted in `org.photon.lockkeys.desktop`), so it covers every keyboard. Red only as the mark on the key when a lock turns on; colours from the active Look. Design approved by Roben (`theme-review/lock-keys/`). `photonrc [LockKeys] Indicator=false` turns it off.
- OpenLogi's own popup is turned off once per user (`[app_settings] lock_key_notifications = false`, by `photon-lockkeys-openlogi`, recorded as `photonrc [LockKeys] OpenLogiQuieted`). A value the user already set is kept, and turning it back on in OpenLogi sticks.
- Safety net: `/etc/xdg/kwinrulesrc` (photon-desktop) forces `openlogi-lock-key-osd` to never accept focus.
- Upstream request: `docs/upstream-requests/openlogi.md`.

### D-49 · The Claude desktop app, fetched from Anthropic

**Asked (Roben, 2026-12-03):** the Claude desktop app (Chat, Cowork, Claude Code desktop) on Photon, next to the `claude` command from D-47.

**Checked.** Anthropic's Linux desktop app is a beta and comes only as a .deb from their signed apt repository (`downloads.claude.ai/claude-desktop/apt/stable`, amd64 and arm64). Their docs support Debian and Ubuntu and point Arch users to the CLI. It is proprietary, so Photon may not put it on its own GitHub Releases. In a clean Arch container the unpacked .deb starts and loads claude.ai with Arch's libraries. Cowork's start-up check looks for Debian's paths: `/usr/bin/qemu-system-x86_64` (Arch has it), `/usr/share/OVMF/OVMF_CODE_4M.fd` and its `OVMF_VARS_4M.fd` (Arch: `/usr/share/OVMF` is a link to `/usr/share/edk2`, files `x64/OVMF_CODE.4m.fd`), and virtiofsd in `/usr/libexec` or `/usr/bin` (Arch: `/usr/lib/virtiofsd`). It needs read and write on `/dev/kvm` and `/dev/vhost-vsock`; Arch's udev makes both 0666, so no `kvm` group is needed. Sign-in goes to KDE Wallet over its own D-Bus calls, which D-41 unlocks at login.

**Decided (by Claude).**
- Optional package `photon-claude-desktop`, not in `photon-desktop`. It ships no Anthropic file. `photon-claude-desktop update` (root) downloads Anthropic's `key.asc` and accepts it only with fingerprint `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE` (the one in Anthropic's docs), checks the `Release` signature and its Valid-Until, checks `Packages` and then the .deb against the SHA-256 sums from there, and unpacks `usr/lib/claude-desktop` into `/opt/claude-desktop/<version>` with an atomic `current` link. It keeps the version before too (an open window still reads its files), drops the set-uid bit from `chrome-sandbox` (Arch allows user namespaces, so Chromium's own sandbox works without it), and never runs the .deb's maintainer scripts (they add an apt source and AppArmor profile Photon has no use for).
- **Updates:** Linux builds don't update themselves, and pacman can't track a package Photon may not host. `photon-claude-desktop-update.timer` checks daily. A new version is used from the next start of Claude. pacman never contacts Anthropic, and installing the package only starts the download in the background, so an outage there cannot hold up `pacman -Syu` (D-32). `ci/check-updates.sh` doesn't track it: there is nothing to bump.
- **First start:** the menu entry runs `/usr/bin/claude-desktop`, which starts the download service when the app isn't there yet. A polkit rule lets a local, active user start that one unit without a password, and nothing else.
- **Cowork:** depends on `qemu-system-x86`, `edk2-ovmf` and `virtiofsd`, adds the links Cowork looks for (`/usr/share/edk2/OVMF_{CODE,VARS}_4M.fd`, `/usr/libexec/virtiofsd`), and loads `vhost_vsock` at boot.
- Removing the package removes `/opt/claude-desktop`.

**Known gaps (Anthropic's beta):** no Computer Use or dictation on Linux; Quick Entry on Wayland needs the GlobalShortcuts portal (Plasma 6's portal has one). Anthropic doesn't support Arch, so a release may need a fix on Photon's side; the CI install test starts the app in Plasma Wayland on every build to catch that (reported, not enforced, because it downloads from Anthropic).

### D-50 · No stock icon, pointer or sound left; the dossier pass

**Asked (Roben, 2026-12-04):** "the last stock icons & sounds ... redesign them to fit Dossier". Standing rule from 2026-12-01: everything must look and sound custom; outside apps keep their own mark and colour (2026-12-02).

**What was still stock.** Breeze's 4,354 action icons (menus, toolbars, buttons), the busy spinner, 34 emoji, about 100 tray icons with no Photon rule (clipboard, disks, Night Light, avatars, temperatures...), 24 pointer shapes (busy, forbidden, grab, help, copy, link...), and about 30 sounds that came from the freedesktop theme (new mail, window attention, camera shutter, network up and down, the speaker test).

**Decided (by Claude, shown to Roben before merging).**
- **Dossier plates.** Application, settings and dialog icons sit on a square plate with one chamfer (bottom right), flat ink, a 1.5 unit rule and a registration cross on the top left corner, as in the dossier language sheet. The red mark is a line along the chamfer, on Photon's own apps only. Outside apps get the same plate under their own mark.
- **Files show a code, not a picture of one** (dossier rule "codes instead"): the sheet carries the kind's glyph and its code in JetBrains Mono caps ("PDF", "PY", "MP3"), drawn as outlines so no font has to be present.
- **Folders** lose their gradient (flat ink plates); the four finishes stay.
- **Action icons** (`dossier_actions.py`): line glyphs in the colour scheme's text colour, chosen by what a name says, with a corner mark for add, remove, edit, find and the like. 4,023 of 4,354 names are drawn; the other 331 are asked for only by applications Photon doesn't ship (Gnumeric, LabPlot, Umbrello, KStars, Amarok...), and a wrong picture is worse than Breeze's right one there.
- **Pointers:** every shape, black with a paper edge; busy and progress are the dossier ring of ticks with one lit, animated.
- **Sounds:** every name the freedesktop theme has is drawn in the approved style (tour 4). The alerts also exist redone as a record being kept, a second theme `Photon Dossier` (dot-matrix print head, rubber stamp, paper feed), which inherits the rest and the login signature from `Photon`. `Photon` stays the default until Roben picks.
