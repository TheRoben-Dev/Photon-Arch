# Changelog

All notable changes to this project. Newest first.

## Unreleased

### M2: bootable live ISO (2026-11-29, passes in CI, UTM check open)

- Added `photon-settings` (service presets applied once per unit by a pacman hook, Swedish keyboard default, locale defaults file), `photon-desktop` (meta: Plasma, login manager, everyday apps, audio, network, fonts) and `photon-live` (live user, autologin, pacman keyring on tmpfs, boot marker).
- Added system migration `0002-pacman-repos`: selects the stable channel on a fresh system and adds the pacman include, so images and installs follow the channel without any step outside a package.
- Added the archiso profile in `iso/` (UEFI, systemd-boot, default and safe-graphics entries), `ci/build-iso.sh` and `ci/smoke-iso.sh`, and the job `Live ISO, build and boot` in the `Build and verify` workflow.
- Changed D-05 from SDDM to Plasma Login Manager: Arch's `plasma-meta` now depends on it and no longer on SDDM.
- Wrote the Lightcone upstream request as a ready-to-paste prompt (`docs/upstream-requests/lightcone.md`).
- First green boot: Plasma Wayland session for the live user 20 seconds after boot under KVM, no failed units. An earlier build hung at `systemd-firstboot`'s interactive prompt; the medium now boots with `systemd.firstboot=off`.
- `docs/testing.md`: live ISO section, UTM settings, live session checklist.

### M1: signed repo and update channel (2026-11-29, published)

- First publish from `main` with the real signing key: dev, testing and stable are live on GitHub Releases, and `Verify published repos` installs from all three. Roben confirmed the bootstrap on an Arch medium.

- Named the distro Photon Orchestrator, package and repo prefix `photon` (D-01).
- Added `photon-keyring`, `photon-release` (os-release, `photon-channel`) and `photon-migrate` (runner, pacman hook, user unit, baseline migrations).
- Added CI scripts and workflows: build, `namcap`, sign, assemble per-channel repositories, publish to GitHub Releases, promote, and a clean-container verification of install, channel switch, upgrade and migrations.
- Added `docs/signing.md`, `docs/migrations.md`, `docs/etc-files.md`, `docs/testing.md`.
- CI run 6 passed: build, `namcap`, signing, and 30-odd checks from a clean Arch container (install from stable, switch to testing, upgrade, migration delivery, idempotence, failure and retry, tampered package refused).
- Added an MIT `LICENSE`, matching the app repos.
- Analyzed Lightcone after its source landed (media hub on Godot with embedded libmpv); added `lightcone-bin` to the plan and two upstream requests.
- Recorded the signing key fingerprint and added a workflow that installs from the published channels.
- Changed D-06 to the CachyOS gamescope session after comparing upstream activity.
- Wrote the Savefile Wayland capture request (`docs/upstream-requests/savefile.md`); Savefile is in the default install (D-16).

### M0: discovery and plan (2026-11-29)

- Read the six linked app repos (Nightgrid, Lightcone, Luma Modman, Scanline, Cnema/Savefile, Nightgrid Node) and wrote `docs/app-integration.md`.
- Wrote `docs/PLAN.md`, `docs/ARCHITECTURE.md` and `docs/DECISIONS.md` (D-01 to D-15 with recommendations, plus D-16 to D-19 found during discovery), including a record of what was verified against current Arch and upstream state.
- Summarized proposed upstream changes in `docs/upstream-requests/README.md`.
- Scaffolded the monorepo layout with placeholder READMEs. No packaging, ISO, installer or CI code yet.
