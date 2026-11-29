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
| `gamescope-session-git`, `gamescope-session-steam-git` | AUR | Checked (search) |
| CachyOS packaging | `CachyOS-PKGBUILDS` has `limine`, `cachyos-snapper-support`, `nvidia/nvidia-580xx`, `handheld`, `umu-launcher`, `chwd`, `cachyos-calamares` | Checked (source) |
| `limine-snapper-sync`, `limine-mkinitcpio-hook` | AUR, and `limine-snapper-sync` is in the CachyOS repo | Checked (search) |
| `ananicy-cpp` in `extra` | 1.2.0-1 | Checked (search) |
| `gpu-screen-recorder-ui` in `extra` | 1.11.6-1 | Checked (search) |
| Everything else (Bottles, ProtonPlus, Calamares, grub-btrfs, paru, fonts, PackageKit guidance, shairport-sync ports and MPRIS, Plasma Login Manager features) | | Not verified |

---

## D-01 · Distro name and slug

**Status:** Proposed. **Needs Roben.**

**Context.** The name must not contain "Arch" (Arch trademark policy) and must not use CD Projekt Red assets or names. The project and repository are called "Photon Arch" / `Photon-Arch`.

**Findings.**
- "Photon Arch" cannot be the distro name because of "Arch". The repository name can stay; it is not the product name. Renaming it later is cheap if wanted.
- "Photon" alone is also a poor choice: **Photon OS** is an existing Linux distribution from VMware (Broadcom).
- The app is called Nightgrid, and the distro prefix must not collide with `nightgrid-bin` and `nightgrid-node`.

**Options.**

| Name | Slug / package prefix | Notes |
|---|---|---|
| **Nightgrid OS** | `ngos` | Says what it is: the OS built around Nightgrid. Prefix `ngos-` avoids clashing with the app's package names. |
| Gridline | `gridline` | Short, fits the grid and terminal look. |
| Lumenfall | `lumenfall` | Keeps the light theme of Photon, Luma, Lightcone, Scanline. |
| Darkwire | `darkwire` | Terminal flavour. Generic enough that other projects may use it. |

**Recommendation.** **Nightgrid OS**, slug `ngos`, repos `[ngos]`, `[ngos-testing]`, `[ngos-dev]`. None of these were checked against trademark registers or existing projects beyond the Photon OS clash. Do that check before v0.1.

**Until decided.** Docs say `<distro>`. Directories use the literal prefix `distro-` because `<` and `>` are not valid in Windows file names and Roben's main platform is Windows. The rename is one mechanical `git mv` pass.

## D-02 · CachyOS repos or pure Arch

**Status:** Proposed.

**Options.** (a) Pure Arch `core`/`extra`/`multilib` plus `[<distro>]`. (b) Add the CachyOS repos above Arch as CachyOS intends, with x86-64-v3/v4 picked by the installer. (c) Pure Arch, and vendor only the specific CachyOS packages wanted into `[<distro>]`.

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

**To verify at M3.** Current versions and dependencies of the two AUR packages (not readable from here), and a rollback from the boot menu in a VM.

## D-05 · Display manager

**Status:** Proposed.

**Recommendation.** **SDDM for v0.1.** Reasons: custom QML themes are well understood (R6), and the gamescope session-switching scripts in the ecosystem assume SDDM's autologin configuration. Plasma Login Manager is now packaged by Arch (6.8.3 in `extra-testing`), so it is a real option, not a future one.

**Re-evaluate at M7**, when session switching exists and can be tested against both. Questions to answer then, none verified yet: does Plasma Login Manager support per-boot autologin session selection the way the switch script needs, how is it themed, and does KDE still maintain SDDM's Plasma integration.

## D-06 · gamescope session flavor

**Status:** Proposed.

**Recommendation.** **ChimeraOS `gamescope-session` + `gamescope-session-steam`**, vendored from their git repositories at pinned commits into `[<distro>]`. `gamescope-session-steam` ships `steamos-session-select`, which calls `/usr/lib/os-session-select` if it exists. `distro-gamemode` provides that hook, so Steam's "Switch to Desktop" runs our code without patching upstream.

**Why not the CachyOS variant.** It lives in their `handheld` packaging and is tuned for their handheld edition and repos. Taking the upstream it derives from keeps fewer assumptions.

**Risks.** `gamescope-session-steam` has had no commits since 2024-12, so Steam client changes may need local patches. NVIDIA under gamescope has a history of problems and can only be judged on the real desktop (M8).

**Design points for M7.** Switching writes an SDDM autologin drop-in for the next session and restarts the session, with no password. A failure counter makes the next boot land in Plasma if Game Mode fails to start. "Return to Game Mode" is a desktop entry calling the same switch tool.

## D-07 · shairport-sync as system or user service

**Status:** Proposed.

**Recommendation.** **Per-user service** (systemd user unit, enabled for all users by a user preset), with the PipeWire backend. `nqptp` stays a **system** service because it needs privileged PTP ports. Reasons: PipeWire runs per user, so a system-level shairport-sync cannot reach the logged-in user's audio graph without workarounds, and would fight it. A user unit starts with the session in both Plasma and Game Mode, since both run as the same user.

**Trade-off.** No AirPlay receiver at the login screen or before login. With autologin this is not noticeable.

**To verify at M6.** Whether Arch's build includes the MPRIS or D-Bus interface (the package page lists no D-Bus runtime dependency, so probably not). If missing, vendor a rebuild with it enabled.

## D-08 · shairport-sync and UxPlay coexistence

**Status:** Proposed.

**Recommendation.** **Run both, with distinct names and ports.** shairport-sync advertises as `<Host>`. UxPlay advertises as `<Host> Screen` and is moved off its legacy ports with `-p <base>` so it cannot overlap shairport-sync's AirPlay 2 port. Both read `/etc/<distro>/airplay.conf` through a small generator. UxPlay runs as a toggleable user service that opens fullscreen when a client connects.

**Fallback.** If real-hardware testing shows the two confuse Apple clients, switch to an explicit mode (Speaker or Screen) in the settings UI. The config format allows either.

**To verify at M6.** shairport-sync's exact AirPlay 2 ports (believed TCP 7000 and NQPTP UDP 319/320, not verified), the final port list for the firewalld service, and behaviour with an iPhone and a Mac.

## D-09 · Kvantum or Breeze-derived styling

**Status:** Proposed.

**Recommendation.** **Breeze-derived, no Kvantum.** Generate a color scheme, a Plasma style, an Aurorae window decoration (for the chamfered corners), and GTK 3/4 colours from `tokens.json`. Qt widgets keep the Breeze widget style with Nightgrid colours.

**What this gives up.** Chamfered buttons and inputs inside Qt apps. Those would need Kvantum or a custom QStyle. Kvantum is a third-party engine with a history of breaking on Plasma and Qt updates, which conflicts with R10. The chamfer shows in decorations, panels, the login screen, the boot path and wallpapers. Revisit after M4 screenshots if it looks too stock.

## D-10 · AUR helper

**Status:** Proposed.

**Recommendation.** **Provide `paru` in `[<distro>]`, do not preinstall it.** AUR packages are outside the update channel, the acceptance test and migrations, so they are the most likely thing to break an update. Offering it as a one-click install keeps it available without making it a default dependency. Roben can flip this to preinstalled; it is his machine.

## D-11 · Package repo hosting

**Status:** Proposed. **Publishing needs Roben's go-ahead at M1.**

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
- `[<distro>-dev]`: every commit on `main` that passes package builds. Optional on installed systems.
- `[<distro>-testing]`: built from `main` on demand or nightly, after packages pass `namcap`, clean-chroot builds and the ISO smoke test.
- `[<distro>]` (stable): promoted **manually** by a workflow run. Promotion copies the exact signed files from testing. Nothing is rebuilt.
- **Gate:** the upgrade acceptance test (previous stable in a VM, switch to testing, `pacman -Syu`, reboot, verify services, theme and migrations).

**Open sub-question.** Arch itself keeps rolling underneath all three channels, so an Arch update can break a stable system without any change of ours. The acceptance test catches it only when it runs. Option: stable pins Arch to a dated Arch Linux Archive snapshot that advances with each promotion. That makes stable reproducible but delays security updates. Recommendation: do not pin in v0.1, run the acceptance test nightly against current Arch, and decide after a few months of data.

## D-14 · Update UI

**Status:** Proposed.

**Recommendation.** **Discover plus a custom "System Update" view.** Discover handles Flatpaks and app browsing. System package updates go through our own small updater, which runs pacman, shows channel, version, pending migrations, changelog and the latest snapshot, and notifies. Reason: Arch has long advised against updating the system through PackageKit, which is what Discover uses for pacman packages (not verified today; confirm at M1). Order: a CLI (`<distro>-update`) and notifier in M1, the graphical view at M9, sharing a look with the AirPlay settings module.

## D-15 · `.exe` handler building blocks

**Status:** Proposed.

**Recommendation.** **As briefed: Bottles (Flatpak) for apps, `umu-launcher` for games, system `wine` + `winetricks` as fallback.** `umu-launcher` 1.4.4 is in `multilib` (checked).

**To verify at M7.** Bottles' current maintenance state and whether its command-line interface can create a bottle and run an installer unattended from the Flatpak; how Bottles exports desktop entries from the sandbox (it needs access to `~/.local/share/applications`); and that the handler never registers binfmt auto-run.

---

## Additional decisions found during M0

### D-16 · Lightcone and Savefile roles

**Status:** Proposed. **Needs Roben.** Lightcone has no code. Cnema is Savefile, a clip recorder, not a player. Recommendation: no Lightcone package until it exists; a stock video player as default handler; `savefile-bin` built but optional until Wayland capture works. See `app-integration.md`.

### D-17 · App self-updaters under pacman

**Status:** Proposed. All four packaged apps update themselves in place. Recommendation: request a packaged-install switch upstream (`upstream-requests/README.md`), and until it exists install to root-owned paths so the updater cannot modify package files.

### D-18 · Nightgrid Node

**Status:** Proposed. Recommendation: not packaged, not installed by default. It is a server agent with its own install and upgrade model.

### D-19 · Firmware and boot mode

**Status:** Proposed. UEFI only for v0.1, no Secure Boot. Secure Boot with DKMS NVIDIA modules needs key enrollment and module signing, which is a project of its own. Revisit after v0.1.
