# iso

archiso profile for the live medium. Built by `ci/build-iso.sh`, booted by `ci/smoke-iso.sh`.

## What is in the profile, and what is not

The rule from [ARCHITECTURE.md](../docs/ARCHITECTURE.md): the OS is Arch packages plus packages from `[photon]`. The profile therefore holds only what makes a medium bootable:

| File | Purpose |
|---|---|
| `profiledef.sh` | Name, label, UEFI boot mode (D-19), squashfs options |
| `packages.x86_64` | `base`, kernel, firmware, microcode, the archiso initramfs hooks, then `photon-desktop` and `photon-live` |
| `pacman.conf.in` | pacman configuration for the build. `[photon]` points at the repository directory built from the same commit |
| `efiboot/loader/` | systemd-boot menu: default entry and a safe-graphics entry (`nomodeset`) |
| `airootfs/etc/mkinitcpio.conf.d/archiso.conf` | Initramfs hooks that find and mount the medium |

Everything else comes from packages:

- The desktop and its defaults: `photon-desktop`, `photon-settings`.
- Enabled services: the preset list in `photon-settings`, applied by its pacman hook while the image is built.
- The pacman repository setup inside the image: system migration `0002-pacman-repos`, run by the `photon-migrate` hook while the image is built. The live system follows the published stable channel.
- Live-only behaviour (live user, autologin, sudo and polkit without a password, pacman keyring on a tmpfs, the boot marker): `photon-live`. Its units only run when the kernel command line contains `archisobasedir`, and it writes its configuration at boot into the live overlay, so it does nothing on an installed system.

## Building locally

On x86_64 Linux with Docker, after building the packages and repositories (see [docs/testing.md](../docs/testing.md)):

```sh
docker run --rm --privileged -v "$PWD":/src -w /src archlinux:base-devel bash -c '
  pacman -Syu --noconfirm --needed archiso && ci/build-iso.sh out/site/repo-stable out/iso'
ci/smoke-iso.sh out/iso/photon-orchestrator-*.iso out/smoke    # needs qemu, OVMF, socat
```
