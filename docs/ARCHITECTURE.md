# Architecture

How Photon Orchestrator is put together. This describes the target for v0.1 and follows the recommendations in [DECISIONS.md](DECISIONS.md). Where a decision is still open, the text names it.

## One rule

**The OS is Arch packages plus packages from `[photon]`.** Everything that makes the distro different is in a package from this repository. The ISO and the installer contain no configuration or logic that a package does not also deliver. That is what lets an installed system follow every change through `pacman -Syu` with no reinstall (R10).

## Layers

```
┌──────────────────────────────────────────────────────────────────────┐
│ Sessions      Plasma (Wayland)                Game Mode (gamescope)  │
│               Plasma Login Manager, autologin session switching      │
├──────────────────────────────────────────────────────────────────────┤
│ Apps          nightgrid-bin  luma-modman-bin  scanline-bin           │
│               savefile-bin (optional)   Flatpaks: Bottles, others    │
├──────────────────────────────────────────────────────────────────────┤
│ Distro        photon-theme    photon-airplay   photon-gamemode       │
│ features      photon-winapps  photon-nvidia    update view           │
├──────────────────────────────────────────────────────────────────────┤
│ Distro core   photon-keyring  photon-release   photon-migrate        │
│               photon-settings photon-desktop   photon-gaming         │
├──────────────────────────────────────────────────────────────────────┤
│ Base          Arch core / extra / multilib                           │
│               linux-zen + linux-lts, Limine, Btrfs + snapper,        │
│               PipeWire, NetworkManager, firewalld                    │
└──────────────────────────────────────────────────────────────────────┘
```

## Packages

| Package | Kind | Owns |
|---|---|---|
| `photon-keyring` | data | Repo signing keys, trusted and revoked lists, populate hook |
| `photon-release` | data + tool | `os-release` fields, version and build ID, `photon-channel`, pacman repo include file |
| `photon-migrate` | tool | Migration runner, versioned migrations, pacman hook, user login unit |
| `photon-settings` | config | sysctl.d, udev rules, mkinitcpio drop-ins, systemd presets, pacman hooks, snapper config, `/etc/skel`, firewalld defaults |
| `photon-theme` | data + generator | `tokens.json`, generator, and every generated theme artifact |
| `photon-desktop` | meta | Plasma, everyday apps, codecs, printing, Bluetooth, Flatpak + Flathub, fonts |
| `photon-boot` | config | Installed systems: Limine, boot entries per kernel, snapper config template, `snap-pac`, snapshot entries in the boot menu, initramfs hooks |
| `photon-installer` | tool | Live medium: `photon-install` (scripted; Calamares drives the same steps at M9) and the unattended install for CI |
| `photon-live` | config + tool | Live medium only: live user, autologin, pacman keyring on tmpfs. Inert on an installed system; the installer does not install it |
| `photon-gaming` | meta | Steam, gamescope, MangoHud, GameMode, Proton tooling, launchers, controller rules |
| `photon-gamemode` | config + tool | Session files, `os-session-select` hook, switch tool, "Return to Game Mode", fallback logic |
| `photon-nvidia` | meta + config | Open driver through DKMS, module options, suspend services |
| `photon-airplay` | config + tool + UI | shairport-sync and UxPlay units, config generator, firewalld service, settings module |
| `photon-winapps` | tool + UI | `.exe`/`.msi`/`.bat` handler and dialog |
| `photon-integrations` | config + tool | Roben's apps built into Plasma: KRunner runner, global shortcuts, Dolphin menus, "app updated" notifications, Steam library entries. No daemon |
| `<app>-bin` | app | One per packaged app, from upstream release artifacts |
| `aur-vendored/*` | third party | Pinned AUR packages rebuilt and signed here (candidates: `uxplay`, `limine-snapper-sync`, `limine-mkinitcpio-hook`, `gamescope-session-cachyos` (and possibly `jupiter-hw-support`), `nvidia-580xx-dkms` and its utils, `paru`, `protontricks` if needed) |

Meta packages depend on the feature packages, so installing `photon-desktop` and `photon-gaming` gives the whole system, and adding a dependency to a meta package installs it on every system at the next update.

## Configuration ownership

Updates must be able to change defaults without overwriting the user's edits, and without `.pacnew` files.

| Where | Used for | Who edits |
|---|---|---|
| `/usr/lib/<subsystem>.d/`, `/usr/lib/systemd/` | Drop-ins and presets: sysctl, udev, modprobe, environment.d, systemd units and presets, mkinitcpio, plasmalogin.conf.d, pipewire and wireplumber conf.d | Packages only |
| `/usr/share/photon/` | Distro defaults, theme assets, migration scripts, templates | Packages only |
| `/etc/xdg/` | KDE system-wide defaults (kdeglobals, kwinrc, plasma layout, autostart). KDE reads these below the user's own files | Packages only |
| `/etc/skel/` | Initial files for new users, only where no system-wide default mechanism exists | Packages only |
| `/etc/photon/` | Machine settings the user is meant to change, such as `airplay.conf` and channel selection | User and settings UIs. Packages never ship these files; tools create them from templates on first use |
| `/etc` (other), `~` | The user's own overrides | User only |

Files that must live in `/etc` are listed in `docs/etc-files.md` as they appear (expected: `pacman.conf` repo include, `os-release` symlink target, snapper config, Plasma Login Manager autologin drop-in written by the switch tool).

Packages do not run `sed` on config files in install scripts. Anything that cannot be a file goes into a migration.

## Update channel

```
commit on main ──build──▶ [photon-dev]
                              │ package checks + ISO smoke test
                              ▼
                        [photon-testing]
                              │ upgrade acceptance test (gate)
                              ▼  manual promotion, same signed files
                          [photon]  (stable)
```

- **Hosting:** GitHub Releases, one rolling tag per channel (D-11). Database uploaded last.
- **Signing:** packages and databases are signed in CI with a key held in Actions secrets. `photon-keyring` carries the public keys. Rotation adds the new key in one release and revokes the old one in a later release.
- **Channel switch:** `photon-channel set stable|testing|dev` rewrites one include file referenced from `pacman.conf`.
- **Per transaction:** snapper pre and post snapshots from a pacman hook, then `photon-migrate --system` from a post-transaction hook.
- **Per user:** `photon-migrate --user` from a systemd user unit at login.
- **Versioning:** `photon-release` sets `VERSION_ID`, `BUILD_ID` and `IMAGE_VERSION`-style fields so About and bug reports are exact.

### Migrations

A migration is a numbered script with a declared scope (system or user). The runner keeps a state file of applied IDs, runs pending migrations in order, logs each to the journal, and stops at the first failure without marking it applied. Every migration must be safe to run twice. CI runs the full set against an image of the previous release.

## Storage and rollback

Btrfs with these subvolumes:

| Subvolume | Mount | In root snapshots |
|---|---|---|
| `@` | `/` | Yes |
| `@home` | `/home` | No |
| `@snapshots` | `/.snapshots` | n/a |
| `@var_log` | `/var/log` | No |
| `@cache` | `/var/cache` | No |
| `@games` | `/games` (Steam libraries, umu prefixes) | No |

Windows app prefixes live under `@home` (Bottles) or `@games` (umu), so they never bloat or roll back with the system.

Boot: Limine with snapshot entries synced after each snapper change, and separate entries for `linux-zen` and `linux-lts` (D-03, D-04). A broken update is undone by choosing the previous snapshot in the boot menu and confirming the rollback from the running system. `photon-rollback` does the same from a terminal, and the boot guard does it by itself after two boots without a desktop (D-45).

## Sessions and login

Plasma Login Manager starts either session (D-05). Autologin is on by default for a single-user gaming desktop, which is what allows switching without a password (R4).

- **Plasma → Game Mode:** the "Return to Game Mode" action calls the switch tool, which sets the next autologin session and ends the current one.
- **Game Mode → Plasma:** Steam's "Switch to Desktop" runs `steamos-session-select` from the vendored CachyOS session, which sets the autologin session through a polkit-authorized helper (D-06).
- **Fallback:** the Game Mode session records a start marker. If it does not reach a healthy state, the next login goes to Plasma.
- **Boot to Game Mode:** the same setting, made persistent.

## Graphics

The live ISO carries Mesa and, since 2026-11-30, the NVIDIA open driver built for its kernel; a safe-graphics entry renders in software (R3, R9). The installer reads the graphics card's PCI id and installs `photon-nvidia` with the open modules (GTX 16xx, RTX 20xx and newer) or nothing extra for AMD and Intel; the legacy 580xx variant for older cards is not packaged yet. `photon-nvidia` owns the driver choice, the module options and the suspend services, so the same package fixes existing installs when NVIDIA requirements change. Early KMS in the initramfs is left out until it is tested on hardware.

## Audio and AirPlay

PipeWire and WirePlumber, per user. AirPlay:

| Function | Component | Runs as |
|---|---|---|
| Receive audio | shairport-sync (AirPlay 2, PipeWire backend) | User service (D-07) |
| Timing | nqptp | System service |
| Receive screen | UxPlay, distinct name and ports | User service, toggleable (D-08) |
| Send to speakers | PipeWire RAOP discovery (`pipewire-zeroconf`) | User PipeWire |
| Discovery | Avahi | System service |
| Firewall | Named firewalld service, accepted from private source addresses only | System, added once |
| Settings | `photon-airplay`: packaged defaults, optional `/etc/photon/airplay.conf`, per-user `~/.config/photon/airplay.conf`; unit configurations are generated from them at start | User (no root needed for a user's own choices) |

## Windows apps

`photon-winapps` registers as the handler for `.exe`, `.msi` and `.bat`. It shows a dialog with three choices: install as app (Bottles Flatpak), run as game (umu with a prefix under `/games`), or run once. Nothing executes without the user opening the file and confirming, and there is no binfmt registration (D-15).

## Theme pipeline

```
Nightgrid repo (themes.ts) ──extract──▶ packages/photon-theme/tokens.json
                                              │ generator script
        ┌───────────────┬───────────────┬─────┴─────────┬──────────────┐
        ▼               ▼               ▼               ▼              ▼
  Plasma colors    Aurorae deco    Konsole scheme   Login screen  GTK 3/4 colors
  Plasma style     splash, lock    wallpapers       Plymouth      bootloader theme
                                                    Calamares branding
```

Generated files are committed so reviews show visual changes as diffs, and CI fails if they are stale. A high-contrast variant comes from the same tokens. Fonts: JetBrains Mono, Rajdhani and Symbols Nerd Font, with their licenses bundled.

## Build and test

- **Builds** run in GitHub Actions in an Arch container: packages in clean chroots, then the repo database, then the ISO with `mkarchiso`. `ci/build-local.sh` does the same on an x86_64 Linux machine.
- **Smoke test:** boot each ISO headless in QEMU and wait for a serial marker, run the scripted installer into a virtual disk, boot the result once.
- **Upgrade acceptance test:** described under Update channel. It gates promotion to stable.
- **Manual testing:** UTM on the M1 Max in x86_64 emulation. Slow, so the normal loop is install once, snapshot the VM, follow `[photon-testing]` or `[photon-dev]`.
- **Real hardware only:** NVIDIA, gamescope and Game Mode, performance, AirPlay audio sync, suspend.

## Security notes

- No secrets in the repository. Signing key and tokens are Actions secrets.
- The repository is public, so the same applies to anything written in issues, docs and logs.
- firewalld on by default. AirPlay is accepted only from private source addresses (`packages/photon-airplay/README.md`).
- Tailscale is installed but not joined.
- Downloaded Windows executables never run automatically.
- Autologin is a deliberate trade for passwordless session switching. The lock screen and disk encryption remain available; encryption is an installer option to design at M3.
