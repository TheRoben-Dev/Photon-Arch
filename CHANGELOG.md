# Changelog

All notable changes to this project. Newest first.

## Unreleased

### Desktop widgets (2026-12-04)

- Four desktop widgets in the dossier style (Add Widgets, search "Photon"): **Photon Clock** (serif figures with a 60-tick second ruler, or a line-circle dial; optional second time zone), **Photon Telemetry** (processor, graphics, memory, network as dot meters with leader lines, storage, a load trace; the discrete GPU is picked automatically), **Photon Now Playing** (the cover through a 1-bit dither, the track as a signal line you can click to seek, player buttons) and **Photon System Status** (updates, network, Tailscale, SSH, power; a click opens that Control Center page, never a password prompt).
- They follow the active Look live, scale as one print when resized, and each has a plate setting: lines only, veil or solid.

### Field guide (2026-12-04)

- New user guide, `docs/guide/` (Roben): eleven chapters on installing, updates and rollback with the boot guard, Control Center, login and the wallet, Secure Boot, Looks and the desktop widgets, home network, SSH and Tailscale, AirPlay and Apple devices, Game Mode and power, Claude, and troubleshooting. Plain Markdown that GitHub shows as is.
- New package `photon-guide`, in the menu as **Guide**: the same chapters as a dossier sheet that follows the active Look. Chapters on a rail like Control Center's, search over every section, the sections down the right edge, Copy on every terminal block (without the comments), "Open in Control Center" on chapters that have a page, and a plate for the next chapter. `photon-guide 05`, `photon-guide secure-boot` or `photon-guide kcm_photon_looks` opens on a chapter. Welcome's last step links to it. Installed with the desktop (photon-desktop).

### Photon apps, built in deeper (2026-12-04)

- Control Center's Photon apps page is redesigned in the dossier style: a roster of the six apps (version, running, one live line each), then the selected app's file with what it is doing now (Nightgrid hosts, alerts and tunnels; Savefile clipping and last clip; Scanline and Luma libraries) and every way it is built into Photon, with this user's switches. App icons keep their own logos.
- New `photon-apps` command (`status --json`, per-user switches, Steam re-add, Nightgrid tunnels). No password prompts.
- Video and music now open in Lightcone (it plays files and links it is handed since 0.12.1); Haruna is the fallback and one switch away. Disc images open in Ark, not Scanline.
- KRunner: Nightgrid hosts show whether they are up; "tunnel NAME" starts or stops a saved tunnel.

### The last stock icons, pointers and sounds, in the dossier style (2026-12-04)

- Icons (D-50): applications, settings and dialogs on dossier plates (square, one chamfer, registration cross); file icons show their type's code ("PDF", "PY"); flat folders. Menu, toolbar and tray icons, the busy spinner and emoji are Photon's own now (4,023 of Breeze's 4,354 action names; the rest belong to apps Photon doesn't ship).
- Pointers: every shape is drawn for Photon; busy and progress are an animated ring of ticks.
- Sounds: the ~30 names that still came from the freedesktop theme (new mail, window attention, camera shutter, network, speaker test...) are synthesised in Photon's style. New optional sound theme `Photon Dossier` (print head, stamp, paper feed) in System Settings, Notifications.

### Claude desktop app (2026-12-03)

- New optional package `photon-claude-desktop` (D-49): Anthropic's Claude desktop app (Chat, Cowork, Claude Code) on Photon. `sudo pacman -S photon-claude-desktop` adds Claude to the menu; the app itself downloads from Anthropic on this computer, checked against Anthropic's pinned signing key and signed index, into `/opt/claude-desktop`. A daily timer keeps it current (`photon-claude-desktop status|check|update`). Cowork's QEMU, OVMF and virtiofsd come from Arch, with the file names the app looks for. Anthropic's Linux app is a beta and Arch is not a distribution they support.

### Secure Boot fixes (2026-12-03)

- With `photon-secureboot setup` done, changing the boot menu's Look or a boot-guard rollback would have left Limine refusing to start ("CHECKSUM MISMATCH FOR CONFIG FILE"). Both now re-enroll and re-sign through the new `photon-secureboot reseal`.
- The boot menu wallpaper carries its checksum, so it still shows with Secure Boot on.
- `docs/testing.md`: firmware steps for Secure Boot on real hardware (Setup Mode, setup, Windows UEFI mode).

### Claude Code (2026-12-03)

- Optional package `photon-claude-code` (D-47, Roben): `sudo pacman -S photon-claude-code`, then `claude`. The first run installs Claude Code with Anthropic's own installer into your `~/.local` and it keeps itself up to date from there. Photon does not ship Claude Code's binary, because its license does not allow it. `claude --photon-reinstall` runs the installer again.

### Caps Lock and Num Lock no longer block typing (2026-12-03)

- The popup that sat in the middle of the screen and swallowed key presses was OpenLogi's (Logitech keyboards), which KWin focused like any window. Photon now shows lock keys itself (D-48, `photon-lockkeys`): a small dossier strip at the bottom centre, above the panel, for 1.5 s, that can never take focus or a click, so typing carries on. Red only marks a lock turning on; it follows the Look. Design approved by Roben.
- OpenLogi's own popup is turned off once (turning it back on in OpenLogi sticks), and a KWin rule keeps it from ever taking focus.

### Looks (2026-12-03)

- Five Looks, switched in one go from Control Center > Appearance > Looks or `photon-look set` (D-46, Roben): **Dossier** (default, warm black), **Graphite** (cool grey), **Blackout** (pure black for OLED), **Paper** (light, ink on paper) and **Mono** (no red at all). A Look changes the colours, window frames, controls in apps, Plasma style, icons and folders, the terminal, Photon's own wallpaper and Photon's own apps, live and without logging out.
- The same page sets the panel style (top bar, rail, island or classic), the folder style and how much the desktop animates, and has Undo (Ctrl+Z). The boot menu can take the Look too, with an administrator's password.
- New Looks are one entry in `packages/photon-theme/looks.json`.

### Launcher follows the Look (2026-12-03)

- Fix (Roben, hardware test): the launcher's pinned grid now fits the size Plasma actually gives the launcher. It uses three to five columns, names wrap onto two lines instead of being cut off, and rules and crosshairs fall on whole pixels, only around filled cells. The red "new apps" dots sit beside the category name. The launcher is never taller or wider than 90 % of the screen.
- Fix (Roben): "create text" suggested Fonts instead of a text editor. Kate and the Fonts page have better phrases now; search by meaning was running, but its phrases for Kate didn't cover that wording.
- Photon Launcher in the dossier style (Roben approved the mockup): a numbered index, the user's name in Instrument Serif with a greeting, a bar code with uptime and load, pinned apps in a hairline grid with crosshairs, recent files on leader lines, square session buttons and a paper Shut down with the one red mark. The Home and Control Center header buttons are gone, as in the mockup.
- Photon Launcher takes its colours from the active Look (D-46): it reads the Look that `photon-look` links into `~/.local/share/photon/look/` at start, each time it opens, and shortly after the Plasma style changes, so a new Look shows without restarting Plasma. Any Look works, including ones added later; colours a Look leaves out come from the built-in dossier palette, and no Look means the dossier.

### Control Center: Login page (2026-12-03)

- New page under System, "Login". It has a **Power animations** switch with previews of the login, wake, sleep and power-off scenes (D-40, `photon-curtain`). It also has **Open the wallet at login without asking** (D-41, `photon-wallet`), which asks for the wallet's password once and says plainly that this is as safe as an empty wallet password. Neither needs root, so the page never shows a polkit prompt. The password reaches the tool on stdin, never on its command line (new `ToolKcm::runInput`).

### Ryoku ports and GPL-3.0 (2026-12-02)

- Photon is now GPL-3.0-or-later (was MIT), to match Ryoku, which it now takes work from (D-45, Roben). `NOTICE` lists what was adapted; the README credits Ryoku.
- `photon-rollback` (photon-boot): lists updates and the packages each changed, starts the system from before one (`boot <id>`, once) and keeps it (`keep`).
- Boot guard (photon-boot), after Ryoku's: after an update, two boots in a row without a desktop send the next boot to the snapshot from before the update, once, with a notice on how to keep it. A desktop (Plasma or Game Mode) that stays up 45 s disarms it.
- Hardware defaults from Ryoku: Bluetooth autosuspend off (audio dropping on MT7922 and similar), HDA codec power saving off (clicks, HDMI audio losing its first second), Xbox controllers over Bluetooth, `uinput` at boot, split-lock mitigation off for games, and the Wi-Fi country set from the time zone so 5 GHz works.

### Tailscale (2026-12-02)

- Tailscale built in (Roben, D-44): Control Center has a Tailscale page under Network. Turn it on with one password; it opens the sign-in page, then shows the connection, this computer's address, your devices with online state, the exit node (use one, allow local network access, or offer this computer), Tailscale DNS, subnet routes and Tailscale SSH, all without further passwords. Opening the page never asks for one. Tailscale itself is Arch's package and updates with the system; new package `photon-tailscale` sets it up: `tailscaled` off until turned on, DNS through systemd-resolved so device names keep working, and the tailnet in the firewall's home zone. New icon `photon-tailscale` in the Photon icon theme.

### Launcher, search and Zen (2026-12-02)

- New application launcher, Photon Launcher (D-42, Roben: "the start menu could also see some sprucing up in style & features"). Black, white and red with Nightgrid's cut corners; search over apps, files and settings; pinned apps; recent apps and files; all apps A to Z and by category; Game Mode and the session in the footer; Home folder and Control Center in the header. Replaces Kickoff on new and existing panels (pins and shortcut kept).
- Fix: Zen showed no icon in the menu and the panel (Roben). Zen's own "make default browser" prompt had made an icon-less copy of Zen the default browser. The prompt is off now, and a migration points the default back at Zen and removes the copy. Zen has a Photon icon.
- Fix: desktops set up before 2026-12-01 kept the old cyan colours, because Plasma copies a scheme's colours into the user's settings. A migration refreshes them for Photon's schemes.
- Restart and sleep have their own icons instead of the power symbol.
- Icons for 76 common outside apps (Steam, Discord, Spotify, OBS, VLC, GIMP, Blender, browsers, LibreOffice, JetBrains IDEs and more): each keeps its own mark and colour, on the Nightgrid tile (Roben).
- Search by meaning (D-43, Roben: "is it also possible to have natural language search?"). The launcher and KRunner understand plain questions: "make the screen warmer" finds Night Light, "pair my headphones" finds Bluetooth, "lock the computer" locks it. Results show under Suggested. It runs on this computer in milliseconds, and nothing is sent anywhere. English only for now.

### Control Center sidebar (2026-12-02)

- Fix: pages from KDE showed dimmer text in the sidebar than Photon's own pages, so the list looked uneven (Roben). Every entry now uses the same text colour; the selection bar and highlight still mark the open page.

### App restart notice (2026-12-02)

- When an app update lands while the old version is still open, the "Nightgrid updated" notification now says "Restart Nightgrid to use it" and has a "Restart now" button (Roben: Nightgrid kept showing 1.28.0 until it was restarted). It matches the user's running processes against the package's files and their start time against the update's. The button stops the old processes and starts the app again.

### README (2026-12-02)

- README rewritten (Roben): banner art, screenshots from the CI install test, what Photon is, its features, how to install, update channels and rollback. Images in `docs/readme/`.

### Power animations (2026-12-02)

- Login, wake, sleep and power off each have an animation on the beat of their own sound (D-40, Roben). Two black shutters open from, or close to, one white line; the Photon name lights on every knock and sends a line of light along the grid. New sounds for wake, sleep and power off, in the login sound's family. `photon-curtain on|off` switches the pictures; `photon-curtain login|wake|sleep|shutdown` plays one. Sleep waits 1.8 s for its scene, power off about 3 s.
- Fixed (2026-12-03): the sleep and wake animations now show with the lock screen on. Plasma locks as the computer goes to sleep and KWin then hid the scene; `photon-curtain-view` (photon-kcms) asks KWin to keep it above the lock screen, the sleep scene closes over the lock screen and the wake scene opens over it. logind gives the sleep scene up to 10 s.

### Wallet (2026-12-02)

- The KDE wallet no longer has to ask for its password at every boot on a computer that logs in automatically (D-41, Roben). `photon-wallet remember` asks for the wallet's password once; after that it opens at login by itself, also on the way back from Game Mode. New installs with automatic login get a wallet that never asks. `photon-wallet forget` undoes it.

### Firewall (2026-12-02)

- Fix: a power cut soon after the first boot could leave the firewall broken for good, or AirPlay blocked for good (D-39). The first-boot firewall steps had not forced their files to disk, so `home.xml` (which firewalld then refuses to load) or the step's own "done" mark came back empty. The steps now write to disk before they finish, an empty mark means "do it again", and `photon-firewall-heal` removes an empty zone file before firewalld starts and puts Photon's rules back after it, so a computer already hit repairs itself at the next boot. Found by the install test, which cuts the power 20 seconds after the first boot.

### App updates (2026-12-01)

- Every app Photon builds from someone else's release now updates on its own (Roben): every six hours `.github/workflows/updates.yml` compares Nightgrid, Lightcone, Luma ModMan, Savefile, Scanline, Screening, Sidra, OpenLogi, Zen, Decky Loader, GE-Proton, UxPlay, LibrePods and Fluxer with their upstream releases (`ci/check-updates.sh`), raises the ones that are behind, test-builds them and commits the ones that build, which publishes them to dev. Gamescope's session, the two Limine tools and opendrop-rs carry Photon's patches or a commit pin, so they are reported, not raised. A failed build, an unreadable upstream or a package that needs a person goes into one issue. Replaces the daily pin check (`pins.yml`), which only reported.

### Control Center and Welcome (2026-11-30)

- Fix: after choosing an AirPlay speaker (Roben's MacBook) with "Play here", AirPlay receiving stopped working (Roben). Received sound followed the default output to the speaker, so it left the computer and stalled with it. Received AirPlay sound now always plays on this computer (the speaker watcher moves it back, and now runs whenever sending is on). Classic mode's UDP ports moved to 6101 and up, away from the ones PipeWire's sender uses. This computer's own receivers are never listed as speakers. New "Play on this computer" button (`photon-airplay speakers local`) sends every stream back to the computer's own output, whatever the speakers are doing.
- Photon's apps (Control Center, Welcome) follow the theme: frames, focus and filled buttons are white instead of cyan, red stays the one accent (`org.photon.ui` roles).
- Fix: Control Center crashed when leaving a page made in QML (Users, AirPlay and others). The old page's widget outlived its module and was laid out once more after the module was freed. Both are now removed at once, the widget taken out of the layout first. The install test opens every page one after another, twice (`photon-control-center --cycle`).
- AirPlay: "Classic AirPlay" setting (D-38, Roben: the media player showed no progress and pause and skip did nothing for music from the iPhone). AirPlay 2 receiving cannot do either in shairport-sync; classic mode runs a classic-only build (`shairport-sync-classic`, new package) whose pause, skip and progress bar work. Off by default, because it gives up AirPlay 2 grouping with HomePods and the Home app.
- Power page: "By itself" section for Idle Node starting on its own (D-37): the switch, the minutes, the five things that may hold it back, an optional time window, and one line saying what holds it back right now. Off by default.
- Welcome, Control Center, AirPlay, Game Mode and Windows apps use their own icons from the Photon icon theme (`org.photon.*`, D-35) in their menu entries and windows, with the old stock icon as a fallback. Welcome had none before (Roben).
- Welcome offers to install a missing Photon package (for example `photon-apple` for the Apple Music step) instead of only saying it is missing. `photon-apple` now comes with the desktop (through `photon-kcms`).
- Fix: Control Center asked for a password every 30 seconds. Its overview runs `photon-ssh status`, which asked firewalld, and Arch's polkit policy wants a password even to read firewalld's state. `photon-ssh status` now asks firewalld only as root.
- Reading the firewall no longer asks for a password for an administrator at the computer (polkit rule in `photon-settings`); changing it still does. `photon-ssh status` still never asks firewalld as a user: even that query raised a prompt on Roben's PC, from the Home network page.
- New app `photon-welcome`, opened at the first login until it is finished: Steam sign-in in Steam's own window, pointing to its QR code, with Start in Game Mode (D-27); Apple Music with Cider recommended and Sidra free (D-30); apps for the peripherals plugged in (D-26); remote access over SSH (D-23); the computer's name and the update channel. It stays in the menu as Welcome.
- New app `photon-control-center` (D-24): one settings window with every KDE settings page and Photon's own, in Photon's sections (Updates, Network, Devices, AirPlay, Remote access, Gaming, Power, Apps, Appearance, System, About), with search and an overview of updates, network, AirPlay, SSH, Game Mode and Idle Node. KDE System Settings stays installed but is hidden from the menu.
- New Photon pages: Updates and channel (`photon-update`: what is waiting, install, switch channel, recent changes), Remote access (SSH), Game Mode, Idle Node and Wake-on-LAN, Peripherals, Home network, Graphics and drivers, Photon apps and About (with "Copy report").
- "AirPlay" in the menu opens the AirPlay page in Control Center.
- Spectacle's shortcut stopgap (`/etc/xdg/kglobalshortcutsrc`) is gone: the desktop no longer installs Spectacle, so Print is Screening's alone.
- Fix: the panel's Nightgrid pin, its AppStream entry and the VM test pointed at `Nightgrid.desktop`, which 1.28.0's package no longer ships.

### Apple devices, part 1 (2026-11-30, D-25)

- Apple key symbols now reach every KDE app (menus, tooltips, shortcut settings) after the next login, through two small Qt catalogues; English UI only.
- AirDrop: MediaTek MT7922 (`mt7921e`) tested and marked as unable to AirDrop (it hears Apple devices but they never see it); `filin --check` passing no longer counts as "works". The page points to a carl9170 USB adapter and LocalSend when no adapter qualifies.
- `photon-apple`: Apple keyboards, trackpads and mice. Finds them over USB and Bluetooth with their battery level, sets the top row (media keys or F1 to F12), swaps ⌥ and ⌘, and fixes the § and < keys on ISO (Swedish) keyboards, now and at boot (`hid_apple` options, through polkit).
- Mac-style shortcuts (Roben's choice, off by default): ⌘C, ⌘V, ⌘Tab, ⌘Space, ⌘⇧4 and the rest through keyd, on every keyboard. ⌃C still stops a program in a terminal.
- Apple key symbols (off by default): `org.photon.ui`'s new `Prefs` shows shortcuts as ⌘ ⌥ ⌃ ⇧ in Photon's own apps, matching whether Mac-style shortcuts are on.
- iCloud (part 2): iCloud in KDE's calendar and contacts setup, installed on first use; iCloud Drive and Photos in `~/iCloud` through rclone, with one 2FA code and a reminder when Apple's 30-day sign-in runs out. Control Center page "iCloud".
- AirPods (part 3): LibrePods built for Photon; one switch on the "AirPods" page turns on battery per bud and case, ear detection and noise control (BlueZ and WirePlumber set up, undone when switched off).
- iPad as a second screen (part 4): KDE's virtual monitor at the iPad's resolution over VNC, home network only, with the address and password on the "iPad as a Display" page.
- AirDrop & File Sharing (part 5): LocalSend in one click for sharing both ways; experimental AirDrop receiving through opendrop-rs (built for Photon) on a Wi-Fi adapter that can do it and is not the one the PC is online with.
- Apple Music: the "Apple Music" page installs Cider (paid, recommended, from Flathub; Photon does not ship it) or Sidra (free, `sidra-bin` in Photon's repository) in one click.
- Control Center page "Magic Keyboard & Trackpad" (`kcm_photon_apple_keyboard`, section "Apple devices"), with Mac-style trackpad defaults in one click.

### M8: NVIDIA and real hardware (started 2026-11-30)

- Game Mode output mode is a setting: `photon-gamemode output auto|native|WIDTHxHEIGHT`. With the NVIDIA driver, 4K screens default to 1920x1080: at 4K gamescope shows bands of garbage whenever Steam animates once the desktop has used the GPU (scattered scanout buffers, CachyOS/gamescope-session#29). Confirmed clean at 1080p by Roben, RTX 4070 Super.
- Spectacle is no longer installed: `photon-desktop` lists Plasma's components itself instead of depending on `plasma-meta` (which requires Spectacle). Existing systems lose `plasma-meta` and Spectacle after the update (migration 0005), unless something else needs them or they were installed by hand.
- Idle Node stops the AirPlay receivers while it is on and starts them again afterwards (Roben saw the PC still offered as an AirPlay target while frozen).
- `photon-idle diagnose`: processor settings, sleep-state shares, busiest programs and interrupts, to see what an idle PC is doing. First hardware figures for Idle Node are in `packages/photon-idle/README.md`.
- Idle Node can start by itself (Roben: "a setting for Idle Node to trigger on its own under certain user defined conditions", D-37): `photon-idle auto on`, after a set time without keyboard, mouse or controller use, and never while sound is playing, a game is running, a download is going, the processor or a drive is busy, or packages are being updated. Each rule and an optional time window are settings. Off by default.
- Animated backdrop (Roben: "subtle glow animations following the grid lines", "Photon branding should also be in it", D-36): the wallpaper now carries the name, and the new wallpaper type "Photon Grid" runs glow pulses along the grid lines and a band of light over the name. It rests behind maximised or fullscreen windows, on battery and with animations off, and has a switch for the still picture. Default for new users, and existing desktops that still show the plain Photon picture switch to it at the next login; not seen on hardware yet.
- Login sound is Photon's signature now: 4.3 s, ending on a four-knock motif, with a matching 2.2 s logout. It plays at desktop start by default (`photon-login-sound off` to silence).
- Icons and sounds made Photon's own (Roben: "i want everything to look & sound custom and suitable to Nightgrid", D-35). Icon theme now covers applications, Photon's apps (`org.photon.*`, Welcome included), all settings pages, launcher categories, devices, file types and the panel's status icons: about 1,470 names, each as a large and a small drawing. New sound theme `Photon`, synthesised (login, logout, dialogs, notifications, devices, power, volume, trash and the rest of Plasma's set), set as the default. Sounds reworked after Roben's first listen over three rounds, into machine voices: relay thunks, switch ticks, drive seeks, muted knocks, low thuds and noise, dark and dry, with no square waves or bit crushing. Not heard or seen on hardware yet. Breeze's toolbar and menu action glyphs are unchanged.
- Folders redrawn, in four finishes the user chooses between (Roben: "go with all as user preferences"): graphite (default), graphite with a red tab, outline and light. Each is an icon theme, picked in System Settings under Colours & Themes, Icons.
- Mouse pointers redrawn in the macOS manner (Roben), original shapes: black with a white edge and a faint halo. Arrow, pointing hand, text, four resize directions and move; busy, forbidden and the rest still come from Breeze.
- Theme recoloured to black, white and red (Roben: colours are accents, not primaries, and cyan is not a Nightgrid lead). Icons, folders, panels, wallpaper and pointer are neutral; red marks only the active window, the selected row, progress and three icons. No full-width coloured line on windows any more.
- Theme: boot splash (Plymouth theme `photon`: the name and six segments, matching the session splash), on for new installs, `photon-boot-splash on|off` for existing ones. Mouse pointer theme `Photon` (the arrow redrawn; other shapes from Breeze). Neither seen on hardware yet.
- The live ISO can start with Secure Boot on (D-19, part 2): Fedora's Microsoft-signed shim in front of systemd-boot, unified kernel images, and a key per ISO build whose certificate (`EFI/BOOT/PHOTON-MOK.cer`) is enrolled once in shim's MokManager screen. The shim is signed for both Microsoft CAs (2011 and 2023). Boots in CI with Secure Boot enforced; unconfirmed on hardware.
- Secure Boot with the computer's own keys (D-19, part 1): `photon-secureboot status|setup|disable` in `photon-boot`. Off until `setup` is run with the firmware in Setup Mode. Tested in CI on firmware that enforces Secure Boot, not yet on hardware.
- Idle Node (D-34, Roben): new package `photon-idle`. `photon-idle on` freezes the desktop or Game Mode, switches the screen off and sets the power-saver profile while SSH and the network stay up; any key, mouse button or controller button brings everything back as it was. Wake-on-LAN is on by default for wired networks (`photon-idle wol on|off`), `photon-idle sleep` suspends, `photon-idle measure` reads CPU and graphics card power.
- Decky Loader is part of Game Mode, on by default (D-33, Roben): new package `decky-loader` (upstream 3.3.1, from `[photon]`), started with Game Mode for its user. `photon-gamemode decky on|off`; when it is off, the desktop offers to turn it back on.
- Rule: no third-party repositories in `pacman.conf` (D-32, Roben: "we never want anyone elses outage to prevent OS updates"). The install test fails if any repository besides Arch's and Photon's is configured.
- Fluxer (chat) ships with the desktop, repackaged into `[photon]` (D-31, Roben). The first variant, Fluxer's own repository (`photon-fluxer`), was dropped before it reached a channel.
- Web browser: Zen replaces Firefox (D-29, Roben). `zen-browser-bin` is vendored; `/etc/xdg/mimeapps.list` makes it the handler for web links only. Orion for Linux was checked first: discontinued by Kagi, no maintained fork.
- `photon-gamemode hdr off` now really keeps the screen out of HDR: Steam enables HDR through gamescope regardless of the session's "HDR supported" hint, so the session gives gamescope a display script without HDR.
- Game Mode HDR is a setting: `photon-gamemode hdr on|off|auto`. Default `auto`: HDR only if the desktop had it on when you switched; upstream always offered it, so Steam put every HDR-capable screen into HDR (noticed by Roben on his TV).
- `photon-gamemode`: HDR hand-over. Switching to Game Mode turns the desktop's HDR off first and the desktop turns it back on when it returns; Unproven: the corruption on NVIDIA it was written for also happens with desktop HDR off.
- `photon-gamemode`: a way out of Game Mode that does not depend on Steam. Ctrl+Alt+Backspace (xbindkeys, `/etc/xbindkeysrc`) and `photon-gamemode switch desktop`, which now also works from a text console or SSH. Hotkey untested on hardware.
- `photon-nvidia`: NVIDIA's open driver through DKMS for both kernels, with mode setting and suspend settings. The installer installs it when it finds a GTX 16xx / RTX 20xx or newer card (`NVIDIA=auto|yes|no`), and the live ISO carries it. Reason: on Roben's NVIDIA desktop the kernel's `nouveau` driver left the wallpaper black and the panel flickering. The same driver installed by hand fixed it there (RTX 4070 Super); the package and the detection themselves are not yet confirmed on hardware.
- AirPlay is open on the home network only (firewalld `home` zone; the network at first boot is marked as home, `photon-airplay home on|off` for others). Mirrored screens open in a window by default. Audio receive and screen mirroring confirmed on Roben's desktop.
- OpenSSH is installed but off (D-23). `photon-ssh on|off|status`, `photon-ssh add-key <key|file|github:USER>`, `photon-ssh passwords on|off`; no root logins; SSH is removed from the public firewall zone and open on the home network only.

### Nightgrid 1.28.0 (2026-11-30)

- `nightgrid-bin` 1.28.0. Nightgrid starts in the tray at login (`/etc/xdg/autostart`; its own "Start at login" switch turns it off per user).
- `ssh://`, `sftp://` and `nightgrid://` links open in Nightgrid, which shows the matching saved host and asks before connecting.
- KRunner lists Nightgrid's saved hosts: type a host's name (or "ng proxmox") to open its terminal, with "Files in Nightgrid" as the second action.

### Apple Music (2026-11-30)

- D-30 (Roben's decision): Photon Welcome recommends Cider for Apple Music (paid, installed from Flathub) and offers Sidra as the free choice. The Welcome step comes with Welcome; it uses the same `photon-apple music` commands as the Apple Music page in Control Center.

### Photon system apps, part 1: AirPlay (2026-11-30)

- D-21: Photon's own system apps are built with Qt 6 QML and Kirigami (Roben's choice). AirPlay comes first, then Photon Update and Photon Welcome.
- `photon-ui`: the QML module `org.photon.ui`, Nightgrid's look as components (chamfered panels and buttons, section labels, status pills, page header). Its colours and sizes are generated from `tokens.json` at build time.
- `photon-kcms`: an AirPlay page in System Settings, covering the name, audio and screen receiving with live service state, full screen, the PIN, sending to speakers with the list of found speakers, and the background services. "AirPlay" in the menu opens it. It's the first compiled `photon-*` package: CI now installs each package's `makedepends`.
- `photon-airplay status --json` for the page.
- Mirroring opens in a window by default; "Mirror full screen" switches to full screen.
- For homes with several AirPlay speakers: every speaker with its own volume and a "Play here" button, a speaker group that plays as one "AirPlay group" output, and a favourite speaker that becomes the output by itself when it turns on (`photon-airplay-send-watch.service`).
- Receiving: Now playing with the track and the device, and a Disconnect button; the output received audio plays through; following the device's volume or fixed full volume; a sync offset of up to a second either way.
- Mirroring: quality (auto, 1080p, 1440p, 4K) and 30 or 60 fps; whether a new device can take over; forgetting devices that entered the PIN.
- D-22 (Roben's decision): a device that mirrored before connects straight away, and a new device enters a PIN once. The PIN is made per user and shown on the AirPlay page, or set by hand. Audio can't ask for a PIN (shairport-sync has no pairing), so it stays limited to the home network by the firewall. The page has a "This is my home network" switch for the network the computer is on (`photon-airplay home`).
- D-23 (Roben's decision): OpenSSH ships installed, off until switched on in Photon Welcome, and reachable only from the home network. The package side is built (`photon-ssh`); the Welcome step comes with Welcome.
- `photon-ui` now packs its QML folder as a tar for makepkg, which takes sources by file name only (that stopped the build).

### Screening (2026-11-30)

- Screening 1.1.2 is the system screenshot app: Print takes a selection, Shift+Print the screen, Meta+Print a window, Ctrl+Print copies only, Meta+Shift+T reads text (OCR). It captures through KWin, sits in the tray from login, and is updated by pacman (its own updater is off). Built into `[photon]` from Screening's own PKGBUILD.
- `tesseract` is installed for Capture Text.
- Spectacle still comes with `plasma-meta` for now; its shortcuts are unbound (`/etc/xdg/kglobalshortcutsrc`) so Print goes to Screening.
- `xdg-desktop-portal` and its KDE back end are now explicit dependencies of `photon-desktop`.

### Peripherals (2026-11-30)

- `photon-peripherals` (D-26): recognises Logitech, Razer (OpenRazer with OpenRGB), gaming headsets, Corsair, RGB controllers, liquid coolers and Stream Decks, and offers the open-source app for each. At login and when one is plugged in, a notification offers Install, Not now or Don't ask again. Welcome and Control Center will list the same. `photon-peripherals detect` shows what it finds.
- `openlogi-bin` 0.9.0 in `[photon]`: OpenLogi, an open-source Logi Options+, repackaged from its signed Arch release, offered for Logitech devices. Its agent runs for each user once installed.

### App integration, batch 2 (2026-11-30)

- Savefile 0.55.0: its own Plasma notifications (Open, Trim, Show in folder) and "Open with" for videos. The KRunner runner now reads `savefile status --json`: clipping on or off with the buffer length, the session and its bookmarks, and "Play last clip" with Trim and Show in folder.
- Luma Modman 0.26.0: Dolphin's "Install mod with Luma" on zip, 7z, rar and tar archives hands the archive to Luma, which asks for the game and a confirmation. Alt+Space reads `luma games --json`, and "Open in Luma Modman" (or any non-Steam game) goes straight to that game's mods.
- Scanline 0.14.0: double-clicking a game file in Dolphin plays it in Scanline (Game Boy, GBA, DS, Switch, `.chd`, `.cso`, `.cue` and more). The package now uses the release's launcher, desktop entry and file types. `.iso` stays under "Open with", since ISOs are also install discs. CI checks the file types and defaults.

### App integration, batch 1 (2026-11-30)

- `photon-integrations`, in `photon-desktop`: Roben's apps built into Plasma rather than shipped next to it. No daemon; each piece is a file Plasma, pacman or systemd already reads, and skips an app that is not installed.
- KRunner (Alt+Space): a Photon runner finds Luma Modman's games (play through Steam, or open in Luma), Scanline's library (play), each app, and Savefile's clip controls. D-Bus starts it on the first query; it exits when idle.
- Global shortcuts, changeable in System Settings: Meta+Alt+N Nightgrid, Meta+Alt+L Lightcone, Meta+Alt+B Savefile bookmark, Meta+Alt+R Savefile session. "Save clip" is listed without a key, since Savefile registers its own.
- Dolphin: "Add to Scanline library" on folders.
- "Nightgrid 1.28.0 updated" notifications with a "What's new" button after `pacman` updates one of the apps, since their own updaters are hidden.
- Lightcone, Luma Modman and Scanline are added to the user's Steam library once, at a login while Steam is closed.
- CI: install-test phase `integrations` (`ci/vm/integrations.sh`).
- Upstream prompts for batch 2 in `docs/upstream-requests/` (`integration-contract.md` and one per app).

### M7: gaming, Game Mode, Windows programs (started 2026-11-29, in progress)

- `photon-gaming`: Steam, gamescope, 32-bit drivers for AMD and Intel, MangoHud, GameMode, umu-launcher, protontricks, Luma Modman and Scanline. Installed by default by the installer (`GAMING=yes`).
- Migration `0004-multilib` switches on Arch's multilib repository (Steam and 32-bit libraries) on every installed system.
- `photon-gamemode`: "Game Mode" login session, `photon-gamemode switch game|desktop` and `boot game|desktop`, password-less switching through a small root helper, and a fallback to the desktop when gamescope does not start.
- The session is CachyOS's `gamescope-session` 1.1.6, vendored with a patch: it no longer deletes games when the disk is nearly full, and its root helper validates its argument.
- System Proton (D-20): `proton-ge-custom-bin` (GE-Proton, vendored) is part of `photon-gaming`. Steam lists it as "Proton-GE", umu-launcher and `photon-winapps` use it through `PROTONPATH`, and it updates with `pacman`. The `ntsync` module is loaded at boot.
- `photon-winapps`: opening a `.exe`, `.msi` or `.bat` shows a dialog (Bottles, Proton with its own prefix under `/games`, or run once). Nothing runs before the choice; no binfmt.
- CI: the install test has a Game Mode phase (`ci/vm/gamemode.sh`), and the clean-container check resolves the dependencies of every meta package with multilib on.

### M6: AirPlay (started 2026-11-29, in progress)

- `photon-airplay`: AirPlay 2 audio receiver (shairport-sync 5 with the PipeWire back end, as a user service), screen mirroring receiver (UxPlay as `<host> Screen` on ports 7200 to 7202, with its own device ID), and AirPlay speakers as sound outputs (PipeWire RAOP discovery). In the default install.
- One settings tool for all three: `photon-airplay` (`status`, `set`, `apply`) and an "AirPlay" entry in the application menu. A user's choices need no root.
- firewalld service `photon-airplay`, added once and only for senders with private addresses. `avahi-daemon` and `nqptp` are enabled by the Photon preset.
- UxPlay 1.73.7 is vendored from the AUR (`packages/aur-vendored/uxplay`); it is not in the Arch repositories.
- CI: a "Package facts" workflow prints what the Arch repositories hold (the build sandbox cannot reach the mirrors), and the install test has an AirPlay phase (`ci/vm/airplay.sh`).
- Hardware checklist for AirPlay in `docs/testing.md`. Nothing with a real Apple device is verified yet.

### M5: app integration (started 2026-11-29, in progress)

- App packages built from pinned release artifacts, nothing compiled: `nightgrid-bin` 1.27.1 (from the `.deb`), `lightcone-bin` 0.12.0-test.83 (only test builds exist), `savefile-bin` 0.54.0, `luma-modman-bin` 0.25.2, `scanline-bin` 0.13.3. Each has a launcher on `PATH`, a desktop entry, an icon, AppStream metadata, its licence files, and the marker `/usr/share/<app>/packaged`.
- Savefile 0.54.0 already reads that marker (hides its updater) and records through `gpu-screen-recorder` on Wayland, so it is in the default install. Its libVLC dependency is the split packages (`libvlc` and plugins), which keeps the VLC player itself out.
- `photon-desktop` installs Nightgrid, Lightcone, Savefile and Haruna (the stock player that opens media files until Lightcone can be handed one). Luma Modman and Scanline are built and wait for `photon-gaming` (M7).
- New users get the stock Plasma panel with Dolphin, Firefox, Konsole, Nightgrid and Lightcone pinned (layout script in the look-and-feel package).
- CI builds the app packages next to the vendored AUR packages, and the clean-container check resolves every app package's dependencies against the Arch repositories.

### M4: Nightgrid theme (started 2026-11-29, in progress)

- Reworked after Roben's review (2026-11-30): cyan leads and magenta and red come second, yellow is out of the desktop chrome. New: window decoration with a cut corner (Aurorae), Plasma style for panel, popups and tooltips, an icon theme (folders and about 30 applications redrawn), a wallpaper with glow and corner brackets, a splash screen, and the wallpaper on the login and lock screens.
- `packages/photon-theme/tokens.json`: the design tokens of Nightgrid v1.27.1 (three built-in themes, fonts, chamfer sizes), written by `extract-tokens.py` from a Nightgrid checkout.
- `generate.py` builds every theme file from the tokens at package build time: KDE colour schemes, Konsole colour schemes and a default profile (same ANSI mapping as Nightgrid's terminal), a 4K grid wallpaper per theme, the look-and-feel package `org.photon.nightgrid.desktop`, and the system defaults in `/etc/xdg` that select them. Nightgrid is the default; Ice and Bloodline are installed as alternatives.
- `photon-theme` ships Rajdhani (OFL 1.1, from google/fonts, checksums pinned) for window titles. `photon-desktop` depends on the theme.
- Boot menu: `photon-limine-theme` writes the palette, branding and a grid wallpaper into one marked block of `limine.conf` (pacman hook on theme updates, and the installer after it creates the boot menu). `photon-limine-theme --remove` opts out.
- CI: the live ISO boot test now also checks the screenshot against the palette (`ci/check-theme.py`), so a desktop that came up with stock Breeze colours fails the run.

### M3: installer and rollback (2026-11-29, passes in CI)

- Vendored `limine-mkinitcpio-hook` 1.41.0 and `limine-snapper-sync` 1.33.1 from the AUR (`packages/aur-vendored/`, pinned to AUR commits), built and signed in CI by `ci/build-vendored.sh` and cached between runs.
- Added `photon-boot`: Limine, boot entries per kernel, snapper with pre/post snapshots around pacman transactions (`snap-pac`), a boot menu entry per snapshot, and the initramfs hook that lets a read-only snapshot boot.
- Added `photon-installer` with `photon-install` (interactive or `--config`): erases one disk, creates a 4 GiB EFI system partition and Btrfs with the subvolumes from ARCHITECTURE.md, installs `linux-zen` and `linux-lts` with headers, the desktop and `photon-boot`, creates the user, and installs Limine with a UEFI fallback copy. It is on the live ISO.
- Added system migration `0003-pacman-mirror`: enables Arch's geo mirror when the mirrorlist has no active server (the live medium's case).
- `photon-settings`: sudo for the `wheel` group, regional formats default (`sv_SE.UTF-8` for dates, units, paper and currency, language stays English), services for snapshot sync and cleanup, and the boot marker for VM tests (was in `photon-live`; now `photon-smoke`, also usable on installed systems when the VM passes the credential `photon.smoke`).
- CI: `ci/install-test.sh` installs unattended from the ISO to a virtual disk, with this commit's packages served to the VM, then boots the installed system and waits for the desktop.
- The ISO carries the signed repository it was built from (`/usr/share/photon/iso-repo`) and `photon-install` installs the Photon packages from it. Found by Roben's first install in UTM, which failed with `target not found: photon-desktop` because the published stable channel did not have the packages yet, while the CI test had served them to the VM itself. The CI test now installs the way a person does.
- `photon-install` removes the Photon package database it synced from the medium, so the first `pacman -Sy` on the installed system fetches the channel's own database. Found by the rollback test: pacman reported an invalid signature for `photon`, because it kept the medium's database next to the channel's signature.
- Rollback test in CI (`ci/vm/rollback.sh`): update from the testing channel, break the desktop, boot the pre-update snapshot, restore it, boot normally and check.
- Rollback verified in CI run 46303915006: update 0.1.0.r35 to r35.1 with pre and post snapshots, compositor removed, snapshot 2 booted read-only from the boot menu, restored with `limine-snapper-sync --restore`, normal boot back on r35 with the desktop running and the old system kept as snapshot 4.
- Roben booted the M2 ISO in UTM on the M1 Max: Plasma live session reached.

### M2: bootable live ISO (2026-11-29, passes in CI and boots in UTM)

- Added `photon-settings` (service presets applied once per unit by a pacman hook, Swedish keyboard default, locale defaults file), `photon-desktop` (meta: Plasma, login manager, everyday apps, audio, network, fonts) and `photon-live` (live user, autologin, pacman keyring on tmpfs, boot marker).
- Added system migration `0002-pacman-repos`: selects the stable channel on a fresh system and adds the pacman include, so images and installs follow the channel without any step outside a package.
- Added the archiso profile in `iso/` (UEFI, systemd-boot, default and safe-graphics entries), `ci/build-iso.sh` and `ci/smoke-iso.sh`, and the job `Live ISO, build and boot` in the `Build and verify` workflow.
- Changed D-05 from SDDM to Plasma Login Manager: Arch's `plasma-meta` now depends on it and no longer on SDDM.
- Wrote the Lightcone upstream request as a ready-to-paste prompt (`docs/upstream-requests/lightcone.md`).
- First green boot: Plasma Wayland session for the live user 20 seconds after boot under KVM, no failed units. An earlier build hung at `systemd-firstboot`'s interactive prompt; the medium now boots with `systemd.firstboot=off`.
- `docs/testing.md`: live ISO section, UTM settings, live session checklist.

### M1: signed repo and update channel (2026-11-29, published)

- First publish from `main` with the real signing key: dev, testing and stable are live on GitHub Releases, and `Verify published repos` installs from all three. Roben confirmed the bootstrap on an Arch medium.

- Named the distro Photon Orchestrator, package and repo prefix `photon` (D-01).
- Added `photon-keyring`, `photon-release` (os-release, `photon-channel`) and `photon-migrate` (runner, pacman hook, user unit, baseline migrations).
- Added CI scripts and workflows: build, `namcap`, sign, assemble per-channel repositories, publish to GitHub Releases, promote, and a clean-container verification of install, channel switch, upgrade and migrations.
- Added `docs/signing.md`, `docs/migrations.md`, `docs/etc-files.md`, `docs/testing.md`.
- CI run 6 passed: build, `namcap`, signing, and 30-odd checks from a clean Arch container (install from stable, switch to testing, upgrade, migration delivery, idempotence, failure and retry, tampered package refused).
- Added an MIT `LICENSE`, matching the app repos.
- Analyzed Lightcone after its source landed (media hub on Godot with embedded libmpv); added `lightcone-bin` to the plan and two upstream requests.
- Recorded the signing key fingerprint and added a workflow that installs from the published channels.
- Changed D-06 to the CachyOS gamescope session after comparing upstream activity.
- Wrote the Savefile Wayland capture request (`docs/upstream-requests/savefile.md`); Savefile is in the default install (D-16).

### M0: discovery and plan (2026-11-29)

- Read the six linked app repos (Nightgrid, Lightcone, Luma Modman, Scanline, Cnema/Savefile, Nightgrid Node) and wrote `docs/app-integration.md`.
- Wrote `docs/PLAN.md`, `docs/ARCHITECTURE.md` and `docs/DECISIONS.md` (D-01 to D-15 with recommendations, plus D-16 to D-19 found during discovery), including a record of what was verified against current Arch and upstream state.
- Summarized proposed upstream changes in `docs/upstream-requests/README.md`.
- Scaffolded the monorepo layout with placeholder READMEs. No packaging, ISO, installer or CI code yet.
