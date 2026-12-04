---
title: Install Photon
eyebrow: Start
summary: From the live USB stick to your own desktop in one pass. The disk you pick is erased.
code: PG-01
---

# Install Photon

Photon installs from its live ISO onto a whole disk. Everything Photon adds comes as packages from its own repository, so after the install your computer follows every change through ordinary updates.

> [!WARNING]
> **The disk you choose is erased completely.** Photon does not set up dual boot on the same disk. To keep Windows, install Photon on a second drive.

## What you need

| Part | Minimum |
|---|---|
| Processor | x86_64 (any 64-bit Intel or AMD) |
| Firmware | UEFI. There is no legacy BIOS boot |
| Disk | 24 GB, more for games |
| USB stick | 4 GB or larger |
| Graphics | AMD, Intel or NVIDIA (GTX 16xx / RTX 20xx or newer) |

## Make the USB stick

1. **Get the ISO.** Until v0.1 is released, it is built by CI: open the latest successful [Build and verify](https://github.com/TheRoben-Dev/Photon-Arch/actions/workflows/build.yml) run, scroll to **Artifacts** and download `live-iso` (you need to be signed in to GitHub). Unzip it; `SHA256SUMS` sits next to the ISO.
2. **Write it to the stick** with `dd`, Rufus in DD mode, balenaEtcher or Ventoy.

```sh
sha256sum -c SHA256SUMS
sudo dd if=photon-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

## Boot the live system

Start the computer from the stick in UEFI mode. The boot menu has two entries; the first starts after five seconds. You land on a Plasma desktop as the user `live`, with no password.

- **Secure Boot on?** The stick boots through a shim with a key made for that build. On the first start a blue screen asks to enroll `EFI/BOOT/PHOTON-MOK.cer`: choose *Enroll key from disk*, pick the file and confirm. Or turn Secure Boot off for the install. See [Secure Boot](05-secure-boot.md) for the installed system.
- **Black screen after the menu?** Choose the **safe graphics** entry.

## Run the installer

Open Konsole on the live desktop and run:

```sh
sudo photon-install
```

It asks, in this order:

1. The **disk** to install on.
2. The **computer's name**, your **user name** and **password**.
3. Whether to **log in automatically**.
4. Whether to include **gaming** (Steam, GE-Proton, Game Mode) and, if it finds an NVIDIA card, the **NVIDIA driver**.

It then shows a summary and waits for you to type the word `erase`. Nothing is touched before that. When it prints "Photon Orchestrator is installed", remove the stick and restart.

> [!TIP]
> The keyboard layout is Swedish and the language English by default, in the installer and afterwards. Both can be changed in the installer and later in Control Center.

## The first login

**Welcome** opens and walks you through Steam, Apple Music, apps for the devices you have plugged in, remote access, the computer's name and the update channel. Every step can be skipped and changed later in [Control Center](03-control-center.md).

## Unattended install

For a second machine or a VM, pass a config file:

```sh
sudo photon-install --config install.conf
photon-install --help        # every option
```
