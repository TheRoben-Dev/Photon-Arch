# photon-airplay

AirPlay on Photon Orchestrator (M6, decisions D-07 and D-08).

| Feature | Component | Runs as |
|---|---|---|
| Receive audio (AirPlay 2 speaker named after the host) | shairport-sync 5, PipeWire output | user service `photon-airplay-audio` |
| Timing for AirPlay 2 | nqptp | system service |
| Receive screen mirroring (named `<host> Screen`) | UxPlay (vendored from the AUR) on ports 7200 to 7202 | user service `photon-airplay-screen` |
| Send to AirPlay speakers | PipeWire RAOP discovery (`pipewire-zeroconf`) | the user's PipeWire |
| Discovery | Avahi | system service |

## Settings

Later files win:

1. `/usr/share/photon/defaults/airplay.conf`: the packaged defaults (everything on, no PIN).
2. `/etc/photon/airplay.conf`: optional, for the whole machine. Not shipped, so updates never touch it.
3. `~/.config/photon/airplay.conf`: one user's choices.

"AirPlay" in the application menu (`photon-airplay settings`, a few kdialog prompts) writes the user file and applies it. The same from a terminal:

```
photon-airplay status
photon-airplay set AIRPLAY_NAME "Living room PC"
photon-airplay set AIRPLAY_SCREEN no
photon-airplay set AIRPLAY_SCREEN_PIN 4821
photon-airplay apply
```

The files are read as `KEY=VALUE` lines and never run as shell. Values are checked before they reach a generated file.

## How it fits together

- The receivers are user services because PipeWire runs per user (D-07). They are linked into `default.target` and `graphical-session.target` for every user by the package. Each unit asks `photon-airplay enabled <feature>` before it starts, so a receiver is switched off in the settings, not with `systemctl disable`.
- `photon-airplay run audio` writes shairport-sync's configuration to `$XDG_RUNTIME_DIR/photon-airplay/` at each start (name, PipeWire back end, D-Bus and MPRIS on the session bus) and starts it.
- `photon-airplay run screen` starts UxPlay with its own name, ports and a MAC address derived from the machine ID, so Apple devices see two different receivers (D-08). Its key is kept in `~/.local/state/photon-airplay/`.
- Sending: `/usr/share/pipewire/pipewire.conf.d/50-photon-raop-discover.conf` loads RAOP discovery. `AIRPLAY_SEND=no` puts an empty file of the same name in the user's PipeWire configuration, which switches it off.
- `avahi-daemon`, `nqptp` and `photon-airplay-firewall` are enabled once by the Photon preset (`photon-settings`).

## Firewall

`/usr/lib/firewalld/services/photon-airplay.xml` names the ports. AirPlay is open in firewalld's `home` zone and nowhere else (Roben, 2026-11-30: "only devices connected to the same home network"; D-08).

`photon-airplay-firewall.service` does two things once, at the first boot with a network: it adds the service to the `home` zone, and it marks the network the computer is on at that moment as the home network (NetworkManager's `connection.zone`). A zone belongs to the network connection, not to address ranges, so an iPhone that uses a public IPv6 address on the home network is covered. A network joined later is in the default `public` zone, where AirPlay is closed.

| Command | What |
|---|---|
| `photon-airplay home` | Says whether the current network is the home network |
| `photon-airplay home on` / `off` | Marks or unmarks the current network |
| `sudo photon-airplay firewall --force` | Repeats the one-time step |

The step is recorded in `/var/lib/photon/airplay-firewall-v2`, so changes made by hand stay. It also removes the rules of the first version, which accepted any private source address.

The service includes TCP and UDP 32768 to 60999: shairport-sync's documentation lists that range as needed for AirPlay 2 sessions. That is wide, which is why it is open on the home network only.

## Verified, and not

Verified in the CI install test (`ci/vm/airplay.sh`): services running, firewall rules present, audio receiver listening on TCP 7000 and advertised over mDNS, switching it off and on, renaming.

Not verified without Apple hardware: that an iPhone or Mac can play to it, audio sync, screen mirroring, playing to an AirPlay speaker, both receivers at once. See the hardware checklist in `docs/testing.md`.
