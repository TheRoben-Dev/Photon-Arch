---
title: Gaming, Idle Node and sleep
eyebrow: Apps and play
summary: Steam's console mode from the desktop and back without passwords, and a computer that rests but stays reachable.
page: kcm_photon_gaming
code: PG-09
---

# Gaming, Idle Node and sleep

## Game Mode

Game Mode is Steam's full-screen interface, the one from the Steam Deck, as its own session. Open **Game Mode** from the launcher; the desktop closes (and your open apps with it) and Steam takes the screen. No password either way.

**Back to the desktop:** Steam's power menu → **Switch to Desktop**, or **Ctrl+Alt+Backspace**, which also works on Steam's sign-in screen.

On **Control Center → Gaming → Game Mode**:

| Setting | What it does |
|---|---|
| Start in Game Mode | Every start goes straight to Game Mode |
| HDR | Auto follows the desktop's HDR setting |
| Resolution | Auto uses 1080p on 4K screens with the NVIDIA driver, for frame rate and a clean picture |
| Decky Loader | Plugins in the quick access menu (…). On by default; restart Steam after switching |

```sh
photon-gamemode status
photon-gamemode boot game        # start in Game Mode; boot desktop undoes it
photon-gamemode decky off
```

## Games and Proton

- **GE-Proton** is installed system-wide. Pick it under a game's *Properties → Compatibility*; Steam never has to download it.
- **MangoHud** and **GameMode** are installed: `mangohud %command%` or `gamemoderun %command%` as launch options, or Steam's performance menu in Game Mode.
- **Windows programs:** double-click a `.exe` in Dolphin and choose how to run it.
- **Controllers:** Xbox pads over Bluetooth and USB work out of the box.

## Idle Node

Idle Node is a standby that stays reachable: the desktop or Game Mode is frozen in place, the screen goes off, and SSH, Tailscale and the network keep running. Any key, mouse movement or controller button brings everything back as it was.

**Control Center → Power → Idle Node → Enter**, or `photon-idle on`. It can also start by itself after a set idle time, and never while a game, a download, an update, sound or an SSH login is running; the page shows what is holding it back.

> [!TIP]
> On a desktop processor Idle Node saves only a few watts, because the CPU's floor stays the same. For real savings, use **sleep** and wake the computer over the network.

## Sleep and Wake-on-LAN

**Sleep now** suspends fully. With **Wake from the network** on (the default for wired connections), another device (Nightgrid, a phone app, your router) wakes the computer with a magic packet to the address shown on the page.

```sh
photon-idle sleep
photon-idle status               # wired cards and whether they can wake it
sudo photon-idle on              # over SSH: enter Idle Node; off leaves it
```
