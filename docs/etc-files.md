# Files in /etc

Photon Orchestrator ships its defaults under `/usr`. This lists every file under `/etc` that the distro creates or changes, and why it cannot live elsewhere.

| File | Written by | Why it is in /etc |
|---|---|---|
| `/etc/os-release` (symlink) | `photon-release` install script and pacman hook | Arch's `filesystem` package owns this symlink. It is re-pointed at `/usr/lib/photon/os-release` after every `filesystem` or `photon-release` update, and restored if `photon-release` is removed |
| `/etc/pacman.conf` (one `Include` line) | `photon-channel` | pacman reads repositories only from here. The line is added once, above the Arch repos |
| `/etc/pacman.d/photon-repos.conf` | `photon-channel` | Generated per machine from the chosen channel. Not owned by a package, so updates never produce a `.pacnew` |
| `/etc/photon/channel` | `photon-channel` | The machine's chosen channel |
| `/etc/photon/repo-base-url` (optional) | The user or CI | Overrides the download location, for a mirror or for tests |
