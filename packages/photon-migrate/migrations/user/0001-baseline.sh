#!/usr/bin/bash
# Records when this user first ran Photon Orchestrator migrations.
# Idempotent: keeps an existing marker.
set -euo pipefail
dir=${XDG_STATE_HOME:-$HOME/.local/state}/photon
mkdir -p "$dir"
[[ -e $dir/first-login ]] || date -u +%Y-%m-%dT%H:%M:%SZ > "$dir/first-login"
