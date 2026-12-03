# Files in /etc

Photon Orchestrator ships its defaults under `/usr`. This lists every file under `/etc` that the distro creates or changes, and why it cannot live elsewhere.

| File | Written by | Why it is in /etc |
|---|---|---|
| `/etc/os-release` (symlink) | `photon-release` install script and pacman hook | Arch's `filesystem` package owns this symlink. It is re-pointed at `/usr/lib/photon/os-release` after every `filesystem` or `photon-release` update, and restored if `photon-release` is removed |
| `/etc/pacman.conf` (one `Include` line) | `photon-channel` | pacman reads repositories only from here. The line is added once, above the Arch repos |
| `/etc/pacman.d/photon-repos.conf` | `photon-channel` | Generated per machine from the chosen channel. Not owned by a package, so updates never produce a `.pacnew` |
| `/etc/photon/channel` | `photon-channel` | The machine's chosen channel |
| `/etc/xdg/kxkbrc` | `photon-settings` (package file) | System-wide Plasma keyboard default; KDE reads system defaults from `/etc/xdg` |
| `/etc/xdg/kdeglobals`, `/etc/xdg/konsolerc`, `/etc/xdg/ksplashrc` | `photon-theme` (package files, generated) | System-wide Plasma defaults: look-and-feel package, colour scheme, fonts, icon theme, Konsole's default profile. A user's own choice in System Settings is written to `~/.config` and wins |
| `/etc/sudoers.d/10-photon-wheel` | `photon-settings` (package file) | sudo reads rules only from `/etc` |
| `/etc/mkinitcpio.conf.d/10-photon.conf` | `photon-boot` (package file) | mkinitcpio reads drop-ins only from `/etc`. Sets the hooks, including the one that boots read-only snapshots |
| `/etc/limine-entry-tool.d/10-photon.conf` | `photon-boot` (package file) | The tool's own `/etc/limine-entry-tool.conf` overrides anything under `/usr/share`, so defaults that must win over it sit here. `/etc/default/limine` still overrides both |
| `/etc/pacman.d/mirrorlist` (one `Server` line) | migration `0003-pacman-mirror` | Only when no mirror is active |
| `/etc/kernel/cmdline`, `/etc/fstab`, `/etc/hostname`, `/etc/locale.conf`, `/etc/vconsole.conf`, `/etc/localtime`, `/etc/X11/xorg.conf.d/00-keyboard.conf`, `/etc/snapper/configs/root`, `/etc/conf.d/snapper`, `/etc/plasmalogin.conf.d/10-autologin.conf` (optional) | `photon-install`, once | Per-machine configuration. Not owned by a package; the user's from then on |
| `/etc/plasmalogin.conf.d/zz-steamos-autologin.conf`, `/etc/plasmalogin.conf.d/zy-photon-gamemode.conf` | Created empty at boot by `tmpfiles.d/photon-gamemode.conf`; written by `photon-session-helper` and the vendored `steam-set-session` | Which session the next login starts, and (only while Game Mode is in use, or with `photon-gamemode boot game`) the automatic re-login. The login manager reads these only from `/etc` |
| `/etc/pacman.conf` (`[multilib]` section) | migration `0004-multilib` | Steam and 32-bit libraries. Left alone if already active |
| `/etc/xdg/kde-mimeapps.list` | `photon-winapps` (package file) | Default handler for Windows programs in Plasma. `plasma-desktop` owns the file of the same name under `/usr/share/applications`, and `/etc/xdg` is read before it |
| `/etc/photon/airplay.conf` (optional) | The user | Machine-wide AirPlay settings. Not shipped: the packaged defaults are in `/usr/share/photon/defaults/airplay.conf` and a user's own choices in `~/.config/photon/airplay.conf` |
| `/etc/photon/no-boot-theme` (optional) | `photon-limine-theme --remove` | Marks that the user opted out of the boot menu theme |
| `/etc/photon/repo-base-url` (optional) | The user or CI | Overrides the download location, for a mirror or for tests |
