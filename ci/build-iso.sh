#!/usr/bin/bash
# Build the live ISO from the archiso profile in iso/.
#
#   ci/build-iso.sh <repo dir> <outdir>
#
# <repo dir> is a [photon] repository directory as made by ci/make-repo.sh for
# the stable channel (photon.db, packages, signatures, photon.gpg). The ISO is
# built from exactly those packages, so it tests this commit; the system inside
# it follows the published stable channel like any install.
#
# Runs as root in an Arch environment with the archiso package installed
# (in CI: a privileged archlinux container).
#
# Environment:
#   PHOTON_PKGVER           version in the ISO file name (default: computed)
#   PHOTON_ISO_ZSTD_LEVEL   squashfs compression level (default 15)
#   PHOTON_ISO_WORK         work directory (default: <outdir>/../iso-work)
. "$(dirname "$0")/lib.sh"

repo=$(realpath "${1:?usage: build-iso.sh <repo dir> <outdir>}")
out=$(realpath -m "${2:?outdir}")
[[ $EUID -eq 0 ]] || die "run as root"
[[ -f $repo/photon.db && -f $repo/photon.gpg ]] || die "$repo is not a stable-channel repository directory"
command -v mkarchiso >/dev/null || die "mkarchiso not found (pacman -S archiso)"
work=$(realpath -m "${PHOTON_ISO_WORK:-$out/../iso-work}")
ver=$(photon_pkgver)

msg "Trusting the repository key for this build"
pacman-key --init >/dev/null 2>&1
pacman-key --populate archlinux >/dev/null 2>&1
mapfile -t fprs < <(gpg --batch --show-keys --with-colons "$repo/photon.gpg" 2>/dev/null | awk -F: '$1=="pub"{want=1} $1=="fpr"&&want{print $10; want=0}')
[[ ${#fprs[@]} -gt 0 ]] || die "no key in $repo/photon.gpg"
pacman-key --add "$repo/photon.gpg" >/dev/null 2>&1
for f in "${fprs[@]}"; do pacman-key --lsign-key "$f" >/dev/null 2>&1; echo "  $f"; done

msg "Preparing the profile"
rm -rf "$work"; mkdir -p "$work/profile" "$out"
cp -a "$ROOT/iso/." "$work/profile/"
rm -f "$work/profile/README.md"
sed "s|@PHOTON_REPO_DIR@|$repo|g" "$work/profile/pacman.conf.in" > "$work/profile/pacman.conf"
rm "$work/profile/pacman.conf.in"
# Provider choices must be install targets (see providers.txt).
grep -v '^#' "$ROOT/packages/photon-desktop/providers.txt" >> "$work/profile/packages.x86_64"

# The medium carries the signed repository it was built from; photon-install
# installs from it, so an ISO always installs its own version.
install -d "$work/profile/airootfs/usr/share/photon/iso-repo"
cp "$repo"/*.pkg.tar.zst "$repo"/*.pkg.tar.zst.sig "$repo"/photon.db "$repo"/photon.db.sig \
   "$repo"/photon.files "$repo"/photon.files.sig "$work/profile/airootfs/usr/share/photon/iso-repo/"
du -sh "$work/profile/airootfs/usr/share/photon/iso-repo"

msg "Building ISO version $ver"
PHOTON_ISO_VERSION=$ver mkarchiso -v -w "$work/build" -o "$out" "$work/profile"

iso=$(ls "$out"/photon-orchestrator-*.iso | head -1)
[[ -f $iso ]] || die "no ISO produced"
cp "$work/build/iso/photon/pkglist.x86_64.txt" "$out/pkglist.txt" 2>/dev/null || true
( cd "$out" && sha256sum "$(basename "$iso")" > SHA256SUMS )
rm -rf "$work"
msg "Done"
ls -lh "$out"
