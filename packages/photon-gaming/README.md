# photon-gaming

Meta package for the gaming stack (M7). Installed by default by the installer (`GAMING=yes`); on an existing system: `sudo pacman -Syu photon-gaming photon-gamemode`.

| Part | Packages |
|---|---|
| Steam and gamescope | `steam` (multilib; brings `steam-devices` controller rules), `gamescope` |
| 32-bit drivers and audio | `lib32-mesa`, `lib32-vulkan-radeon`, `lib32-vulkan-intel`, `lib32-pipewire` (NVIDIA: `photon-nvidia`, M8) |
| Overlay and performance | `mangohud`, `lib32-mangohud`, `gamemode`, `lib32-gamemode` |
| Proton outside Steam | `umu-launcher`, `protontricks` |
| Roben's tools | `luma-modman-bin`, `scanline-bin` |

Steam lives in Arch's `multilib` repository. Migration `0004-multilib` switches it on for every installed system, and the installer adds it for the installation itself.

Not included, on purpose: Lutris (optional dependency), Heroic and Bottles (not in the Arch repositories; Bottles is the Flatpak that `photon-winapps` uses), Proton GE (per-user download; ProtonUp-Qt or `protonup` can fetch it).

Verified in CI: every dependency resolves against the Arch repositories, and the install test installs the stack. Not verified: starting a game. That needs a GPU (M8).
