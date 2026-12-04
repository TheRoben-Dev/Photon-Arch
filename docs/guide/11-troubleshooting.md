---
title: Troubleshooting
eyebrow: Help
summary: The problems seen so far, what causes them and the shortest way out.
code: PG-11
---

# Troubleshooting

When reporting a problem, include the report from **Control Center → About → Copy report** (or `photon-specs --report`), what you did and what happened.

## The desktop doesn't come up after an update

Restart twice. The [boot guard](02-updates.md) sends the third boot to the snapshot from before the update and tells you how to keep it. Faster: pick the newest entry under **Snapshots** in the boot menu, then:

```sh
photon-rollback               # which update it was
photon-rollback keep          # stay on this system
```

The **LTS** kernel entry is a second way in when only the newest kernel misbehaves.

## "Secure Boot Violation" at start-up

The firmware wants Microsoft-signed boot loaders and the installed Photon is not set up for Secure Boot yet. Set OS Type to **Other OS** (or Secure Boot off) for now, then follow [Secure Boot](05-secure-boot.md).

## Limine says "CHECKSUM MISMATCH"

Secure Boot is set up and `limine.conf` was changed without re-signing. Turning Secure Boot off does not help: the checksum sits in Limine itself. Start the Photon live stick and re-sign from there:

```sh
sudo mount -o subvol=/@ /dev/nvme0n1p2 /mnt   # Photon's partition
sudo arch-chroot /mnt mount -a
sudo arch-chroot /mnt photon-secureboot reseal
```

## Black screen after the live stick's boot menu

Choose **safe graphics** in the boot menu. On the installed system, check the driver with `nvidia-smi` and **Control Center → System → Graphics and drivers**.

## The wallet keeps asking for a password

You log in automatically or came back from Game Mode, so the wallet has nothing to open with. Turn on **Open the wallet at login without asking** in [Login](04-login-wallet.md), or run `photon-wallet remember`.

## My phone doesn't see AirPlay or can't SSH in

Both only open on the home network. Check **Control Center → Network → Home network**: the network you are on must say **Home**. Then:

```sh
photon-airplay status
sudo firewall-cmd --state             # should say "running"
```

If the firewall is not running, `sudo systemctl restart photon-firewall-heal firewalld` repairs empty zone files and puts Photon's rules back.

## Device names don't resolve with Tailscale on

```sh
photon-tailscale status
cat /etc/resolv.conf                  # should point at 127.0.0.53
```

Photon switches DNS back by itself if names stop resolving. Turning Tailscale off and on again on its page redoes the setup.

## Game Mode shows a garbled picture on a 4K TV

That is a known gamescope issue with the NVIDIA driver at 4K. Keep **Resolution** on **Auto** (1080p there) on the Game Mode page.

## Caps Lock popup in the middle of the screen

That was OpenLogi's popup, and it is fixed: Photon shows lock keys as a small strip above the panel that never takes focus. If OpenLogi's own popup is back, turn off its lock-key notifications in OpenLogi.

## Something else

```sh
systemctl --failed                    # services that did not start
journalctl -b -p warning              # this boot's warnings and errors
photon-update status                  # channel and waiting updates
```

Updating often fixes it: problems found on the dev channel are fixed there first.
