# Plan

Personal Arch-based KDE Plasma distribution built around Roben's apps, tuned for gaming, good for everyday use. Target: Roben's desktop PC first. Photon Orchestrator is the name placeholder until D-01 is decided.

Companion documents: [ARCHITECTURE.md](ARCHITECTURE.md), [DECISIONS.md](DECISIONS.md), [app-integration.md](app-integration.md).

## Status

M0 reviewed on 2026-11-29. **M1: code complete and verified in CI with a throwaway key. Not yet published.**

M1 is finished when two things from Roben are in place and the first real publish has been checked:

1. A `main` branch (the repository started empty, so the only branch is the working branch).
2. The signing key secrets (`docs/signing.md`).

Then: the first push to `main` publishes dev and seeds testing and stable, and `ci/verify-repo.sh smoke` is run against the real release URL.

## Decided on 2026-11-29

- Name: Photon Orchestrator, prefix `photon` (D-01).
- Publishing signed packages on public GitHub Releases: yes (D-11).
- Lightcone: source is on its way, Godot-based like Luma. Re-check at each milestone (D-16).
- Savefile must be able to clip. Interim capture through `gpu-screen-recorder`, upstream fix requested (D-16).
- D-02 to D-15: recommendations stand unless Roben changes them.
- Default keyboard layout is Swedish, on the live medium and on installs (Roben, 2026-11-29). Language stays English.

Still needed from Roben: the real GPG signing key as Actions secrets (see `docs/signing.md`). Until then CI signs with a throwaway key and only the dev and testing channels are published.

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

CI runner limits are an open practical point: GitHub-hosted runners may not expose KVM, in which case VM tests run under TCG and are slow. M2 measures this and decides whether the acceptance test runs per promotion only.

## Open items

Decisions are in DECISIONS.md. Other open items:

- Facts marked "Not verified" in DECISIONS.md, each tied to the milestone that must check it.
- AUR and Arch wiki pages could not be read from the planning environment. M1 CI runs in an Arch container with real mirrors, which removes this limit for package facts.
- Default video player while Lightcone does not exist (M2).
- Disk encryption option in the installer (M3).
- Secure Boot (after v0.1, D-19).
- Whether stable pins Arch to a dated snapshot (D-13).

## Definition of done for v0.1

On the desktop, a fresh install from the ISO gives: a Nightgrid-themed Plasma desktop; the apps installed, integrated and updating through pacman; Game Mode reachable from login and back without passwords; AirPlay 2 receive (audio and screen) and send with a settings UI; NVIDIA working when chosen at install; Windows apps installable by double-click; updates including migrations arriving through the channel with no reinstall; one-step rollback when an update goes wrong. All reproducible from CI.
