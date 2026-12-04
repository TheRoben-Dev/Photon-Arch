# photon-theme

The Nightgrid look for Plasma, generated from Nightgrid's design tokens (D-09). Milestone M4.

| File | What |
|---|---|
| `brand-icons.json`, `make-brand-icons.py` | Outside apps' marks and colours, from Simple Icons; the script lists which app names get which mark |
| `tokens.json` | Colours of Nightgrid's built-in themes, fonts and chamfer sizes. Written by `extract-tokens.py`, never edited by hand |
| `extract-tokens.py` | Reads a Nightgrid checkout (read-only) and writes `tokens.json` |
| `generate.py` | Builds every theme file from `tokens.json`. Runs in the package build; nothing it writes is committed |
| `wordmark.bin`, `make-wordmark.py` | The name in Rajdhani as a coverage mask for the boot splash; the package build has no font renderer, so `make-wordmark.py` (needs Pillow) draws it once |
| `photon-boot-splash` | Turns the boot splash on or off |
| `Rajdhani-*.ttf`, `Rajdhani-OFL.txt` | The display font, from [google/fonts](https://github.com/google/fonts/tree/main/ofl/rajdhani), OFL 1.1 |

## The look

**Black, white and red** (Roben, 2026-12-01: "its primarily black, red and white", and colours are "accents, not primaries"). Surfaces are Nightgrid's dark tokens, lines and icons are grey and white, focus and hover are white. Red (the `magenta` token) is the one accent and is used sparingly: the bracket on the active window, the bar beside the selected row, progress, the active segment of the splash, and a tick on three icons. Cyan and yellow have no role on the desktop; cyan only remains as the terminal's ANSI cyan. This replaces the first version, where cyan led and red came second.

The shapes are Nightgrid's: hairline boxes with the top left and bottom right corners cut, uppercase Rajdhani labels, the dot grid behind everything.

## What is generated

| Target | Path |
|---|---|
| KDE colour schemes (Nightgrid, Ice, Bloodline) | `/usr/share/color-schemes/Photon*.colors` |
| Window decoration (Aurorae): cut corner, red bracket on the active window, line glyph buttons | `/usr/share/aurorae/themes/Photon/` |
| Plasma style: panel, popups, tooltips as Nightgrid panels | `/usr/share/plasma/desktoptheme/Photon/` |
| Icon theme (D-35, dossier pass D-50): folders, applications, settings pages, launcher categories, devices, file types, the panel's status and tray icons and dialogs. Every name Breeze has in those contexts gets a Photon icon (`nightgrid_icons.py` maps names to glyphs; `breeze-names.txt` is Breeze's list, read by `ci/probe.sh`). Two drawings each: a dossier plate (square, one chamfer, a registration cross on the corner), a sheet with the file type's code in JetBrains Mono ("PDF", "PY"; outlines in `code-glyphs.json`, written by `make-code-glyphs.py`) or a line drawing from 25 px up, the bare glyph in the scheme's text colour below | `/usr/share/icons/Photon/` |
| Menu and toolbar icons, the busy spinner and emoji (D-50, `dossier_actions.py`): 4,023 of Breeze's 4,354 action names drawn as line glyphs, some with a mark in the corner (add, remove, edit...). The rest are names only applications Photon doesn't ship ask for (Gnumeric, LabPlot, Umbrello, KStars...); those stay Breeze's. `actions-names.txt` is Breeze's list | `/usr/share/icons/Photon/{actions,animations,emotes}/` |
| Outside apps (76 marks, 194 icon names: Steam, Discord, Spotify, OBS, browsers, editors, JetBrains IDEs...): each app's own mark in its brand colour on the Nightgrid tile (Roben, 2026-12-02: keep their colour and identity). Marks from Simple Icons (CC0, trademarks of their owners) in `brand-icons.json`, written by `make-brand-icons.py` | `/usr/share/icons/Photon/apps/` |
| Photon's own application icons (`org.photon.*`) for any other icon theme | `/usr/share/icons/hicolor/scalable/apps/` |
| Sound theme `Photon` (D-35): 78 sounds synthesised in `sounds.py`, every name of the freedesktop theme and the specification Plasma uses (the speaker test included) from machine voices (relay thunks, switch ticks, drive seeks, muted sine knocks, low thuds, noise; dark and dry, no square waves); inherits `ocean` only as a safety net. Default through `[Sounds] Theme` in `/etc/xdg/kdeglobals` | `/usr/share/sounds/Photon/` |
| Sound theme `Photon Dossier` (D-50): the alerts redone as a record being kept (a dot-matrix print head, a rubber stamp, paper feed); everything else, the login signature too, from `Photon`. Chosen in System Settings, Notifications | `/usr/share/sounds/Photon-Dossier/` |
| Three more folder finishes (red tab, outline, light) as icon themes that inherit `Photon`; chosen in System Settings, Colours & Themes, Icons | `/usr/share/icons/Photon-{RedTab,Outline,Light}/` |
| Konsole colour schemes and the default profile | `/usr/share/konsole/Photon*.colorscheme`, `Photon.profile` |
| Wallpapers, 3840x2160: grid, a soft grey lift, grey corner brackets, the name in grey | `/usr/share/wallpapers/Photon*/` |
| Wallpaper type `Photon Grid` (D-36, `grid_wallpaper.py`): that picture with glow pulses along the grid lines and a band of light over the name. Rests behind maximised and fullscreen windows, on battery, and with animations off. Default for new users | `/usr/share/plasma/wallpapers/org.photon.grid/` |
| Login sound at desktop start (`photon-login-sound on|off`) | `/usr/bin/photon-login-sound`, `/etc/xdg/autostart/photon-login-sound.desktop` |
| Application launcher `Photon Launcher` (D-42, `launcher/org.photon.launcher`): search, pinned and recent apps, every app by category, Game Mode and the session. On the default panel in Kickoff's place; colours from the active Look's `Look.qml` (D-46, read again each time it opens), else `tokens.js`, written from `tokens.json` | `/usr/share/plasma/plasmoids/org.photon.launcher/` |
| Look-and-feel package with the splash screen | `/usr/share/plasma/look-and-feel/org.photon.nightgrid.desktop/` |
| System defaults | `/etc/xdg/kdeglobals`, `kwinrc`, `plasmarc`, `kscreenlockerrc`, `konsolerc`, `ksplashrc` |
| Login screen wallpaper | `/usr/lib/plasmalogin/plasmalogin.conf.d/50-photon-theme.conf` |
| Boot menu options and wallpaper, applied to `limine.conf` by `photon-limine-theme` | `/usr/share/photon/theme/limine.conf`, `boot-wallpaper.png` |
| Boot splash (Plymouth, script theme): the name, a hairline, six segments that fill, as in the session splash | `/usr/share/plymouth/themes/photon/` |
| Mouse pointers in the macOS manner, drawn for Photon: black with a white edge. Every shape a toolkit asks for (D-50: busy and progress as the dossier ring of ticks, forbidden, grab, crosshair, help, copy, link, column and row resize, zoom, pencil...); Breeze is inherited only as a safety net | `/usr/share/icons/Photon-cursors/`, `/etc/xdg/kcminputrc` |
| The tokens, for tests and other packages | `/usr/share/photon/theme/` |

`nightgrid_svg.py` holds the shapes (frames, title bar buttons, icon glyphs). To add an icon, add a glyph path to `GLYPHS` and a line to `APPS` or `FOLDERS`.

Controls inside applications (buttons, inputs, tabs, scroll bars) come from the Kvantum theme `Photon`.

GTK applications use Breeze's GTK theme with the colours of the active colour scheme (`breeze-gtk` and `kde-gtk-config`, both in `photon-desktop`): right colours, Breeze shapes.

## Boot splash

```sh
photon-boot-splash status
sudo photon-boot-splash on     # new installs have it on (installer: SPLASH=yes)
sudo photon-boot-splash off
```

`on` selects the theme, adds the `plymouth` hook to the initramfs through `/etc/mkinitcpio.conf.d/20-photon-splash.conf`, adds `splash` to `/etc/kernel/cmdline` and rebuilds the initramfs and boot entries. Systems installed before this existed stay as they are until `on` is run. Esc during boot shows the messages.

## Updating from Nightgrid

```sh
./extract-tokens.py ~/src/Nightgrid v1.28.0   # rewrites tokens.json
./generate.py /tmp/theme-preview               # optional: look at the result
```

Commit `tokens.json`. The next package build carries the new palette to every system through the update channel.

## Not done yet

A GTK theme with the cut corners, and the Plasma style's smaller parts (task buttons, sliders, scroll bars in Plasma's own popups).
