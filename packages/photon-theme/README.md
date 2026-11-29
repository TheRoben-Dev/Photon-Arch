# photon-theme

The Nightgrid look for Plasma, generated from Nightgrid's design tokens (D-09). Milestone M4.

| File | What |
|---|---|
| `tokens.json` | Colours of Nightgrid's built-in themes, fonts and chamfer sizes. Written by `extract-tokens.py`, never edited by hand |
| `extract-tokens.py` | Reads a Nightgrid checkout (read-only) and writes `tokens.json` |
| `generate.py` | Builds every theme file from `tokens.json`. Runs in the package build; nothing it writes is committed |
| `Rajdhani-*.ttf`, `Rajdhani-OFL.txt` | The display font, from [google/fonts](https://github.com/google/fonts/tree/main/ofl/rajdhani), OFL 1.1 |

## What is generated

| Target | Path |
|---|---|
| KDE colour schemes (Nightgrid, Ice, Bloodline) | `/usr/share/color-schemes/Photon*.colors` |
| Konsole colour schemes and the default profile | `/usr/share/konsole/Photon*.colorscheme`, `Photon.profile` |
| Grid wallpapers, 3840x2160 | `/usr/share/wallpapers/Photon*/` |
| Look-and-feel package | `/usr/share/plasma/look-and-feel/org.photon.nightgrid.desktop/` |
| System defaults | `/etc/xdg/kdeglobals`, `/etc/xdg/konsolerc`, `/etc/xdg/ksplashrc` |
| Boot menu options and wallpaper, applied to `limine.conf` by `photon-limine-theme` | `/usr/share/photon/theme/limine.conf`, `boot-wallpaper.png` |
| The tokens, for tests and other packages | `/usr/share/photon/theme/` |

Widgets keep the Breeze style with Nightgrid colours; GTK apps follow through Plasma's own GTK colour sync. Splash and lock screen fall back to Breeze, tinted by the colour scheme.

## Updating from Nightgrid

```sh
./extract-tokens.py ~/src/Nightgrid v1.28.0   # rewrites tokens.json
./generate.py /tmp/theme-preview               # optional: look at the result
```

Commit `tokens.json`. The next package build carries the new palette to every system through the update channel.

## Not done yet

Aurorae window decoration with chamfered corners, Plymouth, and the login screen background.
