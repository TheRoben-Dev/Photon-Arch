# Photon Orchestrator

A personal Arch-based KDE Plasma distribution built around the Nightgrid apps, tuned for gaming and everyday use. Package and repo prefix: `photon` (decision D-01).

**Status: M1 (signed repo and update channel) published. M2 (bootable live ISO) boots in CI and in UTM. M3 (installer and rollback) in progress.**

Based on Arch Linux. Not affiliated with or endorsed by Arch Linux.

## Start here

- [docs/PLAN.md](docs/PLAN.md): milestones, what needs deciding, verification approach
- [docs/DECISIONS.md](docs/DECISIONS.md): decisions with recommendations and what was verified
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): how the system is put together
- [docs/app-integration.md](docs/app-integration.md): analysis of the apps and how they integrate
- [CHANGELOG.md](CHANGELOG.md)

## Layout

```
docs/                 plan, decisions, architecture, app integration, upstream requests, screenshots
packages/
  photon-keyring/     signing keys
  photon-release/     os-release, version, channel tool
  photon-migrate/     migration runner and migrations
  photon-settings/    system defaults as drop-ins
  photon-theme/       Nightgrid theme tokens and generator
  photon-desktop/     meta: Plasma and everyday apps
  photon-boot/        Limine, snapper, bootable snapshots
  photon-installer/   photon-install, on the live medium
  photon-live/        live medium only: live user, autologin
  photon-gaming/      meta: gaming stack
  photon-gamemode/    gamescope Steam session and switching
  photon-nvidia/      NVIDIA path
  photon-airplay/     AirPlay 2 integration
  photon-winapps/     Windows .exe handling
  photon-integrations/ the apps built into Plasma: search, shortcuts, menus, update notes
  photon-ui/          QML components in Nightgrid style (org.photon.ui)
  photon-kcms/        Photon's System Settings pages (AirPlay)
  nightgrid-bin/  lightcone-bin/  luma-modman-bin/  scanline-bin/  savefile-bin/
  aur-vendored/       pinned AUR packages rebuilt here
iso/                  archiso profile
ci/                   build, sign, publish and test scripts
.github/workflows/
```

## Rules

- No secrets in this repository. Signing keys and tokens live in GitHub Actions secrets.
- Everything distro-specific ships in a package, so installed systems follow changes through updates.
