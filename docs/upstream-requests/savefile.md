# Savefile (repo `Cnema`): capture and clipping on Wayland

Status: handed to Roben on 2026-11-29 as a prompt for the app repo. The distro side waits for the release that contains it.

## Why

On Linux, Savefile captures the screen with ffmpeg `x11grab` and registers its clip hotkey with `XGrabKey`. Photon Orchestrator runs Plasma on Wayland and a gamescope session for Game Mode. There, `x11grab` records a black frame or only XWayland windows, and `XGrabKey` never fires while a native Wayland window or a game has focus. So clipping, the core of the app, does not work.

Read from `Cnema` at v0.53.0: `Services/CaptureProbe.cs` (`RequiredInput` returns `x11grab` on Linux; `ListDevicesAsync` has the Linux branch), `Services/ClipService.cs` (one ffmpeg process writing rolling 2-second MPEG-TS segments; Linux branch near line 329), `Services/GlobalHotkey.cs` (`RegisterX11`), `Services/SingleInstance.cs`, `Services/UpdateService.cs`, `Program.cs`.

## Prompt for the Savefile repo

```text
Make clipping and recording work on Linux under Wayland (KDE Plasma 6) and inside a
gamescope session (Steam Game Mode). Keep X11, Windows and macOS behaviour unchanged.

Background
- Today Linux capture is ffmpeg x11grab (CaptureProbe.RequiredInput, the Linux branch in
  ClipService) and the clip hotkey is XGrabKey (GlobalHotkey.RegisterX11). On Wayland,
  x11grab gives a black frame or only XWayland windows, and XGrabKey does not fire while a
  Wayland window or a game has focus. Under gamescope there is no desktop portal UI at all.
- The target system is an Arch-based distro that ships Savefile as a pacman package. It can
  add gpu-screen-recorder as a package dependency, so you may rely on that binary being on
  PATH there. Elsewhere it may be missing, and Savefile must say so clearly.

1. Capture backend for Wayland and gamescope
- Add a Linux capture backend that drives gpu-screen-recorder as a child process, and pick
  it automatically when the session is Wayland (XDG_SESSION_TYPE=wayland or WAYLAND_DISPLAY
  set) or gamescope (GAMESCOPE_WAYLAND_DISPLAY set, or XDG_CURRENT_DESKTOP=gamescope).
  Keep x11grab for real X11 sessions. Add a setting to force either backend.
- Read `gpu-screen-recorder --help` (and its README) for the installed version before
  writing the command line; do not trust flag names from memory. What is needed:
  * replay-buffer mode with a configurable length, saved on a signal, for "save the last
    N seconds";
  * normal recording to a file for sessions, stopped cleanly on a signal;
  * capture source: the desktop portal on Plasma (reuse the restore token so the picker
    appears once, not on every start), and direct monitor capture under gamescope, where no
    portal dialog can be shown;
  * audio: game/desktop audio and the microphone as separate tracks, matching the existing
    "separate game and mic tracks" setting;
  * frame rate, quality and codec mapped from the existing settings, hardware encoding on
    NVIDIA, AMD and Intel.
- ClipService today owns a rolling buffer of 2-second MPEG-TS segments and builds clips,
  sessions, bookmarks and crash recovery on top of it. Put the backend behind an interface
  so those features keep one code path where possible. If gpu-screen-recorder's replay mode
  cannot feed the segment model, map the features instead: Save clip = save replay,
  Session = start/stop a recording, Bookmark = remember offsets and write them as chapters
  when the session file is finalized. Say in the PR which features differ on this backend.
- Webcam overlay: keep it if the backend can do it; otherwise disable the option on this
  backend with a one-line explanation in Settings.
- CaptureProbe: report which backend is in use and why, and list audio devices from
  PipeWire/PulseAudio as now. If gpu-screen-recorder is missing on Wayland, show an
  actionable message (package name: gpu-screen-recorder) instead of starting x11grab.

2. Hotkeys that work on Wayland
- Add command-line actions that are forwarded to the running instance through
  SingleInstance and then exit: --save-clip, --bookmark, --toggle-session, --toggle-clipping.
  They must work when Savefile runs in the tray with no window. With no instance running,
  exit non-zero with a short message.
- On Wayland, also try the org.freedesktop.portal.GlobalShortcuts portal for the existing
  hotkey setting. If it is unavailable, Settings should say that the shortcut is set in the
  system's keyboard settings and show the commands above.
- Keep XGrabKey for X11.

3. Packaged installs
- If the file /usr/share/savefile/packaged exists, or SAVEFILE_PACKAGED=1 is set: hide the
  in-app updater, never download or replace the app's own files, and show "Updates are
  handled by your system" in Settings → Updates. Autostart must point at the launcher on
  PATH (`savefile --background`), not at a path inside the install folder.

4. Linux release hygiene
- Ship in the Linux tarball: a savefile.desktop (Name=Savefile, Exec=savefile %U,
  Icon=savefile), a scalable icon, and an AppStream metainfo.xml with the app id.
- The Linux binary may stay Cnema for updater compatibility, but add a `savefile` launcher
  name next to it.

Tests and verification
- Unit-test backend selection (env → backend) and command-line construction for each
  backend and setting combination, without launching the recorder.
- Extend --selftest-capture so it runs on Linux: start the chosen backend, save a 5-second
  clip, check with ffprobe that the file has a video stream of the expected size and
  non-black frames, and the expected audio tracks.
- State in the PR what you ran on real sessions: Plasma Wayland on NVIDIA and on AMD/Intel
  if available, an X11 session, and a gamescope session. If something could not be tested,
  say so; do not claim it works.

Constraints
- No new always-running helper and no root. Nothing is downloaded at runtime.
- Keep the README's privacy promises: nothing leaves the computer.
- Update the README (Linux requirements) and CHANGELOG.
```

## What the distro does once this ships

- `savefile-bin` depends on `gpu-screen-recorder` and creates `/usr/share/savefile/packaged`.
- A default KDE global shortcut runs `savefile --save-clip`. In Game Mode the same command is bound to a controller chord through Steam Input, to be designed at M7.
- The interim plan in D-16 (the distro running its own replay buffer and dropping files into the library) is no longer needed if this lands before M5.

## Not verified

`gpu-screen-recorder` was not run in this environment. Its flags, its behaviour under gamescope and on NVIDIA, and whether its replay buffer can feed Savefile's segment model are for the app-side work to establish. The prompt asks for that explicitly.
