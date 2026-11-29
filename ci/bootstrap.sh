#!/usr/bin/bash
# Add the Photon Orchestrator repository to an Arch system.
#
#   sudo ./photon-bootstrap.sh [stable|testing|dev] [--yes]
#
# Downloads the repo's public key, shows its fingerprint and asks before
# trusting it (compare it with docs/signing.md), then installs
# photon-keyring, photon-release and photon-migrate and selects the channel.
#
# Environment:
#   PHOTON_BASE_URL  download base (default: the GitHub release URL)
#   PHOTON_KEY_FPR   expected fingerprint; a mismatch aborts
set -euo pipefail

channel=stable; yes=0
for a in "$@"; do
  case $a in
    stable|testing|dev) channel=$a ;;
    --yes|-y) yes=1 ;;
    *) echo "usage: $0 [stable|testing|dev] [--yes]" >&2; exit 2 ;;
  esac
done
[[ $EUID -eq 0 ]] || { echo "run as root (sudo)" >&2; exit 1; }

default_base=https://github.com/TheRoben-Dev/Photon-Arch/releases/download
base=${PHOTON_BASE_URL:-$default_base}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

echo "==> Fetching the signing key from $base/repo-$channel"
curl -fsSL -o "$tmp/photon.gpg" "$base/repo-$channel/photon.gpg"
mapfile -t fprs < <(gpg --batch --show-keys --with-colons "$tmp/photon.gpg" 2>/dev/null | awk -F: '$1=="pub"{want=1} $1=="fpr"&&want{print $10; want=0}')
[[ ${#fprs[@]} -gt 0 ]] || { echo "no key found in photon.gpg" >&2; exit 1; }
echo "Key fingerprint(s):"; printf '  %s\n' "${fprs[@]}"
if [[ -n ${PHOTON_KEY_FPR:-} ]]; then
  printf '%s\n' "${fprs[@]}" | grep -qixF "${PHOTON_KEY_FPR// /}" || { echo "expected fingerprint $PHOTON_KEY_FPR not found: aborting" >&2; exit 1; }
elif [[ $yes -ne 1 ]]; then
  read -r -p "Trust these keys for package signing? [y/N] " ans
  [[ $ans == [yY]* ]] || exit 1
fi

pacman-key --add "$tmp/photon.gpg"
for f in "${fprs[@]}"; do pacman-key --lsign-key "$f"; done

echo "==> Adding the repository"
install -d /etc/pacman.d /etc/photon
repo=photon; [[ $channel == stable ]] || repo=photon-$channel
if [[ $base != "$default_base" ]]; then echo "$base" > /etc/photon/repo-base-url; fi
cat > /etc/pacman.d/photon-repos.conf <<C
# Temporary bootstrap file; photon-channel rewrites it.
[$repo]
SigLevel = Required
Server = $base/repo-$channel
C
if ! grep -qxF "Include = /etc/pacman.d/photon-repos.conf" /etc/pacman.conf; then
  awk '!done && /^\[[^]]+\]/ && $0 != "[options]" {
         print "# Photon Orchestrator repos (managed by photon-channel)"
         print "Include = /etc/pacman.d/photon-repos.conf"; print ""; done=1 } { print }' \
    /etc/pacman.conf > "$tmp/pacman.conf"
  cat "$tmp/pacman.conf" > /etc/pacman.conf
fi

echo "==> Installing the base packages"
pacman -Sy --noconfirm --needed photon-keyring photon-release photon-migrate
photon-channel set "$channel"
pacman -Sy
echo "==> Done. Channel: $(photon-channel get). Version: $(. /etc/os-release; echo "$VERSION_ID ($BUILD_ID)")"
