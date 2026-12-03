#!/usr/bin/bash
# Makes sure pacman follows a Photon Orchestrator channel: picks stable if no
# channel was chosen yet, and adds the Include line to pacman.conf.
# Idempotent: an existing channel choice is kept.
set -euo pipefail
command -v photon-channel >/dev/null || { echo "photon-channel not found (photon-release missing)" >&2; exit 1; }
if [[ ! -s /etc/photon/channel || ! -s /etc/pacman.d/photon-repos.conf ]]; then
  photon-channel set stable >/dev/null
fi
photon-channel init
