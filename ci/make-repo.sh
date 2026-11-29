#!/usr/bin/bash
# Build a signed pacman repository directory for one channel.
#
#   ci/make-repo.sh <channel> <dir with *.pkg.tar.zst and *.sig> <outdir>
#
# <outdir> ends up holding exactly what is uploaded to the channel's release:
# packages, their signatures, <repo>.db, <repo>.files (+ .sig), the public key
# and the bootstrap script.
. "$(dirname "$0")/lib.sh"

channel=${1:?channel}; src=$(realpath "${2:?package dir}"); out=$(realpath -m "${3:?outdir}")
: "${GNUPGHOME:?run ci/setup-signing.sh first}"
fpr=$(<"$GNUPGHOME/photon-fpr")
repo=$(repo_name "$channel")

rm -rf "$out"; mkdir -p "$out"
shopt -s nullglob
pkgs=("$src"/*.pkg.tar.zst)
[[ ${#pkgs[@]} -gt 0 ]] || die "no packages in $src"
for p in "${pkgs[@]}"; do
  [[ -f $p.sig ]] || die "missing signature for $p"
  gpg --batch --verify "$p.sig" "$p" 2>/dev/null || die "bad signature on $p"
  cp "$p" "$p.sig" "$out/"
done

(
  cd "$out"
  repo-add --sign --key "$fpr" "$repo.db.tar.zst" ./*.pkg.tar.zst
  # GitHub release assets cannot be symlinks: keep real files under the
  # names pacman asks for and drop the archive names.
  for kind in db files; do
    cp --remove-destination "$(readlink -f "$repo.$kind")" "$repo.$kind.real"
    cp --remove-destination "$(readlink -f "$repo.$kind.sig")" "$repo.$kind.sig.real"
    rm -f "$repo.$kind" "$repo.$kind.sig" "$repo.$kind.tar.zst" "$repo.$kind.tar.zst.sig" \
          "$repo.$kind.tar.zst.old" "$repo.$kind.tar.zst.old.sig"
    mv "$repo.$kind.real" "$repo.$kind"
    mv "$repo.$kind.sig.real" "$repo.$kind.sig"
    gpg --batch --verify "$repo.$kind.sig" "$repo.$kind" 2>/dev/null || die "bad signature on $repo.$kind"
  done
)
cp "$ROOT/packages/photon-keyring/photon.gpg" "$out/photon.gpg"
cp "$ROOT/ci/bootstrap.sh" "$out/photon-bootstrap.sh"
msg "Repository '$repo' ($channel)"; ls -l "$out"
