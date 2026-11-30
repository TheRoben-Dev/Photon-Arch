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

**Status:** Changed 2026-11-30. UEFI only stands. "No Secure Boot" is replaced by the plan below, after Roben's install on his desktop stopped at a Secure Boot error (Secure Boot was on; the ISO and the installed boot chain are unsigned). Nothing of it is built yet. Roben decided on 2026-11-30 that both parts are in v0.1.

**Why it matters here.** A gaming desktop that dual boots Windows often has Secure Boot on, because Windows 11 and some anti-cheat on the Windows side expect it. Turning it off to install works, but it is the first thing a new install runs into.

**Plan, in two parts.**

1. *Installed system: own keys with `sbctl`* (official repos). A command `photon-secureboot` and a page in Photon Settings: check that the firmware is in Setup Mode, `sbctl create-keys`, `sbctl enroll-keys --microsoft` (Microsoft's keys stay enrolled so that Windows and the option ROMs of graphics cards keep working; enrolling without them can leave a board without display output), sign Limine's EFI binary and the kernels, and keep them signed on every update. Limine reads its config and kernels from the ESP unverified unless the config's hash is enrolled into the binary (`limine enroll-config`), so the plan is unified kernel images, signed, plus the enrolled config hash; snapshot entries must keep working with that. Opt-in: it changes firmware key storage, so the user starts it, and the install itself still happens with Secure Boot off or in Setup Mode.
2. *ISO that boots with Secure Boot on: a Microsoft-signed shim* taken from another distribution (Fedora's or Ubuntu's, as `shim-signed` does) in front of systemd-boot, with a one-time key enrollment in MokManager at first boot. A shim signed for Photon itself is not realistic for a personal distro (Microsoft's shim review). After part 1.

**Checked 2026-11-30 (source of `limine-entry-tool` 1.41.0, the vendored version).** The tool has the pieces: it signs boot files through `sbctl` when that is installed (optional dependency), `ENABLE_UKI=yes` builds unified kernel images in `EFI/Linux/`, `ENABLE_ENROLL_LIMINE_CONFIG=yes` with the hooks `limine-reset-enroll` and `limine-enroll-config` re-enrolls the config checksum after each kernel change, and its notes cover Snapper together with Secure Boot (snapshot entries pass the command line from `limine.conf`). Its warning stands: with enrollment on, a `limine.conf` edited by hand without `limine-enroll-config` does not boot. Not run yet.

**Not verified, to check when the work starts.** Whether `limine-snapper-sync` re-enrolls after it rewrites the snapshot entries. Whether Arch's kernel refuses unsigned DKMS modules under Secure Boot (expected: no, Arch does not enforce module signatures or lockdown by default, which would make the NVIDIA concern in the first version of this decision moot). Whether Roben's board offers Setup Mode and which Microsoft CA generation it trusts (2011 or 2023), which decides which third-party shim still boots. Testing: OVMF with Secure Boot and enrolled keys in CI for part 1; the firmware steps themselves only on his hardware (M8).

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
