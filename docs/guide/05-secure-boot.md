---
title: Secure Boot
eyebrow: System
summary: Your computer's own keys, enrolled next to Microsoft's, so Photon, Windows and your graphics card all keep booting.
code: PG-05
---

# Secure Boot

The live USB stick boots with Secure Boot on through a shim (see [Install](01-install.md)). The **installed** system is different: its boot loader, Limine, is signed with keys made on your own computer. Until those exist, a firmware set to "Windows UEFI mode" refuses Photon with a **Secure Boot Violation**.

> [!TIP]
> Not ready to set it up? Set the firmware's OS Type to **Other OS** (ASUS) or turn Secure Boot off. Photon boots normally.

## Before you start

- If Windows uses **BitLocker**, have its recovery key at hand: changing the Secure Boot keys can make it ask once.
- Menu names below are ASUS's. Other boards have the same steps under similar names.

## Set it up

1. In Photon, check the state:

```sh
sudo photon-secureboot status     # "own keys: not created"
```

2. Restart into the firmware: **Boot → Secure Boot → Key Management → Clear Secure Boot Keys**. On some boards OS Type has to be "Windows UEFI mode" for Key Management to appear. This puts the firmware in **Setup Mode**. Save and start Photon; it boots, because nothing is enforced without keys.
3. Run the setup:

```sh
sudo photon-secureboot setup
```

It ends with "setup mode: no", and Limine and its fallback signed. Microsoft's keys are enrolled next to Photon's, so Windows and the graphics card's own firmware keep working.

4. Restart into the firmware, set OS Type to **Windows UEFI mode**, save. Photon boots, and `photon-secureboot status` says "secure boot: on".

**Control Center → System → Graphics and drivers** shows the Secure Boot state at any time. Setting it up stays a deliberate command, because it writes keys into the firmware.

## After setup

Kernel updates, snapshot entries in the boot menu, a new boot-menu Look and a rollback all re-sign the boot loader by themselves. NVIDIA's driver keeps loading: Arch does not enforce module signatures.

```sh
sudo photon-secureboot status
sudo photon-secureboot reseal     # re-sign by hand after editing limine.conf yourself
sudo photon-secureboot disable    # stop protecting the boot config (keys stay)
```

> [!WARNING]
> If you edit `/boot/limine.conf` by hand, run `sudo photon-secureboot reseal` before restarting, or Limine stops with "CHECKSUM MISMATCH". See [Troubleshooting](11-troubleshooting.md) if that already happened.

## Going back

Firmware → Key Management → **Install default Secure Boot keys**, then Other OS or Secure Boot off.
