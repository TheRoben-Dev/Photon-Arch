# photon-nvidia

NVIDIA graphics for Photon Orchestrator (M8).

| What | How |
|---|---|
| Driver | `nvidia-open-dkms`: NVIDIA's open kernel modules, built by DKMS for every installed kernel (`linux-zen` and `linux-lts`) |
| User space | `nvidia-utils` (OpenGL, Vulkan, the Wayland EGL platform), `libva-nvidia-driver` (video decoding) |
| Settings | `/usr/lib/modprobe.d/photon-nvidia.conf`: mode setting on, video memory kept across suspend, contiguous video memory (Game Mode corruption at 4K) |
| Suspend | `nvidia-suspend`, `nvidia-resume` and `nvidia-hibernate` services enabled |

`nvidia-utils` blacklists `nouveau`, the kernel's own NVIDIA driver, which draws Plasma's panel and wallpaper wrongly on current cards.

## Which cards

The open modules support GTX 16xx, RTX 20xx and everything newer. `photon-install` decides from the card's PCI device id (0x1E00 and above) and installs this package, plus `lib32-nvidia-utils` when gaming is selected. `NVIDIA=yes` or `NVIDIA=no` in the installer's config overrides the detection.

GTX 10xx and older need the legacy 580 driver from the AUR. That is not packaged yet: such a card keeps `nouveau` on an install, and software rendering on the live medium.

## On the live medium

The ISO carries the driver, built at ISO build time for its kernel. On a machine without a supported NVIDIA card the modules do not load and nothing changes.

## Verified

On Roben's desktop (RTX 4070 Super, 2026-11-30) the same driver packages, installed by hand with `pacman -S nvidia-open-dkms nvidia-utils lib32-nvidia-utils` on a fresh install, fixed the black wallpaper and flickering panel that `nouveau` gave. This package, the installer's detection and the driver on the live medium have not run on hardware yet. CI builds the package, builds the DKMS modules into the ISO, and runs the install test on a VM without an NVIDIA card. See `docs/testing.md` for the hardware checklist.
