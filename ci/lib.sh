#!/usr/bin/bash
# Shared helpers for the CI scripts. Source this file.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export ROOT

# Packages built on every run, in dependency order.
PACKAGES=(photon-keyring photon-release photon-migrate photon-settings photon-theme photon-airplay photon-idle photon-tailscale photon-desktop photon-boot photon-installer photon-live photon-gaming photon-gamemode photon-winapps photon-nvidia photon-integrations photon-apple photon-ui photon-kcms photon-peripherals photon-control-center photon-welcome photon-guide photon-search photon-claude-code photon-claude-desktop)
export PACKAGES

msg() { printf '\n==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# channel -> pacman repo name
repo_name() {
  case $1 in
    stable) echo photon ;;
    testing) echo photon-testing ;;
    dev) echo photon-dev ;;
    *) die "unknown channel '$1'" ;;
  esac
}

# channel -> release tag that hosts it
repo_tag() { echo "repo-$1"; }

# Distro version for this commit: <VERSION>.r<commit count>
photon_pkgver() {
  if [[ -n ${PHOTON_PKGVER:-} ]]; then echo "$PHOTON_PKGVER"; return; fi
  local base count
  base=$(<"$ROOT/VERSION")
  count=$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 0)
  echo "$base.r$count"
}

photon_build_id() {
  if [[ -n ${PHOTON_BUILD_ID:-} ]]; then echo "$PHOTON_BUILD_ID"; return; fi
  echo "$(date -u +%Y%m%d).$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo nogit)"
}
