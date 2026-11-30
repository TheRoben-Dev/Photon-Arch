# photon-gaming

Meta package for the gaming stack (M7). Installed by default by the installer (`GAMING=yes`); on an existing system: `sudo pacman -Syu photon-gaming photon-gamemode`.

| Part | Packages |
|---|---|
| Steam and gamescope | `steam` (multilib; brings `steam-devices` controller rules), `gamescope` |
| 32-bit drivers and audio | `lib32-mesa`, `lib32-vulkan-radeon`, `lib32-vulkan-intel`, `lib32-pipewire` (NVIDIA: `photon-nvidia`, M8) |
| Overlay and performance | `mangohud`, `lib32-mangohud`, `gamemode`, `lib32-gamemode` |
| System Proton (D-20) | `proton-ge-custom-bin` (vendored): GE-Proton in `/usr/share/steam/compatibilitytools.d/proton-ge-custom`, updated with the system |
| Proton outside Steam | `umu-launcher` (uses the system Proton through `PROTONPATH`), `protontricks` |
| Roben's tools | `luma-modman-bin`, `scanline-bin` |

Steam lives in Arch's `multilib` repository. Migration `0004-multilib` switches it on for every installed system, and the installer adds it for the installation itself.

Not included, on purpose: Lutris (optional dependency), Heroic and Bottles (not in the Arch repositories; Bottles is the Flatpak that `photon-winapps` uses).

## System Proton

Proton is a package, not a download. Steam finds it in `/usr/share/steam/compatibilitytools.d/` and lists it as **Proton-GE** (Settings, Compatibility, or per game under Properties). The name stays the same across updates, so a game set to "Proton-GE" follows `pacman -Syu`. `/usr/lib/environment.d/60-photon-proton.conf` sets `PROTONPATH`, so `umu-run` and anything started from the desktop use the same Proton. `proton-ge <program.exe>` runs it directly.

Two things still come from Valve at first use, because they are not Proton and are not packaged anywhere for Arch:

- Steam downloads the **Steam Linux Runtime** (the container every Proton runs in) the first time a Proton game starts. `umu-run` downloads the same runtime to `~/.local/share/umu`.
- Steam does not use Proton-GE for every game until it is chosen once as the default (Settings, Compatibility). Setting that for new users automatically is open (M8, needs a real Steam login to test).

The `ntsync` kernel module is loaded at boot (`/usr/lib/modules-load.d/photon-ntsync.conf`).

Verified in CI: every dependency resolves against the Arch repositories, and the install test installs the stack. Not verified: starting a game. That needs a GPU (M8).
