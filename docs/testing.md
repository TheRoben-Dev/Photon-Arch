# Testing

How Photon Orchestrator is tested, and how to follow the update channel on a test machine. This grows with each milestone; the VM sections are filled in at M2 and M3.

## What CI checks on every push

Workflow `Build and verify`:

1. Builds `photon-keyring`, `photon-release` and `photon-migrate` in a fresh Arch container, runs `namcap` on each PKGBUILD and package, signs them.
2. Builds a second, higher version with an extra test migration.
3. In a second clean Arch container (`ci/verify-repo.sh upgrade`):
   - adds the repo with the bootstrap script, installs the three packages from **stable**;
   - checks `/etc/os-release`, the channel, the pacman include, the trusted key, and that the baseline migration ran from the pacman hook;
   - switches to **testing**, runs `pacman -Syu`, checks the version went up and the new migration ran exactly once, and that running migrations again changes nothing;
   - switches back to stable;
   - runs the per-user migrations as an unprivileged user;
   - checks that a failing migration stops the run, is not marked applied, and succeeds on retry;
   - checks that pacman refuses a tampered package.

Not covered yet: a real boot, systemd user units actually starting at login, and the upgrade from a *previously released* version. Those need the installable system from M2 and M3.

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

## UTM settings, VM checklist, hardware checklist

To be written at M2 (UTM settings verified to boot the ISO), M3 (installer and rollback) and M8 (hardware).
