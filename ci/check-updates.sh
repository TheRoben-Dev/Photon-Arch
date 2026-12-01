#!/usr/bin/bash
# Compare every package Photon builds from someone else's release (Roben's
# apps and the third-party packages in packages/aur-vendored) with what
# upstream offers now. Photon ships them from its own repository (D-32), so
# a new release reaches users only after the version here is raised.
#
#   ci/check-updates.sh            report only
#   ci/check-updates.sh --apply    also raise pkgver (and a literal _tag),
#                                  reset pkgrel and refresh the checksums of
#                                  every package marked "auto" that is behind
#
# Prints a Markdown table on stdout. With --apply, the package directories
# it changed are written one per line to $UPDATED (default: updated.txt).
# Exit: 0 everything current, 10 something behind (or bumped), 1 an upstream
# could not be read. Needs curl, jq, bsdtar; --apply also needs vercmp and
# updpkgsums (pacman, pacman-contrib). GH_TOKEN raises GitHub's rate limit.
#
# "report" packages are not raised automatically: they carry Photon's own
# patches or pin a commit, so a person reads the upstream change first.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
apply=0; [[ ${1:-} == --apply ]] && apply=1
updated=${UPDATED:-updated.txt}
(( apply )) && : > "$updated"
behind=0; broken=0

# package dir | mode | how upstream is read | tag pattern (ERE) | tag -> pkgver (sed)
TRACKED=(
  # Roben's apps
  "nightgrid-bin|auto|gh:TheRoben-Dev/Nightgrid|^v[0-9.]+$|s/^v//"
  "lightcone-bin|auto|gh-pre:TheRoben-Dev/Lightcone|^v[0-9]+\.[0-9]+\.[0-9]+(-test\.[0-9]+)?$|s/^v//;s/-test\./.test/"
  "luma-modman-bin|auto|gh:TheRoben-Dev/Luma-Modman|^v[0-9.]+$|s/^v//"
  "savefile-bin|auto|gh:TheRoben-Dev/Cnema-releases|^v[0-9.]+$|s/^v//"
  "scanline-bin|auto|gh:TheRoben-Dev/Scanline|^v[0-9.]+$|s/^v//"
  "aur-vendored/screening|auto|gh:TheRoben-Dev/Screening|^linux-v[0-9.]+$|s/^linux-v//"
  # Third-party release builds
  "sidra-bin|auto|gh:wimpysworld/sidra|^[0-9.]+$|"
  "openlogi-bin|auto|gh:AprilNEA/OpenLogi|^v[0-9.]+$|s/^v//"
  "aur-vendored/zen-browser-bin|auto|gh:zen-browser/desktop|^[0-9]+\.[0-9]+(\.[0-9]+)?[a-z]?$|"
  "aur-vendored/decky-loader|auto|gh:SteamDeckHomebrew/decky-loader|^v[0-9.]+$|s/^v//"
  "aur-vendored/proton-ge-custom-bin|auto|gh:GloriousEggroll/proton-ge-custom|^GE-Proton[0-9]+-[0-9]+$|s/-/_/g"
  "aur-vendored/uxplay|auto|gh:FDH2/UxPlay|^v[0-9.]+$|s/^v//"
  "aur-vendored/librepods|auto|gh:librepods-org/librepods|^v[0-9.]+$|s/^v//"
  "aur-vendored/shairport-sync-classic|auto|gh-tag:mikebrady/shairport-sync|^[0-9]+\.[0-9]+\.[0-9]+$|"
  "aur-vendored/fluxer|auto|fluxer|-|"
  # Patched or pinned to a commit: reported for a person to raise
  "aur-vendored/gamescope-session-cachyos|report|gh-tag:CachyOS/gamescope-session|^[0-9.]+$|"
  "aur-vendored/limine-mkinitcpio-hook|report|gitlab:Zesko/limine-entry-tool|^[0-9.]+$|"
  "aur-vendored/limine-snapper-sync|report|gitlab:Zesko/limine-snapper-sync|^[0-9.]+$|"
  "aur-vendored/opendrop-rs|report|gh-commit:minios-linux/opendrop-rs|-|"
)

# var <dir> <name>: a variable as the PKGBUILD sets it (sourced, so pkgver="${_pkgver}${_extver}" resolves)
var() { ( cd "$root/packages/$1" && CARCH=x86_64 bash -c 'source ./PKGBUILD >/dev/null 2>&1; printf %s "${!1}"' _ "$2" ); }
api() { curl -fsSL --retry 2 ${GH_TOKEN:+-H "Authorization: Bearer $GH_TOKEN"} -H 'Accept: application/vnd.github+json' "https://api.github.com/$1"; }
newest() { # stdin: versions -> the highest (vercmp when there is one, else sort -V)
  if command -v vercmp >/dev/null; then
    local best= v
    while read -r v; do [[ -z $best ]] || (( $(vercmp "$v" "$best") > 0 )) && best=$v; done
    echo "$best"
  else sort -V | tail -n1; fi
}
# upstream <how> <pattern> <sed> -> "<pkgver> <tag>" of the newest matching release
upstream() {
  local kind=${1%%:*} src=${1#*:} pat=$2 xf=$3 tags
  case $kind in
    gh|gh-pre)
      local pre='select(.prerelease|not)'; [[ $kind == gh-pre ]] && pre='.'
      tags=$(api "repos/$src/releases?per_page=40" | jq -r ".[] | select(.draft|not) | $pre | .tag_name") || return ;;
    gh-tag) tags=$(api "repos/$src/tags?per_page=40" | jq -r '.[].name') || return ;;
    gitlab) tags=$(curl -fsSL --retry 2 "https://gitlab.com/api/v4/projects/${src//\//%2F}/repository/tags?per_page=40" | jq -r '.[].name') || return ;;
    gh-commit) api "repos/$src/commits?per_page=1" | jq -r '.[0].sha | "\(.) \(.)"'; return ;;
    fluxer)
      local t; t=$(mktemp -d)
      # A container can refuse the archive's SELinux attributes: unpack without them
      # and judge by the files, not bsdtar's exit status.
      if curl -fsSL --retry 2 -o "$t/db" https://pkgs.fluxer.com/arch/fluxer/os/x86_64/fluxer.db; then
        bsdtar --no-xattrs -xf "$t/db" -C "$t" 2>/dev/null || true
        for d in "$t"/fluxer-[0-9]*/desc; do [[ -f $d ]] && awk '/^%VERSION%/{getline; v=$0} END{print v, v}' "$d"; done | tail -n1
      else echo "fluxer: could not fetch or unpack its repository database" >&2; ls -la "$t" >&2
      fi
      rm -rf "$t"; return ;;
  esac
  local best= tag v
  best=$(grep -E "$pat" <<<"$tags" | while read -r tag; do echo "$(sed -E "$xf" <<<"$tag")"; done | newest)
  [[ -n $best ]] || return
  for tag in $(grep -E "$pat" <<<"$tags"); do
    [[ $(sed -E "$xf" <<<"$tag") == "$best" ]] && { echo "$best $tag"; return; }
  done
}
# bump <dir> <pkgver> <tag>: raise the version in the PKGBUILD and refresh its checksums
bump() {
  local f=$root/packages/$1/PKGBUILD
  sed -i -E "s/^pkgver=.*/pkgver=$2/; s/^pkgrel=.*/pkgrel=1/" "$f"
  # A literal _tag goes with it; one built from $pkgver follows on its own.
  grep -qE "^_tag=['\"]?[^\$'\"]+['\"]?\s*$" "$f" && sed -i -E "s/^_tag=.*/_tag=$3/" "$f"
  if [[ $1 == aur-vendored/fluxer ]]; then # 2026.1201.120000-1: version and upstream release
    sed -i -E "s/^pkgver=.*/pkgver=${2%-*}/; s/^_upstream_rel=.*/_upstream_rel=${2##*-}/" "$f"
  fi
  # makepkg refuses root: as root, refresh the sums in a copy owned by $BUILD_USER.
  if (( EUID == 0 )); then
    local w; w=$(mktemp -d); cp -r "$(dirname "$f")" "$w/p"; chown -R "${BUILD_USER:-builder}" "$w"
    ( cd "$w/p" && runuser -u "${BUILD_USER:-builder}" -- updpkgsums >/dev/null 2>&1 ) && cp "$w/p/PKGBUILD" "$f"
    local rc=$?; rm -rf "$w"; return $rc
  fi
  ( cd "$(dirname "$f")" && updpkgsums >/dev/null 2>&1 ) || return 1
}

echo '| Package | Photon | Upstream | State |'
echo '|---|---|---|---|'
for row in "${TRACKED[@]}"; do
  IFS='|' read -r dir mode how pat xf <<<"$row"
  name=${dir##*/}
  have=$(var "$dir" pkgver)
  case $how in
    fluxer) have="$have-$(var "$dir" _upstream_rel)" ;;
    gh-commit*) have=$(var "$dir" _commit) ;;
  esac
  read -r want tag < <(upstream "$how" "$pat" "$xf"; echo)
  state=current
  if [[ -z ${want:-} ]]; then state='**could not read upstream**'; broken=1
  elif [[ $want != "$have" ]] && { ! command -v vercmp >/dev/null || [[ $how == gh-commit* ]] || (( $(vercmp "$want" "$have") > 0 )); }; then
    behind=1
    if [[ $mode == report ]]; then state='**behind** (raise by hand: Photon patches it)'
    elif (( apply )); then
      if bump "$dir" "$want" "$tag"; then state="**raised to $want**"; echo "$dir" >> "$updated"
      else git -C "$root" checkout -q -- "packages/$dir"; state='**behind** (checksums could not be fetched)'; fi
    else state='**behind**'; fi
  elif [[ $want != "$have" ]]; then state="current (upstream's newest is older: $want)"
  fi
  [[ $how == gh-commit* ]] && { have=${have:0:10}; want=${want:0:10}; }
  printf '| `%s` | %s | %s | %s |\n' "$name" "$have" "${want:-?}" "$state"
done

(( broken )) && exit 1
(( behind )) && exit 10
exit 0
