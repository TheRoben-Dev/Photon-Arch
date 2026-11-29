# `<distro>`

A personal Arch-based KDE Plasma distribution built around the Nightgrid apps, tuned for gaming and everyday use. The name is undecided (decision D-01), so docs use the placeholder `<distro>` and directories use the prefix `distro-`.

**Status: M0, planning.** There is no packaging, ISO or installer code yet.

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
  distro-keyring/     signing keys
  distro-release/     os-release, version, channel tool
  distro-migrate/     migration runner and migrations
  distro-settings/    system defaults as drop-ins
  distro-theme/       Nightgrid theme tokens and generator
  distro-desktop/     meta: Plasma and everyday apps
  distro-gaming/      meta: gaming stack
  distro-gamemode/    gamescope Steam session and switching
  distro-nvidia/      NVIDIA path
  distro-airplay/     AirPlay 2 integration
  distro-winapps/     Windows .exe handling
  nightgrid-bin/  luma-modman-bin/  scanline-bin/  savefile-bin/
  aur-vendored/       pinned AUR packages rebuilt here
iso/                  archiso profile
installer/            scripted installer, later Calamares
ci/                   build, sign, publish and test scripts
.github/workflows/
```

## Rules

- No secrets in this repository. Signing keys and tokens live in GitHub Actions secrets.
- Everything distro-specific ships in a package, so installed systems follow changes through updates.
