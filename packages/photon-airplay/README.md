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

1. `/usr/share/photon/defaults/airplay.conf`: the packaged defaults (everything on; new devices pair with a PIN).
2. `/etc/photon/airplay.conf`: optional, for the whole machine. Not shipped, so updates never touch it.
3. `~/.config/photon/airplay.conf`: one user's choices.

"AirPlay" in the application menu opens the AirPlay page in System Settings (`photon-kcms`; kdialog prompts when that is not installed). It writes the user file and applies it. `airplay.conf` lists every setting. The same from a terminal:

```
photon-airplay status
photon-airplay set AIRPLAY_NAME "Living room PC"
photon-airplay set AIRPLAY_SCREEN no
photon-airplay set AIRPLAY_SCREEN_PIN 4821
photon-airplay apply
```

Commands that act at once instead of changing settings:

```
photon-airplay disconnect                    end the audio session playing now
photon-airplay forget-screen-devices         devices that entered the PIN must enter it again
photon-airplay speakers list                 AirPlay speakers on the network, as JSON
photon-airplay speakers volume NAME 40       one speaker's volume
photon-airplay speakers default NAME         play through this speaker
```

The files are read as `KEY=VALUE` lines and never run as shell. Values are checked before they reach a generated file.

## How it fits together

- The receivers are user services because PipeWire runs per user (D-07). They are linked into `default.target` and `graphical-session.target` for every user by the package. Each unit asks `photon-airplay enabled <feature>` before it starts, so a receiver is switched off in the settings, not with `systemctl disable`.
- `photon-airplay run audio` writes shairport-sync's configuration to `$XDG_RUNTIME_DIR/photon-airplay/` at each start (name, PipeWire back end, D-Bus and MPRIS on the session bus) and starts it.
- `photon-airplay run screen` starts UxPlay with its own name, ports and a MAC address derived from the machine ID, so Apple devices see two different receivers (D-08). Its key is kept in `~/.local/state/photon-airplay/`.
- Sending: `/usr/share/pipewire/pipewire.conf.d/50-photon-raop-discover.conf` loads RAOP discovery. `AIRPLAY_SEND=no` puts an empty file of the same name in the user's PipeWire configuration, which switches it off.
- Who may mirror (D-22): a device that mirrored before is let in; a new device enters a four-digit PIN once. UxPlay keeps those devices in `~/.local/state/photon-airplay/uxplay.register`. The PIN is the user's own (`AIRPLAY_SCREEN_PIN`) or one made once and kept in `screen-pin` next to it. Audio has no pairing step in shairport-sync, so audio receiving is limited to the home network by the firewall instead.
- Speaker group and favourite speaker: `photon-airplay-send-watch.service` (user, runs only when one is set) keeps a PipeWire combine sink named "AirPlay group" made of the group's speakers that are on, and switches the output to the favourite speaker when it appears. Speakers are matched by the name PipeWire shows for them, because their node names change between sessions.
- `avahi-daemon`, `nqptp` and `photon-airplay-firewall` are enabled once by the Photon preset (`photon-settings`).

## Firewall

`/usr/lib/firewalld/services/photon-airplay.xml` names the ports. `photon-airplay-firewall.service` adds it once, as rich rules that accept only senders with private addresses (10/8, 172.16/12, 192.168/16, link-local, IPv6 link-local and unique-local). It records that in `/var/lib/photon/airplay-firewall-applied`, so rules removed by hand stay removed. `photon-airplay firewall --force` (as root) adds them again.

The service includes TCP and UDP 32768 to 60999: shairport-sync's documentation lists that range as needed for AirPlay 2 sessions. That is wide, which is why the rules are limited to private source addresses.

## Verified, and not

Verified in the CI install test (`ci/vm/airplay.sh`): services running, firewall rules present, audio receiver listening on TCP 7000 and advertised over mDNS, switching it off and on, renaming.

Not verified without Apple hardware: that an iPhone or Mac can play to it, audio sync, screen mirroring, playing to an AirPlay speaker, both receivers at once, the speaker group and favourite speaker, Now playing and Disconnect (which use shairport-sync's D-Bus interface), the sync offset, mirroring quality and takeover. See the hardware checklist in `docs/testing.md`.
