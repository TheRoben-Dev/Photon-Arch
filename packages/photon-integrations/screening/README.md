# Screening as the system screenshot app (staged, not installed yet)

TODO(screening): Screening (TheRoben-Dev/Screening) becomes Photon's screenshot
app once its Arch package `screening` is published. Until then these files are
kept here and **not installed**, and Spectacle stays, so Photon is never without
a screenshot tool. Contract: Roben's prompt and addendum of 2026-11-30; full spec
in the Screening repo's `docs/INTEGRATION.md`.

What Screening brings itself (per the addendum): capture through KWin's
`org.kde.KWin.ScreenShot2` (allowed by `X-KDE-DBUS-Restricted-Interfaces` in its
desktop file; the binary stays at `/usr/bin/screening`), with the portal and X11
as fallbacks; its own kglobalaccel defaults (Print region, Shift+Print full
screen, Meta+Print window, Ctrl+Print clipboard only); the packaged marker
`/usr/share/screening/packaged`, which turns its updater off.

When the package is out (one commit):
1. `photon-desktop`: add `'screening'` to depends (marked TODO there).
2. Spectacle must not be installed, since it also claims Print. It comes with
   `plasma-meta`; the distro thread checks whether `plasma-meta` requires it and,
   if so, replaces `plasma-meta` with the explicit list without Spectacle.
   `kglobalshortcutsrc` here (Spectacle's keys unbound) is the fallback if
   Spectacle cannot be dropped.
3. Fill in `screening.conf` from Screening's spec and install it to
   `/etc/xdg/screening/screening.conf`, or drop it.
4. CI: `screening` activates on D-Bus (`io.github.theroben.Screening`), its
   `Version` property answers, and Print belongs to Screening in kglobalaccel.

Already in place, needed either way: `xdg-desktop-portal` and
`xdg-desktop-portal-kde` are explicit dependencies of `photon-desktop` (the
portal is Screening's first fallback), and `tesseract-data-eng` is installed,
so `--text` (OCR) works.
