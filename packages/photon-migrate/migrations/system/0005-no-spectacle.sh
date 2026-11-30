#!/usr/bin/bash
# photon-desktop no longer depends on plasma-meta: it lists Plasma's packages
# itself, without Spectacle (Screening takes screenshots and owns the Print
# key). On systems installed before that, plasma-meta is left behind as an
# unneeded dependency and still holds Spectacle. Both are removed, but only
# if nothing else needs them and the user did not install them on purpose.
#
# A migration runs inside a pacman transaction, where pacman cannot run
# again, so the removal is handed to a one-off unit that waits for the lock.
# Idempotent: with nothing to remove it does nothing.
set -euo pipefail
command -v pacman >/dev/null || exit 0
pacman -Qq plasma-meta >/dev/null 2>&1 || pacman -Qq spectacle >/dev/null 2>&1 || exit 0
[[ -d /run/systemd/system ]] || exit 0   # not a running system (installer, container)

script='
unneeded() { # installed as a dependency, and required by nothing outside the set being removed
  local info; info=$(LC_ALL=C pacman -Qi "$1" 2>/dev/null) || return 1
  grep -q "^Install Reason *: Installed as a dependency" <<<"$info" || return 1
  local by; by=$(sed -n "s/^Required By *: //p" <<<"$info")
  for p in $by; do case $p in None|plasma-meta) ;; *) return 1 ;; esac; done
}
for _ in $(seq 180); do [[ -e /var/lib/pacman/db.lck ]] || break; sleep 5; done
[[ -e /var/lib/pacman/db.lck ]] && exit 0
rm=()
if unneeded plasma-meta; then rm+=(plasma-meta); fi
if unneeded spectacle && { ! pacman -Qq plasma-meta >/dev/null 2>&1 || [[ " ${rm[*]} " == *" plasma-meta "* ]]; }; then rm+=(spectacle); fi
(( ${#rm[@]} )) || exit 0
pacman -R --noconfirm "${rm[@]}"
'
systemd-run --quiet --collect --unit=photon-remove-spectacle \
  --description='Photon: remove plasma-meta and Spectacle, no longer part of the desktop' \
  /usr/bin/bash -c "$script" || echo "could not schedule the removal; remove by hand: pacman -R plasma-meta spectacle"
echo "plasma-meta and Spectacle will be removed once this update has finished (if nothing else needs them)"
