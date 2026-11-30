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
# Fedora's shim, as the AUR package shim-signed pins it (2026-07-31).
shim_ver=16.1-7
shim_sha512=642f7bd66f9d420fed5d5686d968a2065af445b4e7ba3d27a0a4f5852aefadd1835c485968e7bdc7cea5f377095bd3efcc8636837e3059a19cfab1c777e218f0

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

# Secure Boot (D-19, part 2, ci/iso-shim.sh): shim in front of systemd-boot.
# PHOTON_ISO_SHIM=0 builds the medium without it.
mkarchiso=mkarchiso
if [[ ${PHOTON_ISO_SHIM:-1} != 0 ]]; then
  msg "Fetching shim (Fedora ${shim_ver}, signed by Microsoft)"
  command -v sbsign >/dev/null && command -v ukify >/dev/null || die "sbsign or ukify not found (pacman -S sbsigntools systemd-ukify)"
  shim=$work/shim; mkdir -p "$shim/rpm"
  curl -fsSL --retry 3 -o "$shim/shim.rpm" "https://kojipkgs.fedoraproject.org/packages/shim/${shim_ver%-*}/${shim_ver#*-}/x86_64/shim-x64-${shim_ver}.x86_64.rpm"
  echo "$shim_sha512  $shim/shim.rpm" | sha512sum -c - >/dev/null || die "the shim download does not match its pinned checksum"
  bsdtar -xf "$shim/shim.rpm" -C "$shim/rpm"
  cp "$shim/rpm/usr/lib/efi/shim/$shim_ver/EFI/fedora/shimx64.efi" "$shim/rpm/usr/lib/efi/shim/$shim_ver/EFI/fedora/mmx64.efi" "$shim/"
  sbverify --list "$shim/shimx64.efi" 2>/dev/null | grep -i 'subject\|issuer' | sed 's/^/  /' || true
  # A key for this medium only. Its certificate goes on the medium for the
  # user to enroll; the private half is deleted when the build ends.
  openssl req -new -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 \
    -subj "/CN=Photon Orchestrator live medium $ver/" \
    -addext 'extendedKeyUsage=codeSigning' \
    -keyout "$shim/mok.key" -out "$shim/mok.crt" 2>/dev/null
  # mkarchiso has no hook for this, so a copy of it gets two lines changed.
  # If a new archiso moves them, the build stops here instead of making a
  # medium without shim.
  mkarchiso=$work/mkarchiso
  sed -e "2i . '$ROOT/ci/iso-shim.sh'" \
      -e '/^_make_bootmode_uefi.systemd-boot() {/,/^}/ s|^    # Collect a list of files to calculate the required FAT image size|    photon_shim_hook\n&|' \
      -e '/^_make_bootmode_uefi.systemd-boot() {/,/^}/ s|^    _run_once _make_boot_on_fat|    [[ -n ${PHOTON_SHIM_DONE:-} ]] \|\| _run_once _make_boot_on_fat|' \
      "$(command -v mkarchiso)" > "$mkarchiso"
  chmod +x "$mkarchiso"
  [[ $(grep -c 'photon_shim_hook\|PHOTON_SHIM_DONE' "$mkarchiso") == 2 ]] || die "could not patch mkarchiso for shim (archiso changed); see ci/build-iso.sh"
  export PHOTON_SHIM_DIR=$shim
fi

msg "Building ISO version $ver"
PHOTON_ISO_VERSION=$ver "$mkarchiso" -v -w "$work/build" -o "$out" "$work/profile"
[[ -f ${shim:-}/mok.crt ]] && openssl x509 -in "$shim/mok.crt" -outform DER -out "$out/PHOTON-MOK.cer"

iso=$(ls "$out"/photon-orchestrator-*.iso | head -1)
[[ -f $iso ]] || die "no ISO produced"
cp "$work/build/iso/photon/pkglist.x86_64.txt" "$out/pkglist.txt" 2>/dev/null || true
( cd "$out" && sha256sum "$(basename "$iso")" > SHA256SUMS )
rm -rf "$work"
msg "Done"
ls -lh "$out"
