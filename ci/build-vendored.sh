#!/usr/bin/bash
# Build the packages that are not our own code and sign them into <outdir>:
# the vendored AUR packages (packages/aur-vendored/) and the app packages
# made from release artifacts (packages/*-bin/).
#
#   ci/build-vendored.sh <cache dir> <outdir>
#
# <cache dir> holds unsigned packages from earlier runs (CI caches it, keyed
# on those directories). A package whose file is already there is not
# rebuilt. Unlike our own packages these need the network (sources, Gradle
# dependencies) and their make dependencies, which this script installs.
#
# Environment: BUILD_USER (default builder), PHOTON_VENDORED (subset to build).
. "$(dirname "$0")/lib.sh"

cache=$(realpath -m "${1:?usage: build-vendored.sh <cache dir> <outdir>}")
out=$(realpath -m "${2:?outdir}")
: "${GNUPGHOME:?run ci/setup-signing.sh first}"
fpr=$(<"$GNUPGHOME/photon-fpr")
user=${BUILD_USER:-builder}
mkdir -p "$cache" "$out"
chmod 755 "$cache"; chown "$user" "$cache"

shopt -s nullglob
for dir in "$ROOT"/packages/aur-vendored/*/ "$ROOT"/packages/*-bin/; do
  pkg=$(basename "$dir")
  [[ -f $dir/PKGBUILD ]] || continue
  if [[ -n ${PHOTON_VENDORED:-} && " $PHOTON_VENDORED " != *" $pkg "* ]]; then continue; fi
  msg "vendored: $pkg"
  work=$(mktemp -d); chmod 755 "$work"
  cp -r "$dir" "$work/$pkg"; chown -R "$user" "$work"
  mapfile -t want < <(cd "$work/$pkg" && runuser -u "$user" -- env PKGDEST="$cache" PKGEXT=.pkg.tar.zst makepkg --packagelist)
  (( ${#want[@]} )) || die "$pkg: makepkg could not read the PKGBUILD (run 'makepkg --packagelist' in $dir)"
  missing=0
  for f in "${want[@]}"; do [[ -f $f ]] || missing=1; done
  if (( missing )); then
    mapfile -t mdeps < <(cd "$work/$pkg" && runuser -u "$user" -- makepkg --printsrcinfo | awk '$1=="makedepends"{print $3}')
    if (( ${#mdeps[@]} )); then pacman -S --noconfirm --needed "${mdeps[@]}" >/dev/null; fi
    # Compiled packages need their run-time dependencies' headers too. The
    # app packages (*-bin) only unpack an archive and skip this.
    if [[ $dir == */aur-vendored/* ]]; then
      mapfile -t rdeps < <(cd "$work/$pkg" && runuser -u "$user" -- makepkg --printsrcinfo | awk '$1=="depends"{print $3}' | sed 's/[<>=].*//')
      for d in "${rdeps[@]}"; do pacman -S --noconfirm --needed "$d" >/dev/null 2>&1 || echo "note: build dependency $d not installed (not in the Arch repositories)"; done
    fi
    ( cd "$work/$pkg" && runuser -u "$user" -- env PKGDEST="$cache" PKGEXT=.pkg.tar.zst \
        makepkg --force --nodeps --noconfirm --nosign )
  else
    echo "cached: ${want[*]##*/}"
  fi
  for f in "${want[@]}"; do
    [[ -f $f ]] || die "$pkg did not produce $(basename "$f")"
    echo "-- namcap $(basename "$f") (reported, not enforced for vendored packages)"
    namcap "$f" || true
    cp "$f" "$out/"
    gpg --batch --yes --local-user "$fpr" --detach-sign --output "$out/$(basename "$f").sig" "$out/$(basename "$f")"
  done
  rm -rf "$work"
done
ls -l "$out"
