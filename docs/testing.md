# Testing

How Photon Orchestrator is tested, and how to follow the update channel on a test machine. This grows with each milestone.

## What CI checks on every push

Workflow `Build and verify`:

1. Builds every package in `ci/lib.sh` in a fresh Arch container, runs `namcap` on each PKGBUILD and package, signs them.
2. Builds a second, higher version with an extra test migration.
3. In a second clean Arch container (`ci/verify-repo.sh upgrade`):
   - adds the repo with the bootstrap script, installs the three packages from **stable**;
   - checks `/etc/os-release`, the channel, the pacman include, the trusted key, and that the baseline migration ran from the pacman hook;
   - switches to **testing**, runs `pacman -Syu`, checks the version went up and the new migration ran exactly once, and that running migrations again changes nothing;
   - switches back to stable;
   - runs the per-user migrations as an unprivileged user;
   - checks that a failing migration stops the run, is not marked applied, and succeeds on retry;
   - checks that pacman refuses a tampered package.

Not covered by this job: a real boot (see the live ISO below), and the upgrade from a *previously released* version, which needs the installed system from M3.

## Channels

| Channel | Repo | Published |
|---|---|---|
| dev | `[photon-dev]` | Every push to `main` |
| testing | `[photon-testing]` | Nightly from `main`, or by hand (`Build and verify` → Run workflow → publish: testing) |
| stable | `[photon]` | Only by the `Promote channel` workflow, by hand |

Publishing needs the real signing key (see [signing.md](signing.md)).

## Adding the repo to an Arch system

```sh
curl -fsSLO https://github.com/TheRoben-Dev/Photon-Arch/releases/download/repo-stable/photon-bootstrap.sh
sudo bash photon-bootstrap.sh stable     # or testing, or dev
```

It shows the signing key's fingerprint and asks before trusting it. Compare it with the table in [signing.md](signing.md).

## The update loop for testing changes

Emulated installs on the Mac are slow, so install once and then follow a channel:

```sh
sudo photon-channel set testing    # or dev
sudo pacman -Syu
photon-migrate --status
cat /etc/os-release                 # VERSION_ID and BUILD_ID show what is installed
```

Take a VM snapshot before switching, so a bad build is one click to undo. A fresh install is only needed to test the installer itself.

## Running the checks locally

On an x86_64 machine with Docker or Podman:

```sh
docker run --rm -it -v "$PWD":/src -w /src archlinux:base-devel bash -c '
  pacman -Syu --noconfirm --needed git namcap && useradd -m builder &&
  git config --global --add safe.directory "*" &&
  export GNUPGHOME=/root/photon-gnupg &&
  ci/setup-signing.sh && ci/build-packages.sh out/pkgs &&
  for c in stable testing dev; do ci/make-repo.sh $c out/pkgs out/site/repo-$c; done &&
  ci/verify-repo.sh smoke file:///src/out/site stable'
```

## The live ISO

Job `Live ISO, build, boot and install` in the same workflow (pull requests, `main`, nightly and manual runs):

1. Builds the ISO with `mkarchiso` in a privileged Arch container from the packages of that commit (`ci/build-iso.sh`).
2. Boots it headless in QEMU with UEFI firmware (`ci/smoke-iso.sh`) and waits for the lines `PHOTON_SMOKE_OK` and `PHOTON_SMOKE_DONE` on the serial port. `photon-smoke` (in `photon-settings`) writes them once `kwin_wayland` and `plasmashell` have been running for the desktop user for ten seconds. If they never appear it writes `PHOTON_SMOKE_FAIL` followed by failed units and journal excerpts.
3. Runs the install test (next section).
4. Uploads two artifacts: `smoke-test` (serial logs, screenshots, `result.txt` for both tests) and `live-iso` (the ISO, `SHA256SUMS`, package list; kept 7 days).

The run summary shows whether KVM was used and how long the boot took.

What this proves: the medium boots under UEFI, the login manager autologs the live user into a Plasma Wayland session, and the shell stays up. What it does not prove: anything about real GPUs, audio, or how the desktop looks. The screenshot is for a human to look at.

## The install test

`ci/install-test.sh <iso> <site dir> <outdir>`, same job:

1. Boots the ISO with an empty 40 GB virtual disk. The installer takes the Photon packages from the ISO, as in a real install. The VM gets a `photon-install` config as the systemd credential `photon.autoinstall`; `photon-autoinstall.service` on the live medium (virtual machines only, and only with that credential) runs the installer and writes `PHOTON_INSTALL_OK` or the end of the log to the serial port, then powers off.
2. Boots the disk with the same UEFI variables and the credential `photon.smoke`, and waits for the desktop of the installed system. The marker lines report the root mount, kernels, boot entries, snapshots and the UEFI boot entry.

3. Rollback, three more boots driven by `ci/vm/rollback.sh` inside the VM: update from the testing channel that the host serves over HTTP (snap-pac takes a pre and a post snapshot), remove the compositor to break the desktop, and point Limine's default entry at the pre-update snapshot; boot that read-only snapshot and restore it with `limine-snapper-sync --restore`; boot normally and check version, channel, root subvolume and desktop. A restore brings back everything in the root subvolume as it was when the snapshot was taken, including the channel setting; `/home`, logs and the package cache are separate subvolumes and are not rolled back.

Photon packages come from the commit under test; Arch packages come from the real mirrors, so this test also notices when Arch changes something under us. Setting the default entry stands in for a person choosing the snapshot in the boot menu; the menu itself is on the manual checklist.

### Installing by hand

In the live session: `sudo photon-install`. It asks for the disk, computer name, user, password and whether to log in automatically, shows a summary, and wants the word `erase` before it touches anything. The whole disk is used; dual boot is not supported. In UTM, add a 40 GB VirtIO disk before booting (24 GB is the minimum).

### Getting the ISO

Open the latest green `Build and verify` run for the branch or pull request, scroll to **Artifacts**, download `live-iso` and unzip it. ISOs are not published as releases yet (that needs a decision, see PLAN.md).

### UTM on Apple Silicon

x86_64 is emulated on an M-series Mac, so it is slow: expect minutes to reach the desktop, and a sluggish session. Settings:

| Setting | Value |
|---|---|
| Type | Emulate, Linux |
| Architecture | x86_64, system `q35` |
| CPU | Default, 4 to 6 cores, "Force multicore" on |
| Memory | 6144 MB or more (the live system lives in RAM) |
| Boot | UEFI on (the ISO has no BIOS boot), Secure Boot off is simplest. With it on, the first start asks to enroll `EFI/BOOT/PHOTON-MOK.cer` (D-19) |
| Display | `virtio-vga` or `virtio-gpu-pci`. Leave GPU acceleration off at first |
| Drive | The ISO as a removable CD/DVD (USB or IDE interface); a 40 GB VirtIO disk for the installer from M3 |
| Network | Shared network, `virtio-net-pci` |

These are the settings to start from. They mirror what the CI boot uses, but they have not been confirmed on a Mac yet: that is Roben's check for M2.

If the screen stays black after the boot menu, pick the **safe graphics** entry (`nomodeset`).

### Live session checklist (M2)

- [ ] Boot menu shows two entries; the default starts after 5 seconds.
- [ ] Plasma desktop appears without a login prompt, user `live`.
- [ ] `cat /etc/os-release` says Photon Orchestrator with the build's version.
- [ ] `photon-channel list` shows `stable` selected; `photon-migrate --status` shows nothing pending.
- [ ] `sudo -n true` works (no password in the live session).
- [ ] Network is up (NetworkManager applet), Zen (the web browser) opens a page.
- [ ] `systemctl --failed` is empty.
- [ ] Safe graphics entry also reaches the desktop.

### Installed system checklist (M3)

- [ ] `sudo photon-install` finishes with "Photon Orchestrator is installed".
- [ ] After removing the ISO the Limine menu shows Photon Orchestrator with `linux-zen` first, `linux-lts`, and a Snapshots entry.
- [ ] Login works with the chosen user; `sudo` asks for that password.
- [ ] Keyboard is Swedish at the login screen, in Plasma and on a text console (Ctrl+Alt+F3).
- [ ] `findmnt -t btrfs` shows `/`, `/home`, `/.snapshots`, `/var/log`, `/var/cache`, `/games` on their subvolumes.
- [ ] `sudo pacman -S --noconfirm cowsay` creates a pre and a post snapshot (`sudo snapper list`), and both appear under Snapshots in the boot menu after a reboot.
- [ ] Booting the LTS entry reaches the desktop.

## Hardware checklist

### NVIDIA (M8)

On a machine with a GTX 16xx / RTX 20xx or newer card:

1. Live ISO, first boot entry: wallpaper visible, panel does not flicker. `lsmod | grep nvidia` lists `nvidia_drm`, and `cat /proc/driver/nvidia/version` prints a version.
2. `photon-install` shows the line "graphics   NVIDIA driver (open modules)" before it asks for `erase`.
3. Installed system: the same two commands work, `dkms status` shows the module installed for `linux-zen` and `linux-lts`, `nvidia-smi` lists the card, and with gaming installed `pacman -Q lib32-nvidia-utils` succeeds.
4. Suspend and wake: windows come back intact.

More is added at M8 (Game Mode, suspend).

### Secure Boot on an installed system (D-19)

The installed system boots Limine signed with the computer's own keys, not
shim. With the factory keys only (ASUS "OS Type: Windows UEFI mode", MSI
"Secure Boot Mode: Standard"), an unsigned Limine stops at the firmware's
"Secure Boot Violation". Until the setup below, use "Other OS" (ASUS) or
Secure Boot off.

1. In Photon: `sudo photon-secureboot status` shows "own keys: not created".
2. Firmware: Boot > Secure Boot > Key Management > **Clear Secure Boot Keys**
   (ASUS; on some boards OS Type must be "Windows UEFI mode" for Key
   Management to show). This is Setup Mode. Save and start Photon; it boots,
   since nothing is enforced without keys.
3. `sudo photon-secureboot setup`. It ends with "setup mode: no" and Limine and
   the fallback signed. Microsoft's keys are enrolled next to Photon's, so
   Windows and the graphics card's firmware keep working.
4. Restart into the firmware, set OS Type to "Windows UEFI mode", save. Photon
   boots; `photon-secureboot status` says "secure boot: on".
5. Change the Look with the boot menu included (Control Center > Looks), and
   restart: the menu shows the new Look and its wallpaper, no "CHECKSUM
   MISMATCH". `dkms status` and `nvidia-smi` still work (Arch does not enforce
   module signatures or kernel lockdown, so the unsigned DKMS modules load).
6. Windows, if installed, still boots. BitLocker may ask once for its recovery
   key, because the Secure Boot keys are part of what the TPM measures: have it
   at hand before step 2.

To go back: firmware > Key Management > **Install default Secure Boot keys**,
then Other OS or Secure Boot off.

### AirPlay (M6)

Needs an iPhone, iPad or Mac on the same network, and for the last item an AirPlay speaker (HomePod, Apple TV, AirPort Express or a receiver).

- [ ] `photon-airplay status` shows audio and screen `active`, nqptp and avahi `active`.
- [ ] The computer appears twice in the AirPlay menu of an iPhone: `<host>` (speaker) and `<host> Screen`.
- [ ] Music played to `<host>` comes out of the default output, in sync with a second AirPlay speaker in the same group.
- [ ] Volume from the phone works, and the stream shows as "AirPlay" in Plasma's volume applet.
- [ ] Screen Mirroring to `<host> Screen` opens in a window (full screen with `AIRPLAY_SCREEN_FULLSCREEN=yes`), with sound, and closes when mirroring stops.
- [ ] A new phone is asked for the PIN shown in the AirPlay settings, once, and not again after a reboot. After "Forget", it is asked again.
- [ ] Both at once: mirroring from one device while another plays music.
- [ ] After "AirPlay" in the application menu turns a receiver off, it disappears from the phone within a minute.
- [ ] AirPlay speakers on the network appear as outputs in Plasma's volume applet, and playing to one works.
- [ ] The same in Game Mode (M7): both receivers are reachable while the gamescope session runs.

### Game Mode and gaming (M7)

- [ ] "Game Mode" in the application menu logs out of Plasma and Steam's full-screen UI appears, without a password.
- [ ] Steam's power menu, "Switch to Desktop", returns to Plasma without a password. Logging out of Plasma afterwards shows the greeter.
- [ ] Ctrl+Alt+Backspace in Game Mode returns to Plasma, also on Steam's sign-in screen (the power menu there has no "Switch to Desktop").
- [ ] Idle Node: `photon-idle on` on the desktop: the monitor switches off (not just black). A key press brings the desktop back within a second or two, windows as they were. Same from Game Mode. Over SSH while it is on: `sudo photon-idle measure 30`, and the same on the normal desktop for comparison.
- [ ] Sleep: `photon-idle status` lists the wired interface with `wake-up enabled`; `photon-idle sleep`, then a magic packet from another device wakes the computer; the picture is intact after resume (NVIDIA).
- [ ] Decky Loader: in Game Mode the quick access menu (the "..." button) has a plug tab. `photon-gamemode status` says `decky: on (v3.3.1, service active)`. After `photon-gamemode decky off`, the next desktop login offers to turn it on.
- [ ] Power off while in Game Mode: the next boot starts the desktop.
- [ ] `photon-gamemode boot game`, reboot: Game Mode starts. `photon-gamemode boot desktop` undoes it.
- [ ] A game starts in Game Mode and on the desktop; the MangoHud overlay shows from Steam's performance menu.
- [ ] A controller works in Game Mode (Steam button, navigation).
- [ ] `gamemoderun` and `mangohud` work as launch options on the desktop.
- [ ] Luma Modman and Scanline start.
- [ ] Double-click a `.exe` in Dolphin: the Windows program dialog appears, and each of its three choices works.

### Apple devices (D-25)

On the installed system, after updating to a build with `photon-apple`. Everything is under Control Center, "Apple devices". Run `photon-apple status` and paste the output with any failure.

**Magic Keyboard, Trackpad and shortcuts**
- [ ] The keyboard and trackpad (USB and Bluetooth) appear on the Keyboard page, with the keyboard's battery.
- [ ] The F-keys setting, the ⌥/⌘ swap and the ISO layout fix (the `<` and `§` keys) apply right away and survive a reboot.
- [ ] "Apple trackpad defaults": natural scrolling, tap to click and two-finger right-click work.
- [ ] Mac-style shortcuts on: ⌘C, ⌘V, ⌘X, ⌘Z, ⌘A, ⌘T and ⌘W work in Dolphin, Kate and Zen; ⌘Tab switches windows; ⌘Space opens the launcher; ⌘←/→ jump to the line start or end; ⇧⌘4 takes a screenshot of an area. A tap of ⌘ alone does nothing; the right ⌘ still opens the menu.
- [ ] Apple key symbols on: the Keyboard page preview shows ⌘C. After logging out and in again, Dolphin's Edit menu shows ⌃C (⌘C with Mac-style shortcuts), and so do tooltips and System Settings' shortcut lists. Nothing shows a `Ctrl` word or garbled text. Turning it off and logging in again brings the key names back.

**iCloud**
- [ ] Connecting with your Apple ID and an app-specific password adds iCloud calendars and contacts; they show in Merkuro and the panel calendar.
- [ ] iCloud Drive: the 2FA code prompt appears, then Drive opens in Dolphin. A file saved on the PC shows up on the iPhone and the other way round.
- [ ] iCloud Photos (read-only) opens in Dolphin.
- [ ] Reboot: Drive and Photos mount again without a new code.

**AirPods**
- [ ] With AirPods support on, pair the AirPods: battery for each bud and the case, ear detection pausing playback, and noise control modes all work.
- [ ] Media keys and the stems' play/pause work; Bluetooth with other devices still works after the BlueZ change.

**iPad as a second screen**
- [ ] Start it for your iPad model, then connect from a VNC app on the iPad (for example RealVNC Viewer) to `<PC IP>:5901` with the password the page shows. The iPad is a second screen at a sharp, Retina-size resolution, and a window can be dragged onto it.
- [ ] Touch moves the pointer. Stopping it removes the screen, and port 5901 is closed again (`firewall-cmd --zone=home --list-services`).

**AirDrop and LocalSend**
- [ ] The AirDrop page marks the MT7922 as "Can't do AirDrop" and points to LocalSend.
- [ ] LocalSend installs from the page and sends a photo both ways with the LocalSend app on the iPhone.
- [ ] Only with a carl9170 USB adapter: AirDrop from the iPhone ("Everyone for 10 Minutes") lands in `~/Downloads/AirDrop`.

**Apple Music**
- [ ] Cider and Sidra both install from the Apple Music page, sign in, and play.

### Tailscale (D-44)

- [ ] Control Center → Network → Tailscale shows **Off** and asks for no password just by opening it.
- [ ] **Turn on**: one password prompt, then the browser opens Tailscale's sign-in page. Sign in; the page moves to **Connected** by itself within a few seconds and lists your other devices.
- [ ] `cat /etc/resolv.conf` points at `127.0.0.53`; websites still load; `ping <another device's name>` works (MagicDNS).
- [ ] Flip **Connected** off and on, change **Use subnet routes**: no password prompt.
- [ ] From the iPhone on mobile data (Wi-Fi off) with Tailscale on: `ssh roben@<pc name>` works when Remote access is on; AirPlay does not show up (expected: AirPlay needs the local network).
- [ ] Pick the iPhone or another device as **Exit node** if one offers itself; `curl ifconfig.me` shows that device's address. Set it back to None.
- [ ] **Offer this computer as an exit node** (password), approve it in the admin console, then use it as exit node from the iPhone on mobile data: the iPhone's public address becomes the home one.
- [ ] Restart: Tailscale comes back connected, no prompt. **Turn off** (password): tailscaled stops and stays off after a restart.
