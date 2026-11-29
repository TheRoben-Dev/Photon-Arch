#!/usr/bin/bash
# Enables Arch's multilib repository, which holds Steam and the 32-bit
# libraries games need (photon-gaming). A pacman.conf with an active
# [multilib] section is left alone. Idempotent.
set -euo pipefail
conf=${PHOTON_PACMAN_CONF:-/etc/pacman.conf}
[[ -f $conf ]] || exit 0
if grep -Eq '^[[:space:]]*\[multilib\]' "$conf"; then exit 0; fi
tmp=$(mktemp "$conf.XXXXXX")
# The stock file carries the section commented out; uncomment it and the
# line after it. Without it, add the section at the end.
awk '
  /^#[[:space:]]*\[multilib\][[:space:]]*$/ && !done { print "[multilib]"; getline; sub(/^#[[:space:]]*/, ""); print; done = 1; next }
  { print }
  END { if (!done) { print ""; print "[multilib]"; print "Include = /etc/pacman.d/mirrorlist" } }
' "$conf" > "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$conf"
echo "enabled the multilib repository"
