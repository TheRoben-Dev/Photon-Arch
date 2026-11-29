#!/usr/bin/bash
# Records when this system first ran Photon Orchestrator migrations.
# Idempotent: keeps an existing marker.
set -euo pipefail
marker=${PHOTON_STATE_DIR:-/var/lib/photon}/installed-at
[[ -e $marker ]] || date -u +%Y-%m-%dT%H:%M:%SZ > "$marker"
