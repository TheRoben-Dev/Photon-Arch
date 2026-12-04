---
title: Updates and rollback
eyebrow: System
summary: One update for everything, a snapshot before each one, and a guard that brings back a working desktop by itself.
page: kcm_photon_updates
code: PG-02
---

# Updates and rollback

Photon is Arch Linux plus one extra repository, `[photon]`. The theme, the system apps, the defaults and Roben's apps are all packages in it, so one update brings everything up to date. No scripts to rerun, no reinstall.

## Update

Open **Control Center → Updates → Updates and channel** and press **Install**. Or from a terminal:

```sh
photon-update status     # channel, waiting updates, whether a restart is needed
photon-update check      # refresh the lists first, then the same
photon-update install    # pacman -Syu, then Flatpak, in a visible terminal
photon-update history    # the last updates
```

Plain `sudo pacman -Syu` works too. Changes a new version needs, like a moved setting or a renamed package, run as migrations inside the update, so there is never a manual step.

> [!NOTE]
> Photon never adds anyone else's repository to `pacman.conf`. Outside software (Zen, GE-Proton, Decky, Fluxer…) is rebuilt into `[photon]` at a fixed version, so another project's outage can never block your update.

## Channels

| Channel | For | Gets |
|---|---|---|
| `stable` | Everyday use (default) | Builds promoted by hand from testing |
| `testing` | Trying the next release | Builds on their way to stable |
| `dev` | Following development | Every change as soon as it builds and passes its tests |

A channel includes everything more stable than itself, so the newest package always wins. Switch on the Updates page, or:

```sh
photon-update channel dev
photon-channel get           # the same at pacman level: get | list | set
```

## Snapshots and the boot menu

Every update takes a Btrfs snapshot just before it runs, and every snapshot shows up in the boot menu under **Snapshots**. Your home folder, logs and the package cache are separate and are never rolled back: only the system is.

## Roll back an update

```sh
photon-rollback                # updates on this system, newest first
photon-rollback show <id>      # what that update changed
photon-rollback boot <id>      # start the system from before it, once
photon-rollback keep           # in such a boot: make it the system again
```

`boot` only starts the old system for one boot. If you like what you see, run `keep`; if not, simply restart and you are back on the newest one.

## The boot guard

If an update breaks the desktop, you do not need to do anything. After an update, a boot counts as good once Plasma or Game Mode has been up for 45 seconds. **Two boots in a row that never get there**, and the third boot starts the snapshot from before the update, once. A notice on the desktop then says what happened and how to keep it.

> [!IMPORTANT]
> The guard never restores anything by itself. It only starts the old system; `photon-rollback keep` is always your call.

```sh
photon-rollback guard status   # armed or not, and why
photon-rollback guard disarm   # stop it for this update
```

A boot that crashes before the system starts (a kernel panic) is not seen by the guard. Pick a snapshot by hand from **Snapshots** in the boot menu, or start the **LTS** kernel entry.
