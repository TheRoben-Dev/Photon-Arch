#!/usr/bin/bash
# Compare the versions pinned in packages/aur-vendored with what upstream
# offers now. Prints a Markdown table; exit 0 when everything is current,
# 10 when something is behind, 1 when a source could not be read.
#
# Photon ships these from its own repository (D-32), so a new upstream
# release reaches users only after the pin is raised. This is the reminder.
# Needs curl, jq, bsdtar. GH_TOKEN (optional) raises GitHub's rate limit.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
v=$root/packages/aur-vendored
behind=0; broken=0
pin() { sed -n "s/^$2=//p" "$v/$1/PKGBUILD" | head -n1 | tr -d "\"'"; }
gh_latest() { # owner/repo -> tag of the latest non-prerelease
  curl -fsSL ${GH_TOKEN:+-H "Authorization: Bearer $GH_TOKEN"} -H 'Accept: application/vnd.github+json' \
    "https://api.github.com/repos/$1/releases/latest" | jq -r '.tag_name // empty'
}
row() { # row <package> <pinned> <upstream> <where>
  local state=current
  if [[ -z $3 ]]; then state='**could not read upstream**'; broken=1
  elif [[ $2 != "$3" ]]; then state='**behind**'; behind=1; fi
  printf '| `%s` | %s | %s | %s | %s |\n' "$1" "$2" "${3:-?}" "$state" "$4"
}

echo '| Package | Pinned | Upstream | State | Source |'
echo '|---|---|---|---|---|'
row zen-browser-bin "$(pin zen-browser-bin pkgver)" "$(gh_latest zen-browser/desktop)" 'github.com/zen-browser/desktop'
row decky-loader "v$(pin decky-loader pkgver)" "$(gh_latest SteamDeckHomebrew/decky-loader)" 'github.com/SteamDeckHomebrew/decky-loader'
row proton-ge-custom-bin "$(pin proton-ge-custom-bin pkgver | tr _ -)" "$(gh_latest GloriousEggroll/proton-ge-custom)" 'github.com/GloriousEggroll/proton-ge-custom'
row uxplay "v$(pin uxplay pkgver)" "$(gh_latest FDH2/UxPlay)" 'github.com/FDH2/UxPlay'

# Fluxer: its pacman repository's database names the current package.
tmp=$(mktemp -d); fx=; sha=
if curl -fsSL -o "$tmp/fluxer.db" https://pkgs.fluxer.com/arch/fluxer/os/x86_64/fluxer.db && bsdtar -xf "$tmp/fluxer.db" -C "$tmp" 2>/dev/null; then
  for d in "$tmp"/fluxer-[0-9]*/desc; do
    [[ -f $d ]] || continue
    fx=$(awk '/^%VERSION%/{getline; print}' "$d"); sha=$(awk '/^%SHA256SUM%/{getline; print}' "$d")
  done
fi
row fluxer "$(pin fluxer pkgver)-$(pin fluxer _upstream_rel)" "$fx" "pkgs.fluxer.com${sha:+ (sha256 \`$sha\`)}"
rm -rf "$tmp"

(( broken )) && exit 1
(( behind )) && exit 10
exit 0
