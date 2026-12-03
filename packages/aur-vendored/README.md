# aur-vendored

AUR packages (and app PKGBUILDs from their own repositories) the distro depends on: copied here at a pinned AUR commit, built in CI and signed into `[photon]`, so an installed system never needs the AUR or an AUR helper for them.

| Package | Why | Upstream |
|---|---|---|
| `limine-mkinitcpio-hook` | Installs kernels and initramfs to the ESP and keeps Limine's boot entries current (provides `limine-entry-tool`) | <https://gitlab.com/Zesko/limine-entry-tool> |
| `limine-snapper-sync` | Adds snapper snapshots to the Limine boot menu and restores them (D-04) | <https://gitlab.com/Zesko/limine-snapper-sync> |
| `gamescope-session-cachyos` | The Game Mode session (D-06). From CachyOS's package repository, not the AUR, and **modified**: see its `PKGBUILD` header and `photon.patch` | <https://github.com/CachyOS/gamescope-session> |
| `uxplay` | AirPlay screen mirroring receiver (D-08). Not in the Arch repositories (checked 2026-11-29). **Modified**: epoch removed | <https://github.com/FDH2/UxPlay> |
| `librepods` | AirPods features: battery, ear detection, noise control (D-25). Not in Arch or the AUR, so **written for Photon** from upstream's build notes | <https://github.com/librepods-org/librepods> |
| `shairport-sync-classic` | Classic AirPlay receiving for photon-airplay's classic mode (D-38): pause, skip and progress from the media player, which shairport-sync's AirPlay 2 mode does not do. **Written for Photon**, with a patch that reports the position over MPRIS; installs only `/usr/bin/shairport-sync-classic` | <https://github.com/mikebrady/shairport-sync> |
| `opendrop-rs` | AirDrop receiving over AWDL, experimental, only with a compatible Wi-Fi adapter (D-25). **Written for Photon**; built from `main` until upstream tags a release | <https://github.com/minios-linux/opendrop-rs> |
| `proton-ge-custom-bin` | The system Proton (D-20): GE-Proton's release archive, installed where Steam and umu find it. **Modified**: see its `PKGBUILD` header | <https://github.com/GloriousEggroll/proton-ge-custom> |
| `screening` | The system screenshot app, Roben's own (not in Arch or the AUR). Screening's own `linux/packaging/arch/PKGBUILD`, unmodified | <https://github.com/TheRoben-Dev/Screening> |
| `zen-browser-bin` | The web browser (D-29): Zen's official release archive. **Modified**: its policies turn off the "make Zen the default browser" prompt, which writes an icon-less copy of Zen (Photon makes Zen the default already) | <https://github.com/zen-browser/desktop> |
| `fluxer` | Chat and voice (D-31). Not from the AUR: Fluxer's own signed Arch package, verified and repacked, so Fluxer's repository is never configured on a user's system (D-32) | <https://github.com/fluxerapp/fluxer> |
| `decky-loader` | Plugins in Game Mode (D-33). Not from the AUR (outdated there): upstream's release binary with Photon's unit | <https://github.com/SteamDeckHomebrew/decky-loader> |

Each directory holds the `PKGBUILD` (unmodified unless `VENDOR` says otherwise) and a `VENDOR` file with the upstream commit it came from. Sources are pinned by tag and checksum inside the PKGBUILD.

## Updating one

Most of these are raised automatically: `.github/workflows/updates.yml` checks every six hours, raises the version and checksums, test-builds and commits (rules and the list in `ci/check-updates.sh`). The ones marked `report` there (Photon's patches or a commit pin) are raised by hand:

```sh
git clone --depth 1 --single-branch --branch <pkg> https://github.com/archlinux/aur aur-<pkg>
diff aur-<pkg>/PKGBUILD packages/aur-vendored/<pkg>/PKGBUILD     # read the change
cp aur-<pkg>/PKGBUILD packages/aur-vendored/<pkg>/PKGBUILD        # then update VENDOR
```

Read the diff before copying: a PKGBUILD is code that runs in CI next to the signing step's inputs. CI builds these as an unprivileged user and signs afterwards, as for our own packages.

## Build

`ci/build-vendored.sh` builds every directory here. Builds are slow (GraalVM native images), so CI caches the built packages keyed on the contents of this directory, and only rebuilds when a PKGBUILD changes.
