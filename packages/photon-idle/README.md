# photon-idle

Two ways to leave the computer "on" for little power (decision D-34).

## Idle Node

`photon-idle on`. The computer stays awake and reachable; what is on the screen is frozen in place and the screen is switched off.

| Step | How |
|---|---|
| Screen off | Switches to an empty console (12), which takes the display from the compositor the way Ctrl+Alt+F-keys do, and blanks it |
| Desktop or Game Mode stops using the CPU and GPU | `systemctl freeze` on each graphical session's scope and its user's service manager. Nothing is closed |
| CPU | `power-saver` profile (power-profiles-daemon); the earlier profile comes back afterwards |
| Left running | Every system service: sshd, NetworkManager, firewalld, Bluetooth, Tailscale if installed. SSH logins are not frozen |

It ends at the first key press, mouse button, controller button, sustained mouse movement or newly connected input device (`photon-idle-watch` reads `/dev/input` as root), with `photon-idle off`, and if the service crashes. Leaving thaws the session and switches back; nothing has to start again, so it takes about as long as a console switch.

While frozen, programs in the session do not run at all: downloads pause, an online game loses its connection, timers in the session do not fire. Programs started over SSH are not affected.

No password is needed at the computer itself (polkit, like suspend). Over SSH: `sudo photon-idle on`.

The session is not locked by Idle Node. If the desktop's own screen locking was on before, it stays as it was.

## Sleep with Wake-on-LAN

`photon-idle sleep` suspends. Wake-on-LAN (magic packet) is on for every wired network through a NetworkManager default (`/usr/lib/NetworkManager/conf.d/50-photon-wol.conf`); `photon-idle wol off` turns it off. `photon-idle status` shows each wired interface with its MAC address and whether its wake-up is armed. The firmware must allow it too (often "Wake on PCI-E/PME" on, "ErP" off).

With the NVIDIA driver, `photon-nvidia` sets up what suspend needs (the `nvidia-suspend`, `nvidia-resume` services and preserved video memory).

## Measuring

`sudo photon-idle measure 30` prints the average CPU package power (RAPL) and graphics card power (`nvidia-smi`) over 30 seconds. Run it over SSH once on the desktop and once in Idle Node. The whole computer needs a meter at the wall.

## Not verified

On real hardware, as of 2026-11-30: that blanking the console switches the monitor off with the NVIDIA driver, that the picture returns cleanly from the console switch (Game Mode at 4K on NVIDIA has a known picture bug, D-28), wake-up from sleep by magic packet on the RTL8125, and the power figures. The install test checks the freeze, the console switch and the return on a VM.
