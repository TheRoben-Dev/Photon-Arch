# photon-theme

The Nightgrid look for Plasma, generated from Nightgrid's design tokens (D-09). Milestone M4.

| File | What |
|---|---|
| `tokens.json` | Colours of Nightgrid's built-in themes, fonts and chamfer sizes. Written by `extract-tokens.py`, never edited by hand |
| `extract-tokens.py` | Reads a Nightgrid checkout (read-only) and writes `tokens.json` |
| `generate.py` | Builds every theme file from `tokens.json`. Runs in the package build; nothing it writes is committed |
| `Rajdhani-*.ttf`, `Rajdhani-OFL.txt` | The display font, from [google/fonts](https://github.com/google/fonts/tree/main/ofl/rajdhani), OFL 1.1 |

## The look

Nightgrid's own accent is yellow. On the desktop **cyan leads and magenta and red come second** (Roben, 2026-11-30); yellow stays out of the chrome. The shapes are Nightgrid's: hairline boxes with the top left and bottom right corners cut, a cyan bracket on the first cut and a magenta tick on the second, uppercase Rajdhani labels, the dot grid behind everything.

## What is generated

| Target | Path |
|---|---|
| KDE colour schemes (Nightgrid, Ice, Bloodline) | `/usr/share/color-schemes/Photon*.colors` |
| Window decoration (Aurorae): cut corner, cyan lead line, line glyph buttons | `/usr/share/aurorae/themes/Photon/` |
| Plasma style: panel, popups, tooltips as Nightgrid panels | `/usr/share/plasma/desktoptheme/Photon/` |
| Icon theme: folders and the main applications redrawn, the rest from Breeze | `/usr/share/icons/Photon/` |
| Konsole colour schemes and the default profile | `/usr/share/konsole/Photon*.colorscheme`, `Photon.profile` |
| Wallpapers, 3840x2160: grid, glow, corner brackets | `/usr/share/wallpapers/Photon*/` |
| Look-and-feel package with the splash screen | `/usr/share/plasma/look-and-feel/org.photon.nightgrid.desktop/` |
| System defaults | `/etc/xdg/kdeglobals`, `kwinrc`, `plasmarc`, `kscreenlockerrc`, `konsolerc`, `ksplashrc` |
| Login screen wallpaper | `/usr/lib/plasmalogin/plasmalogin.conf.d/50-photon-theme.conf` |
| Boot menu options and wallpaper, applied to `limine.conf` by `photon-limine-theme` | `/usr/share/photon/theme/limine.conf`, `boot-wallpaper.png` |
| The tokens, for tests and other packages | `/usr/share/photon/theme/` |

`nightgrid_svg.py` holds the shapes (frames, title bar buttons, icon glyphs). To add an icon, add a glyph path to `GLYPHS` and a line to `APPS` or `FOLDERS`.

Controls inside applications (buttons, inputs, tabs, scroll bars) are still Breeze with Nightgrid colours. Cutting their corners needs a Kvantum theme: second pass (D-09).

## Updating from Nightgrid

```sh
./extract-tokens.py ~/src/Nightgrid v1.28.0   # rewrites tokens.json
./generate.py /tmp/theme-preview               # optional: look at the result
```

Commit `tokens.json`. The next package build carries the new palette to every system through the update channel.

## Not done yet

Kvantum widget style, GTK applications beyond colours, cursor theme, Plymouth, sounds, and the Plasma style's smaller parts (task buttons, sliders, scroll bars in Plasma's own popups).
