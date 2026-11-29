#!/usr/bin/bash
# Makes sure pacman has at least one Arch mirror. A stock mirrorlist (as on
# the live medium) has every server commented out; in that case Arch's
# geo-balanced mirror is enabled. A mirrorlist with any active server is left
# alone. Idempotent.
set -euo pipefail
list=/etc/pacman.d/mirrorlist
if [[ -f $list ]] && grep -Eq '^[[:space:]]*Server[[:space:]]*=' "$list"; then exit 0; fi
install -d "$(dirname "$list")"
tmp=$(mktemp "$list.XXXXXX")
{
  echo '# Enabled by Photon Orchestrator because no mirror was active.'
  # shellcheck disable=SC2016
  echo 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch'
  echo
  [[ -f $list ]] && cat "$list"
} > "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$list"
echo "enabled the default Arch mirror"
