# photon-peripherals

Recognises common peripherals and offers the open-source app for each (D-26).

- `peripherals.json`: the list. Each entry matches USB or Bluetooth devices by vendor id, optionally product ids or a pattern on the product name, and names the app (pacman packages, or a Flathub id).
- `photon-peripherals detect [--json]`: what is connected that has an app, and whether it is installed or dismissed. Photon Welcome and Control Center read the JSON.
- `photon-peripherals notify`: one notification per recognised device type that has no app yet, with Install, Not now (asks again at the next login) and Don't ask again. Run by the user service `photon-peripherals.service` at each login, and by udev when a device from a listed vendor is plugged in (`70-photon-peripherals.rules`, generated from the list at build time).
- `photon-peripherals install|dismiss|undismiss ID`.

To add a device: add an entry to `peripherals.json`. CI lists apps that do not install from Photon's repositories (`ci/verify-repo.sh`).

State: `~/.local/state/photon/peripherals.json` (dismissed entries), `$XDG_RUNTIME_DIR/photon-peripherals-offered/` (offered this session).
