# Plan

Personal Arch-based KDE Plasma distribution built around Roben's apps, tuned for gaming, good for everyday use. Target: Roben's desktop PC first. 

Companion documents: [ARCHITECTURE.md](ARCHITECTURE.md), [DECISIONS.md](DECISIONS.md), [app-integration.md](app-integration.md).

## Status

M0 reviewed on 2026-11-29. **M1 done and published on 2026-11-29**: the three channels are live on GitHub Releases, signed with the real key, and install cleanly from the release URLs. Not exercised yet: the promote workflow.

**M3: done 2026-11-29 in CI** (run 46303915006): unattended install from the ISO, first boot, and the rollback of a broken update through a snapshot boot all pass. Open: Roben's install in UTM with the fixed ISO, and a look at the boot menu (LTS entry, safe graphics).

**M4: started 2026-11-29.** `photon-theme` generates colour schemes, Konsole profile, wallpapers and the look-and-feel package from Nightgrid's tokens. Open: window decoration, boot menu, Plymouth, login background, screenshots.

**M7: started 2026-11-29.** `photon-gaming`, `photon-gamemode` (vendored CachyOS session, switching, boot setting, fallback) and `photon-winapps` are written. Verified in the VM (CI run 46321260758): install with the gaming stack, password-less switch into the Game Mode session, and the fallback to the desktop when gamescope cannot start (the VM has no GPU, so Game Mode itself has not been seen running). Added 2026-11-30 on Roben's request: a system-level Proton (D-20, `proton-ge-custom-bin` in `photon-gaming`). Open: Proton-GE as Steam's default without a click, the Steam Linux Runtime download (D-20), Steam shortcuts for Roben's apps, everything that needs a GPU (M8), and a real test of the Windows program handler.

**M6: started 2026-11-29.** `photon-airplay` is written (audio receiver, screen receiver, sending, settings tool, firewall) Verified in the VM (CI run 46321260758): audio receiver listening and advertised, six firewall rules, off/on and rename, RAOP discovery loaded. The screen receiver's service runs but did not open its ports in the VM (no GPU; to be checked on hardware). **On hardware, 2026-11-30 (Roben's desktop, iPhone):** the computer appears as an AirPlay target, track title and cover show in Plasma's media applet, and audio plays through HDMI with the firewall on. Screen mirroring from the iPhone to "pixel Screen" works too ("worked flawlessly", a video app mirrored). Open: sending to speakers, sync and latency (checklist in `docs/testing.md`), and Game Mode (M7).

**M5: started 2026-11-29.** The five app packages are written and built in CI; Nightgrid, Lightcone and Savefile are in the default install. Open: Nightgrid autostart to tray (needs `--hidden` upstream), Steam shortcuts (with M7). Nightgrid, Savefile and Lightcone start and stay up in the VM (CI run 46321260758).

**M2: passes in CI on 2026-11-29; Roben booted it in UTM the same day (desktop reached; keyboard layout and safe-graphics entry not reported yet).** The ISO (2.1 GB) is built in about 4 minutes and boots headless under UEFI with KVM: KWin and plasmashell run for the live user in a Wayland session 20 seconds after boot, with no failed units. Open: Roben boots it in UTM on the M1 Max (settings and checklist in `docs/testing.md`); nobody has looked at the desktop, the Swedish layout or the safe-graphics entry yet. GitHub-hosted runners do expose KVM, which answers the open point under "Verification approach": VM tests can run on every build.

## Decided on 2026-11-29

- Name: Photon Orchestrator, prefix `photon` (D-01).
- Login manager: Plasma Login Manager instead of SDDM (D-05, changed at M2; Roben to confirm).
- Publishing signed packages on public GitHub Releases: yes (D-11).
- Lightcone: source is on its way, Godot-based like Luma. Re-check at each milestone (D-16).
- Savefile must be able to clip. Interim capture through `gpu-screen-recorder`, upstream fix requested (D-16).
- D-02 to D-15: recommendations stand unless Roben changes them.
- Default keyboard layout is Swedish, on the live medium and on installs (Roben, 2026-11-29). Language stays English.

## Working rules

From the brief, kept here so every milestone is checked against them.

1. Plan before building. Milestone by milestone, each ending with a report: done, verified how, still open.
2. App repos are read-only. Needed changes go to `docs/upstream-requests/<app>.md`.
3. Verify current Arch, AUR and upstream state before relying on it, and record the check in DECISIONS.md.
4. Ask before anything destructive, anything touching real disks, anything that publishes.
5. No secrets in the repository.
6. Keep `CHANGELOG.md` current.

## Milestones

| ID | Milestone | Done when | Main risks |
|---|---|---|---|
| **M0** | Discovery and plan | Docs written, decisions listed, repo scaffolded. **Review stop.** | None |
| **M1** | Signed repo + update channel | CI builds, signs and publishes stable and testing. `photon-release`, `photon-keyring`, `photon-migrate` exist. A clean Arch VM adds the repo, switches channel, gets an updated test package and runs a test migration | Release hosting quirks (D-11), key handling |
| **M2** | Bootable live ISO | CI-built ISO boots to a Plasma live session in UTM and in the headless smoke test | Emulation speed, `mkarchiso` in Actions |
| **M3** | Installer + rollback | Scripted install with Btrfs layout, snapper, bootable snapshots, LTS fallback. A broken update is rolled back from the boot menu | Limine snapshot tooling (D-04) |
| **M4** | Nightgrid theme | Tokens extracted, generator working, all targets themed, screenshots committed | Chamfer limits without Kvantum (D-09) |
| **M5** | App integration | Apps install from the repo, launch, and have their defaults. Upstream requests written | Self-updaters (D-17), Savefile capture |
| **M6** | AirPlay 2 | Receive audio, receive screen, send, settings UI. VM checks pass, hardware checklist ready | Port and mDNS coexistence (D-08) |
| **M7** | Gaming, Game Mode, Windows apps | Stack and session packaged, switching both ways, boot-to-Game-Mode, `.exe` handler | Switch-to-Desktop regressions, Bottles automation |
| **M8** | NVIDIA + real hardware | Installer GPU page. On the desktop: NVIDIA, Game Mode, AirPlay, suspend, rollback verified | NVIDIA with gamescope, DKMS |
| **M9** | v0.1 release candidate | Calamares with branding, welcome flow, docs, release notes. **Ask before tagging or publishing** | Calamares packaging |

### Order and dependencies

M1 comes first because every later milestone delivers through the channel. M2 and M3 build the test loop. After M3, M4 to M7 are mostly independent and can be reordered. M8 needs the desktop and Roben's time. M5 is partly blocked on upstream changes that only Roben can make in the app repos, so the upstream requests should be agreed early.

### M1 in more detail

1. `photon-keyring` with a throwaway CI key first, then Roben's real key.
2. `photon-release`: os-release fields, version, `photon-channel`.
3. `photon-migrate`: runner, state file, pacman hook, user unit, one test migration.
4. `ci/`: clean-chroot build, `namcap`, sign, build database, publish to a channel.
5. Workflows: per-commit dev build, testing build, manual promotion.
6. Verification in CI: a clean Arch container adds the repo, installs the three packages, switches channel, receives an updated test package, runs the test migration.
7. `docs/testing.md` started, with the update loop.

The full VM upgrade acceptance test needs an installable system, so it arrives with M3 and gates promotions from then on.

## Verification approach

| Level | What | Where |
|---|---|---|
| Package | `namcap`, clean chroot build, pinned checksums | CI, every commit |
| Repo | Signature check, install from the published channel in a clean container | CI, every publish |
| ISO | Headless QEMU boot to a serial marker | CI, every ISO |
| Install | Scripted install to a virtual disk, first boot | CI, every ISO |
| Upgrade | Previous stable → testing → reboot → checks | CI, gates promotion |
| Manual VM | Theme, installer UI, services, snapshots | UTM on the M1 Max |
| Hardware | NVIDIA, Game Mode, AirPlay sync, suspend, performance | Roben's desktop, with checklists |

Measured at M2: GitHub-hosted runners expose KVM (`/dev/kvm` usable, live boot to desktop in about 20 seconds), so VM tests run on every pull request and on `main`.

## Open items

Decisions are in DECISIONS.md. Other open items:

- Facts marked "Not verified" in DECISIONS.md, each tied to the milestone that must check it.
- AUR and Arch wiki pages could not be read from the planning environment. M1 CI runs in an Arch container with real mirrors, which removes this limit for package facts.
- Default video player while Lightcone does not exist (M2).
- Disk encryption option in the installer (M3).
- Secure Boot: planned in D-19 (own keys with sbctl on the installed system, then a shim for the ISO). Until then install with Secure Boot off. Both parts are in v0.1 (Roben, 2026-11-30); the work starts after the theme rework.
- Whether stable pins Arch to a dated snapshot (D-13).

## Photon system apps (proposed 2026-11-30, waiting on Roben)

Roben (2026-11-30): the OS needs its own versions of the usual system apps, new where it makes sense and reskinned otherwise, starting with dedicated AirPlay settings and an updater that covers OS updates. Decision record: D-21.

**New apps**, in Nightgrid's style, built with Qt 6 QML and Kirigami (Roben, 2026-11-30) on a shared `org.photon.ui` component module. Settings-type tools are System Settings pages, the others standalone apps:

| App | Replaces | What it does | When |
|---|---|---|---|
| Photon Update | Discover's update page, D-14's planned view | One list for everything that updates: Arch and `[photon]` packages through pacman, Roben's apps with their release notes, Flatpaks, firmware (fwupd). Shows the channel and lets the user switch it, the snapshot taken before each update, pending migrations, and a one-click "go back to before this update". Tray notifier and an optional schedule. `photon-update` CLI underneath | v0.1 (M9) |
| AirPlay | `photon-airplay settings` (kdialog prompts) | Receive audio and screen on or off, the name, PIN, who may connect (the parked firewall-scope question becomes a setting), what is connected now, speakers to send to | v0.1 (M9) |
| Photon Welcome | M9's welcome flow | First login: keyboard and language check, Steam sign-in (Steam's own sign-in window started from a Photon-styled step, which confirms the account, and mentions Ctrl+Alt+Backspace to leave Game Mode; D-27), Apple Music (Cider recommended, paid, from Flathub; Sidra as the free choice; D-30), Game Mode at boot, NVIDIA driver result, app setup (Nightgrid in the tray, Savefile clip folder, Lightcone libraries), AirPlay name, update channel, remote access (SSH: off, or on for the home network, with a key or the password; D-23), and apps for the peripherals it finds (OpenLogi for Logitech, OpenRazer and OpenRGB for Razer, OpenRGB, HeadsetControl, ckb-next, CoolerControl, StreamController; D-26). Controller-friendly so it also works in Game Mode. **Built 2026-11-30** (`photon-welcome`): Steam, Apple Music, peripherals, remote access, computer name and channel; still to add: keyboard and language check, NVIDIA result, app setup | v0.1 (M9) |
| Game Mode settings | `photon-gamemode boot` and hand-edited files | Boot to Game Mode, default Proton, MangoHud preset, gamescope resolution, refresh and HDR, the Game Mode fallback log | After v0.1 |
| Windows programs | `photon-winapps`'s kdialog dialog | The same three choices (Bottles, Proton prefix, run once) in a proper window, plus a list of installed Windows programs and prefixes | After v0.1 |
| App store | Discover | Unchanged: parked until the base system is finished (After v0.1). Photon Update covers updates so the store does not have to | After v0.1 |

**Control Center (D-24, decided by Roben 2026-11-30).** Photon's own settings app replaces KDE System Settings: every setting plus Photon's own, in one Nightgrid-style window. It hosts KDE's settings pages inside its own shell (Photon colours, Breeze shapes) next to Photon's pages (full Nightgrid): Updates and channel (replacing a separate Photon Update app), Network and home network, AirPlay, Remote access, Gaming, Graphics and drivers, Photon apps, Appearance, About. System Settings stays installed but hidden. The AirPlay page built so far moves in as it is. Details in D-24.

**Screenshots: Screening (Roben's app, 2026-11-30).** Screening replaces Spectacle as the system screenshot app, with its own shortcuts (Print region, Shift+Print full screen, Meta+Print window, Ctrl+Print to the clipboard) and capture through KWin. Built into `[photon]` from Screening's own PKGBUILD (`packages/aur-vendored/screening/`) and installed by `photon-desktop`. Spectacle should not be installed; until `plasma-meta` stops pulling it in, its shortcuts are unbound so Print goes to Screening (`packages/photon-integrations/screening/README.md`).

**Reskinned, not replaced** (the theme rework's Kvantum pass, colour scheme and icons, plus per-app defaults):
- Full reskin (Qt Widgets apps, Kvantum restyles them completely): Dolphin, Konsole (profile done), Kate, Ark, Gwenview, Okular, KCalc, Haruna's widget parts.
- Colours and controls only, not a full reskin (QML/Kirigami apps get Kvantum only through qqc2-desktop-style; Kirigami's cards, headers and list delegates keep Breeze shapes with Photon colours): System Settings, Discover (kept for browsing Flatpaks until the store), System Monitor.
- Plasma login and lock screen: themed by `photon-theme`. Firefox gets a Photon colour theme through its policies file. Steam is left as it is.
- Icons: folders and a handful of apps are redrawn so far; the rest are Breeze.

**Where they show up.** AirPlay and Game Mode settings are pages in System Settings; Photon Update and Welcome have their own menu entries. Photon Update and AirPlay are also reachable from the panel: the update notifier, and AirPlay in the audio and screen-sharing applets where Plasma allows it. In Game Mode, Photon Update and Game Mode settings are added to Steam like Roben's apps.

## After v0.1

Not started, and not to be started before a finished working system exists (Roben, 2026-11-29).

- **App store with a Nightgrid front end.** A custom store that installs from the usual sources: the pacman repos (Arch and `[photon]`) and Flatpak. No AUR. Sketch from the discussion, to be checked when the work starts: a Tauri + Svelte front end on Nightgrid's design system, a Rust back end over PackageKit (D-Bus), libflatpak and AppStream metadata. Updates are covered by Photon Update (D-21), so the store only has to install and browse. To verify first: the state of PackageKit's pacman backend on Arch, and how its transactions interact with the snapshot and migration hooks.

## Definition of done for v0.1

On the desktop, a fresh install from the ISO gives: a Nightgrid-themed Plasma desktop; the apps installed, integrated and updating through pacman; Game Mode reachable from login and back without passwords; AirPlay 2 receive (audio and screen) and send with a settings UI; NVIDIA working when chosen at install; Windows apps installable by double-click; updates including migrations arriving through the channel with no reinstall; one-step rollback when an update goes wrong. All reproducible from CI.
