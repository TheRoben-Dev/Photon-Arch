# Scanline: built into the OS (batch 2)

Status: written 2026-11-30, batch 2 of the app integration. `scanline launch <game-id|path>`, `library`, `folders add` and `steam add --app` exist, and the distro already uses them (KRunner, Dolphin "Add to Scanline library", Steam entry). `launch <path>` only works for files already in the library. To hand to Roben for the Scanline repo.

**Shipped in Scanline 0.14.0** (2026-11-30). Packaged as `scanline-bin` 0.14.0 with the release's own launcher, desktop entry and file types (`/usr/share/mime/packages/scanline.xml`). Game files open in Scanline on double-click, except `.iso` (also used for Linux and Windows discs), which stays under "Open with".

## What the distro does once this ships

- Double-clicking a ROM or disc image in Dolphin plays it in Scanline (Scanline becomes the default handler for those types).
- The KRunner runner reads `scanline library --json`.

## Prompt for the Scanline repo

```text
Let a desktop open game files with Scanline on Linux. Keep Windows unchanged.

Before you start, read src/EdenDeck.Cli/Program.cs (launch, library, FindGame), how each backend
recognises its files, and how the library scan identifies titles. Name the files you changed.

1. Launch any file
- `scanline launch <path>` works for a file that is not in the library: detect the system from the
  file (extension and header, as the scan does), pick the backend, apply that system's default
  settings, and start it. Offer (in the app, not the CLI) to add its folder to the library
  afterwards. A file no backend handles exits non-zero with a one-line message naming the file.
- `scanline-app <path>` (the desktop launcher) does the same through the controller UI when the
  user should see it: missing emulator, missing keys or firmware (Scanline still never downloads
  keys, firmware or games).

2. Desktop file and MIME types
- Ship in the release: a desktop entry with Exec=scanline-app %f and a MimeType list for the
  formats the backends support (GB/GBC/GBA, NDS, PS1/PS2 disc images and CHD, Switch NSP/XCI,
  PS3 and Xbox where the backend opens a single file), plus a shared-mime-info XML for the ones
  freedesktop does not define (for example .nsp, .xci, .chd), using application/x-<name> types.

3. `scanline library --json`: [{ "id", "title", "system", "path", "updates": n, "dlc": n,
   "lastPlayed": iso|null }]. No UI, no network.

Tests: unit tests for system detection on sample headers, JSON shape; manual double-click from
Dolphin on Plasma 6 for each backend you can test. Say what you ran. Update README and CHANGELOG.
```
