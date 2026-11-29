# Lightcone: distro integration

Status: handed to Roben on 2026-11-29 as a prompt for the app repo. The distro side waits for the release that contains it.

## Why

Photon Orchestrator ships Lightcone as the pacman package `lightcone-bin` (tree in `/opt/lightcone`, launcher `/usr/bin/lightcone`) and wants it to be the default player for video and audio files. Read from `main` at 0.12 (test builds), four things stand in the way:

1. There is no way to hand Lightcone a file or URL on the command line (`--open=` only opens a settings screen), so it cannot be registered as a file handler.
2. The in-app updater assumes it owns the install folder. Under pacman that folder is root-owned and updates come from the distro repo.
3. The hwdec policy asks for VA-API first, and the bundled libmpv (`tools/libmpv/build.sh`, automatic features off) shows no NVDEC or CUDA option. On an NVIDIA desktop that likely means CPU decoding.
4. The release tarball has no desktop entry, icon or AppStream metadata as files. `install.sh` writes a desktop entry itself, which a package cannot reuse.

## Prompt for the Lightcone repo

```text
Make the native Linux app integrate cleanly when it is installed as a system package
(pacman, files in /opt/lightcone, launcher at /usr/bin/lightcone). Keep the behaviour of
the tarball + install.sh install, Windows, the server and the TV clients unchanged.

Before you start, read how the app parses its command line, how a second launch finds a
running instance (if it does), how the updater decides where and whether to update, the
hwdec policy in Lightcone.Playback, and tools/libmpv/build.sh. Name the files you changed
in the PR.

1. Open a file or URL from the command line
- `lightcone <path-or-URL> [more...]` and `Lightcone.x86_64 <path-or-URL> [more...]` start
  playback of the given items directly, skipping the library. Several arguments form a
  queue in the order given. Accept local paths (relative and absolute), file:// URIs
  (percent-decoded) and http(s):// URLs. A directory argument plays its media files in
  natural sort order.
- Both video and audio files must work. Audio plays with the music player UI.
- Single instance: if Lightcone is already running, forward the items to it, bring its
  window to the front, and exit 0. Add `--enqueue` to append to the current queue instead
  of replacing it. If no instance is running, start one.
- When playback started this way ends or the user backs out, land on the normal home
  screen rather than quitting, unless `--quit-on-end` was given.
- A file that does not exist or cannot be played shows the normal in-app error and, when
  the app was started only for that file, exits non-zero after the message is dismissed.
- Controller/desktop mode selection stays automatic. Starting with a file must not force
  desktop mode inside a gamescope session.
- Opening an external file must not add it to the library or to watch history sync with
  Jellyfin/Plex. Local resume position for external files is fine.
- Document the arguments in `lightcone --help` and the README.

2. Packaged installs
- If the file /usr/share/lightcone/packaged exists, or LIGHTCONE_PACKAGED=1 is set: hide
  the in-app updater and its rollback UI, never download or replace the app's own files,
  never write inside the install directory, and show "Updates are handled by your system"
  where the update controls were. Update checks over the network are skipped entirely.
- Everything the app writes (config, cache, libmpv caches, logs, thumbnails) must live
  under the XDG directories. Check that a read-only install directory produces no errors
  in the log.
- `lightcone steam-add` must write the path the app was actually launched from (so
  /opt/lightcone/... or /usr/bin/lightcone for a packaged install, never
  ~/Applications/Lightcone), must be safe to run twice without creating a duplicate
  shortcut, and must exit 0 with a short message when Steam has no user config yet.

3. Hardware decoding on NVIDIA
- Today the hwdec policy tries VA-API first and the bundled libmpv appears to have no
  NVDEC. Confirm that by reading tools/libmpv/build.sh and by running a build with
  `--bench` or mpv's log on an NVIDIA machine if one is available.
- Make the policy vendor-aware: on the NVIDIA proprietary/open driver try nvdec (then
  vulkan video if the build has it) before VA-API; on AMD and Intel keep VA-API first.
  Always fall back to software decoding without a visible error. Log the decoder that was
  chosen once per playback, and show it in the existing stats/debug overlay.
- Enable NVDEC in the bundled libmpv/FFmpeg build (nv-codec-headers is MIT and needed at
  build time only, so the LGPL status of the bundle does not change). Update
  tools/libmpv/NOTICE.txt. If this cannot be done while keeping the build LGPL, say so in
  the PR and do the next point only.
- Treat LIGHTCONE_LIBMPV=<path> as a supported option: when it points at a system libmpv
  (for example /usr/lib/libmpv.so.2), check the client API version at load, log which
  library was loaded, and fall back to the bundled one with a clear log line if loading or
  the version check fails. Document it in the README.
- The frame path is mpv's render API into a Godot texture on an EGL context. Check that
  hardware-decoded frames do not take a CPU copy on that path where a zero-copy interop
  exists, and state in the PR which hwdec modes are copy and which are not.

4. Linux release hygiene
- Ship these as files in Lightcone-linux-x86_64.tar.gz, and have install.sh use them
  instead of generating its own:
  * a desktop entry with a reverse-DNS id (use the app id the project already uses) with
    Name=Lightcone, Exec=lightcone %U, Icon set to the same id, Categories=AudioVideo;
    Player;Video;Audio;, and a MimeType list covering the common video and audio types the
    bundled libmpv can play (video/mp4, video/x-matroska, video/webm, video/quicktime,
    video/x-msvideo, video/mpeg, video/mp2t, audio/mpeg, audio/flac, audio/ogg, audio/opus,
    audio/x-wav, audio/mp4, audio/aac, audio/x-m4a, plus the x-scheme-handler entries only
    if you decide to handle them);
  * a scalable SVG icon and a 256px PNG;
  * an AppStream metainfo.xml (id matching the desktop file, summary, description,
    screenshots, releases, content rating, launchable) that passes
    `appstreamcli validate`.
- Stable releases stay tagged v<version> with SHA256SUMS next to the tarball. Keep server
  and TV releases on their own tag prefixes so a packager can filter on `v*`.

Tests and verification
- Unit-test argument parsing (paths, file:// with spaces and non-ASCII, URLs, several
  items, --enqueue), the packaged-install detection, and the hwdec order per GPU vendor,
  without starting playback.
- Add a headless self-test that starts the app with a short generated test file
  (ffmpeg lavfi), waits for the first rendered frame, and exits 0, so CI covers the
  open-a-file path.
- State in the PR what you ran on real sessions: Plasma Wayland on AMD/Intel and on
  NVIDIA if available, and a gamescope session. If something could not be tested, say so;
  do not claim it works.

Constraints
- No new background service and no root. Nothing is downloaded at runtime in a packaged
  install.
- Do not change how the server or TV clients are built or released.
- Update the README (Linux section) and the changelog.
```

## What the distro does once this ships

- `lightcone-bin` installs the shipped desktop entry, icon and metainfo, and creates `/usr/share/lightcone/packaged`.
- `photon-desktop` sets Lightcone as the default handler for video and audio MIME types through `/etc/xdg/mimeapps.list`. Until then a stock player stays the default (D-16).
- The first-login migration runs `lightcone steam-add`.
- If NVDEC lands in the bundled libmpv, the launcher sets nothing. If not, the launcher sets `LIGHTCONE_LIBMPV=/usr/lib/libmpv.so.2` when `photon-nvidia` is installed, and the package gains `mpv` as an optional dependency. Tested at M8 with `Lightcone --bench`.

## Not verified

Lightcone was read, not run. The missing NVDEC is inferred from `tools/libmpv/build.sh` and the hwdec policy, not measured on NVIDIA hardware. Whether a single-instance mechanism already exists was not established; the prompt asks the app-side session to check first.
