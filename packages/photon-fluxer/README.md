# photon-fluxer

Ships [Fluxer](https://fluxer.com), an open source chat and voice app (AGPL-3.0-or-later), the way its project recommends for Arch: from Fluxer's own signed pacman repository (decision D-31, Roben, 2026-11-30).

| Part | Where |
|---|---|
| Fluxer's signing key, as a pacman keyring | `/usr/share/pacman/keyrings/fluxer*`, added with `pacman-key --populate fluxer` |
| The repository | `/etc/pacman.d/fluxer-repo.conf`, included at the end of `/etc/pacman.conf` |
| The app | package `fluxer` from that repository; `photon-install` adds it on new systems. On an existing system: `sudo pacman -Sy fluxer` |

## What this trusts

Photon accepts packages signed by Fluxer's key `09D0 1339 EE12 8925 F75E 675C 855C 5BDE 34D2 05D2` from that one repository. The fingerprint is pinned in the `PKGBUILD`; it was read from <https://fluxer.com/download> on 2026-11-30 and has no second source. The repository comes last, so it cannot replace a Photon or Arch package, but a package from it installs with root rights like any other.

## Known cost

pacman refreshes every configured repository and stops if one cannot be reached. If Fluxer's server is down, `pacman -Syu` fails until it is back. To update anyway, comment out the `Include` line for `fluxer-repo.conf` in `/etc/pacman.conf`, or remove this package (`sudo pacman -R photon-fluxer`, which takes the line out again).
