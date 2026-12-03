#!/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# photon-claude-desktop (D-48) against a fake Anthropic apt repository on
# disk, signed with a throwaway key: install, no-op, update, pruning, and
# every way the download must be refused with the installed app untouched.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tool=$here/../../packages/photon-claude-desktop/photon-claude-desktop
launcher=$here/../../packages/photon-claude-desktop/claude-desktop
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
check() { local name=$1; shift; if "$@"; then echo "  ok   $name"; else echo "  FAIL $name"; fail=1; fi; }
if (( EUID != 0 )); then echo "skipped: needs root (CI runs as root)"; exit 0; fi

export GNUPGHOME=$t/gnupg; mkdir -m700 "$GNUPGHOME"
key() { gpg --batch --quiet --passphrase '' --quick-gen-key "$1" rsa2048 sign never 2>/dev/null
        gpg --batch --with-colons --list-keys "$1" | awk -F: '$1=="fpr"{print $10; exit}'; }
good=$(key 'Fake Anthropic <fake@example.invalid>')
evil=$(key 'Someone Else <evil@example.invalid>')
# Anthropic's layout: key.asc at the base, the apt repository under apt/stable.
base=$t/srv; repo=$base/apt/stable; mkdir -p "$repo/dists/stable/main/binary-amd64" "$repo/pool/main/c/claude-desktop"
gpg --batch --armor --export "$good" > "$base/key.asc"

mkdeb() { # mkdeb <version>
  local v=$1 d=$t/build-$1
  mkdir -p "$d/data/usr/lib/claude-desktop" "$d/data/usr/share/icons/hicolor/256x256/apps" "$d/data/usr/bin"
  printf '#!/usr/bin/bash\necho "claude %s: $*"\n' "$v" > "$d/data/usr/lib/claude-desktop/claude-desktop"
  chmod 755 "$d/data/usr/lib/claude-desktop/claude-desktop"
  : > "$d/data/usr/lib/claude-desktop/chrome-sandbox"; chmod 4755 "$d/data/usr/lib/claude-desktop/chrome-sandbox"
  : > "$d/data/usr/share/icons/hicolor/256x256/apps/claude-desktop.png"
  ln -s ../lib/claude-desktop/claude-desktop "$d/data/usr/bin/claude-desktop"
  echo 2.0 > "$d/debian-binary"
  printf 'Package: claude-desktop\nVersion: %s\n' "$v" > "$d/control"
  (cd "$d" && bsdtar -cJf control.tar.xz control && bsdtar -cJf data.tar.xz -C data ./usr \
     && ar rc "$repo/pool/main/c/claude-desktop/claude-desktop_${v}_amd64.deb" debian-binary control.tar.xz data.tar.xz)
}
publish() { # publish <signing fpr> <valid-until> <versions...>
  local signer=$1 until=$2 v f p=$repo/dists/stable/main/binary-amd64/Packages; shift 2
  : > "$p"
  for v in "$@"; do
    f=pool/main/c/claude-desktop/claude-desktop_${v}_amd64.deb
    printf 'Package: claude-desktop\nVersion: %s\nArchitecture: amd64\nFilename: %s\nSize: %s\nSHA256: %s\n\n' \
      "$v" "$f" "$(stat -c %s "$repo/$f")" "$(sha256sum < "$repo/$f" | cut -d' ' -f1)" >> "$p"
  done
  { echo "Origin: Anthropic"; echo "Suite: stable"; echo "Valid-Until: $until"; echo "SHA256:"
    echo " $(sha256sum < "$p" | cut -d' ' -f1) $(stat -c %s "$p") main/binary-amd64/Packages"; } > "$repo/dists/stable/Release"
  rm -f "$repo/dists/stable/Release.gpg"
  gpg --batch --quiet --local-user "$signer" --detach-sign -o "$repo/dists/stable/Release.gpg" "$repo/dists/stable/Release"
}
later=$(date -u -d '+30 days' '+%a, %d %b %Y %H:%M:%S UTC'); past=$(date -u -d '-1 day' '+%a, %d %b %Y %H:%M:%S UTC')
for v in 1.2.3 1.10.0 2.0.0; do mkdeb $v; done

export PHOTON_CLAUDE_DESKTOP_REPO=file://$base PHOTON_CLAUDE_DESKTOP_DIR=$t/opt PHOTON_CLAUDE_DESKTOP_CACHE=$t/cache
export PHOTON_CLAUDE_DESKTOP_TEST_FPR=$good
run() { "$tool" "$@" >/dev/null 2>"$t/err"; }
cur() { readlink "$t/opt/current"; }

echo "==> photon-claude-desktop"
publish "$good" "$later" 1.2.3
check "first update installs" run update
check "current is 1.2.3" [ "$(cur)" = 1.2.3 ]
check "app runs from /opt" [ "$("$t/opt/current/claude-desktop" hi)" = "claude 1.2.3: hi" ]
check "no set-uid file kept" [ -z "$(find "$t/opt" -perm -4000)" ]
check "icons kept for the menu entry" [ -f "$t/opt/current/.photon-icons/256x256/apps/claude-desktop.png" ]
check "download cleaned up" [ -z "$(ls "$t/cache"/*.deb 2>/dev/null)" ]
check "second update is a no-op" bash -c "'$tool' update 2>&1 | grep -q 'up to date'"
check "check: up to date exits 0" run check
publish "$good" "$later" 1.2.3 1.10.0
check "check: newer exits 10" bash -c "'$tool' check >/dev/null 2>&1; [ \$? -eq 10 ]"
check "newest by version order, not text order" bash -c "'$tool' update >/dev/null 2>&1 && [ \"\$(readlink '$t/opt/current')\" = 1.10.0 ]"
check "previous version kept" [ -d "$t/opt/1.2.3" ]
publish "$good" "$later" 1.10.0 2.0.0
run update
check "update to 2.0.0" [ "$(cur)" = 2.0.0 ]
check "only current and previous kept" [ "$(cd "$t/opt" && ls -d */ | tr -d / | sort | tr '\n' ' ')" = "1.10.0 2.0.0 current " ]

# Refusals: each leaves 2.0.0 in place.
mkdeb 3.0.0
publish "$evil" "$later" 2.0.0 3.0.0
check "index signed by another key is refused" bash -c "! '$tool' update >/dev/null 2>&1"
check "  ...and nothing changed" [ "$(cur)" = 2.0.0 ]
publish "$good" "$past" 2.0.0 3.0.0
check "expired index is refused" bash -c "! '$tool' update >/dev/null 2>&1"
publish "$good" "$later" 2.0.0 3.0.0
echo tampered >> "$repo/pool/main/c/claude-desktop/claude-desktop_3.0.0_amd64.deb"
check "a .deb that does not match the index is refused" bash -c "! '$tool' update >/dev/null 2>&1"
check "  ...and nothing changed" [ "$(cur)" = 2.0.0 ]
publish "$good" "$later" 2.0.0 3.0.0
echo 'Package: sneaky' >> "$repo/dists/stable/main/binary-amd64/Packages"
check "a Packages file that does not match the signed index is refused" bash -c "! '$tool' update >/dev/null 2>&1"
PHOTON_CLAUDE_DESKTOP_TEST_FPR=$evil check "a server key other than the pinned one is refused" bash -c "! '$tool' update >/dev/null 2>&1"
PHOTON_CLAUDE_DESKTOP_REPO=file://$t/nowhere check "no network: fails cleanly" bash -c "! '$tool' update >/dev/null 2>&1"
check "  ...and nothing changed" [ "$(cur)" = 2.0.0 ]

echo "==> claude-desktop launcher"
check "passes arguments to the installed app" [ "$("$launcher" 'claude://x y')" = "claude 2.0.0: claude://x y" ]
check "remove deletes the app" bash -c "'$tool' remove 2>/dev/null && [ ! -e '$t/opt' ]"
exit $fail
