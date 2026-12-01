# photon-idle

Two ways to leave the computer "on" for little power (decision D-34).

## Idle Node

`photon-idle on`. The computer stays awake and reachable; what is on the screen is frozen in place and the screen is switched off.

| Step | How |
|---|---|
| Screen off | Switches to an empty console (12), which takes the display from the compositor the way Ctrl+Alt+F-keys do, and blanks it |
| Desktop or Game Mode stops using the CPU and GPU | `systemctl freeze` on each graphical session's scope and its user's service manager. Nothing is closed |
| CPU | `power-saver` profile (power-profiles-daemon); the earlier profile comes back afterwards |
| AirPlay | The receivers (`photon-airplay`) are stopped before the freeze and started again afterwards, so that phones do not offer a target that cannot answer |
| Left running | Every system service: sshd, NetworkManager, firewalld, Bluetooth, Tailscale if installed. SSH logins are not frozen |

It ends at the first key press, mouse button, controller button, sustained mouse movement or newly connected input device (`photon-idle-watch` reads `/dev/input` as root), with `photon-idle off`, and if the service crashes. Leaving thaws the session and switches back; nothing has to start again, so it takes about as long as a console switch.

While frozen, programs in the session do not run at all: downloads pause, an online game loses its connection, timers in the session do not fire. Programs started over SSH are not affected.

No password is needed at the computer itself (polkit, like suspend). Over SSH: `sudo photon-idle on`.

The session is not locked by Idle Node. If the desktop's own screen locking was on before, it stays as it was.

## By itself

Off by default. `photon-idle auto on` makes Idle Node start on its own (decision D-37) when both are true:

- no key, mouse or controller button has been used for the set time (`photon-idle auto set minutes 30`), and
- for the last minute nothing was running that Idle Node would interrupt.

| Holds it back | Setting | How it is noticed |
|---|---|---|
| Sound is playing (film, music, a call) | `audio on` (default) | A sound card is being played to (ALSA) |
| A game is running | `games on` (default) | A program started by Steam, or anything under Wine |
| A download or upload | `network on` (default), `network_kbps 250` | Traffic above that rate, all interfaces together |
| The processor or a drive is busy (a build, an encode, a file copy) | `busy on` (default) | Over 25 % of all cores, or over 10 MB/s |
| Someone is logged in over SSH | `ssh off` (default: does not hold it back; SSH logins keep running in Idle Node) | logind |
| A package update; a program that asked the system to stay awake | always | pacman's lock; logind inhibitors |

`photon-idle auto set schedule on`, `from 23:00`, `to 07:00` limits it to those hours. `photon-idle auto` shows the settings and what is holding it back right now; `--json` is for the settings page. The service (`photon-idle-auto.service`) only exists while this is on. It reads `/dev/input` to know that the computer was used, like the watcher above; it does not record what was typed.

Not noticed: sound going to Bluetooth or AirPlay speakers only (no sound card involved), and a game started outside Steam and Wine. For those, the processor and network rules are the safety net.

## Sleep with Wake-on-LAN

`photon-idle sleep` suspends. Wake-on-LAN (magic packet) is on for every wired network through a NetworkManager default (`/usr/lib/NetworkManager/conf.d/50-photon-wol.conf`); `photon-idle wol off` turns it off. `photon-idle status` shows each wired interface with its MAC address and whether its wake-up is armed. The firmware must allow it too (often "Wake on PCI-E/PME" on, "ErP" off).

With the NVIDIA driver, `photon-nvidia` sets up what suspend needs (the `nvidia-suspend`, `nvidia-resume` services and preserved video memory).

## Measuring

`sudo photon-idle measure 30` prints the average CPU package power (RAPL) and graphics card power (`nvidia-smi`) over 30 seconds. Run it over SSH once on the desktop and once in Idle Node. The whole computer needs a meter at the wall.

## Diagnosing

`sudo photon-idle diagnose 10` shows why the processor draws what it draws: whether Idle Node is on and the session frozen, the processor's driver, governor, energy preference and profile, the share of time in each sleep state, the busiest programs and the most frequent interrupts over those seconds.

Measured on Roben's PC (Ryzen 7 7700X, RTX 4070 Super), 2026-12-01: Idle Node 22.0 W processor package and 4.5 W graphics card; idle desktop 23.9 W and 4.3 W. The package figure is that platform's floor, so on such a PC Idle Node saves the screen and whatever the session would otherwise be doing, not much of the computer's own idle draw. Sleep is the low-power state.

## Not verified

On real hardware: Roben's first run (2026-12-01) entered and left Idle Node, "all restored near instantly". Still open as of then: that blanking the console switches the monitor off with the NVIDIA driver, that the picture returns cleanly from the console switch (Game Mode at 4K on NVIDIA has a known picture bug, D-28), wake-up from sleep by magic packet on the RTL8125, and the power figures. The install test checks the freeze, the console switch and the return on a VM.
