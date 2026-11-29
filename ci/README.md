# CI scripts

| Script | Does |
|---|---|
| `lib.sh` | Shared helpers: package list, channel names, version computation |
| `setup-signing.sh` | Imports the signing key (or makes a throwaway one) and generates the keyring files |
| `build-packages.sh` | Builds, `namcap`-checks and signs every package |
| `make-repo.sh` | Assembles a signed repository directory for one channel |
| `publish.sh` | Uploads a repository directory to the channel's GitHub release |
| `promote.sh` | Copies signed packages from one channel to the next more stable one |
| `bootstrap.sh` | Adds the repo to an Arch system (also published as `photon-bootstrap.sh`) |
| `verify-repo.sh` | Checks install, channel switch, upgrade and migrations from a clean system |

Builds run in a fresh `archlinux:base-devel` container per CI run. `devtools` clean chroots are added when packages with real build dependencies arrive (M2 onwards).
