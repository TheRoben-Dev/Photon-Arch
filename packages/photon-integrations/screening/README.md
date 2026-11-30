# Screening, the system screenshot app

Screening (TheRoben-Dev/Screening, Roben's app) is Photon's screenshot tool.
Its contract is the Screening repo's `docs/INTEGRATION.md`.

- Package: `screening`, built into `[photon]` from Screening's own PKGBUILD
  (`packages/aur-vendored/screening/`). `photon-desktop` depends on it and on
  `tesseract` (with `tesseract-data-eng`) for Capture Text.
- Screening installs its own shortcuts (Print selection, Shift+Print screen,
  Meta+Print window, Ctrl+Print clipboard only, Meta+Shift+T text), its D-Bus
  service `io.github.theroben.Screening`, autostart in the tray, and the
  packaged marker that turns its updater off. Photon adds nothing to those.
- System defaults (`/etc/xdg/screening/screening.conf`): none. Screening's own
  defaults apply (screenshots in ~/Pictures/Screenshots, editor after capture).
- Spectacle: comes with `plasma-meta`. Until it is no longer installed,
  `spectacle-off.kglobalshortcutsrc` (installed as `/etc/xdg/kglobalshortcutsrc`)
  unbinds its keys so Print goes to Screening.
- CI (`ci/vm/integrations.sh`): the package and its files are installed,
  `screening --version` works, the D-Bus service activates and answers
  `Version` and `Backend`, and which component holds Print is logged.
