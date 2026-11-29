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

Job `Live ISO, build and boot` in the same workflow (pull requests, `main`, nightly and manual runs):

1. Builds the ISO with `mkarchiso` in a privileged Arch container from the packages of that commit (`ci/build-iso.sh`).
2. Boots it headless in QEMU with UEFI firmware (`ci/smoke-iso.sh`) and waits for the line `PHOTON_LIVE_OK` on the serial port. `photon-live-smoke` writes it once `kwin_wayland` and `plasmashell` have been running for the live user for ten seconds. If they never appear it writes `PHOTON_LIVE_FAIL` followed by failed units and journal excerpts.
3. Uploads two artifacts: `smoke-test` (serial log, a screenshot of the desktop, `result.txt`) and `live-iso` (the ISO, `SHA256SUMS`, package list; kept 7 days).

The run summary shows whether KVM was used and how long the boot took.

What this proves: the medium boots under UEFI, the login manager autologs the live user into a Plasma Wayland session, and the shell stays up. What it does not prove: anything about real GPUs, audio, or how the desktop looks. The screenshot is for a human to look at.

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
| Boot | UEFI on (the ISO has no BIOS boot, D-19) |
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
- [ ] Network is up (NetworkManager applet), Firefox opens a page.
- [ ] `systemctl --failed` is empty.
- [ ] Safe graphics entry also reaches the desktop.

## VM checklist, hardware checklist

To be written at M3 (installer and rollback) and M8 (hardware).
