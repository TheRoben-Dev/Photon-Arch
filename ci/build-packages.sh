#!/usr/bin/bash
# Build, check and sign every package into <outdir>.
#
#   ci/build-packages.sh <outdir>
#
# Environment:
#   PHOTON_PKGVER, PHOTON_BUILD_ID  override the computed version / build id
#   PHOTON_CI_TEST_MIGRATION=1      add a test migration (CI upgrade test only)
#   BUILD_USER                      unprivileged user that runs makepkg (default: builder)
#
# Runs as root in a fresh Arch container, so each CI run is a clean build
# environment. makepkg itself runs as BUILD_USER; signing happens afterwards
# as root, so the key is never readable by the build.
. "$(dirname "$0")/lib.sh"

out=$(realpath -m "${1:?usage: build-packages.sh <outdir>}")
: "${GNUPGHOME:?run ci/setup-signing.sh first}"
fpr=$(<"$GNUPGHOME/photon-fpr")
user=${BUILD_USER:-builder}
pkgver=$(photon_pkgver)
build_id=$(photon_build_id)
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
chmod 755 "$work"
install -d -o "$user" "$work/dest"

msg "Building version $pkgver (build $build_id)"
status=0
for pkg in "${PACKAGES[@]}"; do
  msg "$pkg"
  cp -r "$ROOT/packages/$pkg" "$work/$pkg"
  cp "$ROOT/LICENSE" "$work/$pkg/LICENSE"
  # photon-ui generates its QML tokens from the theme's copy of Nightgrid's tokens.
  if [[ $pkg == photon-ui ]]; then
    cp "$ROOT/packages/photon-theme/tokens.json" "$work/$pkg/tokens.json"
    cp "$ROOT/packages/photon-theme/dossier.json" "$work/$pkg/dossier.json"
    tar -C "$work/$pkg" --sort=name --owner=0 --group=0 --mtime='2026-01-01' -cf "$work/$pkg/qml.tar" qml wallpaper desk widgets
  fi
  # photon-theme ships the launcher's QML package (generate.py copies it in).
  if [[ $pkg == photon-theme ]]; then
    tar -C "$work/$pkg" --sort=name --owner=0 --group=0 --mtime='2026-01-01' -cf "$work/$pkg/launcher.tar" launcher
  fi
  # Compiled packages (photon-kcms) need their build tools; the others have none.
  mapfile -t mdeps < <(cd "$ROOT/packages/$pkg" && PHOTON_PKGVER="$pkgver" bash -c 'source PKGBUILD >/dev/null 2>&1; printf "%s\n" "${makedepends[@]}"' | sed '/^$/d')
  if (( ${#mdeps[@]} )); then
    echo "-- makedepends: ${mdeps[*]}"
    pacman -S --needed --noconfirm "${mdeps[@]}" >/dev/null || die "could not install makedepends for $pkg"
  fi
  # photon-guide reads the user guide straight from docs/guide.
  if [[ $pkg == photon-guide ]]; then
    tar -C "$ROOT/docs" --sort=name --owner=0 --group=0 --mtime='2026-01-01' --exclude='guide/img' -cf "$work/$pkg/guide.tar" guide
  fi
  [[ $pkg == photon-kcms || $pkg == photon-control-center || $pkg == photon-welcome || $pkg == photon-guide ]] && tar -C "$work/$pkg" --sort=name --owner=0 --group=0 --mtime='2026-01-01' -cf "$work/$pkg/src.tar" src
  if [[ $pkg == photon-migrate ]]; then
    if [[ ${PHOTON_CI_TEST_MIGRATION:-0} == 1 ]]; then
      cat > "$work/$pkg/migrations/system/9999-ci-test.sh" <<'M'
#!/usr/bin/bash
# CI only: proves that an update delivers and runs a new migration.
set -euo pipefail
echo ran >> "${PHOTON_STATE_DIR:-/var/lib/photon}/ci-test-migration"
M
      chmod +x "$work/$pkg/migrations/system/9999-ci-test.sh"
    fi
    tar -C "$work/$pkg" --sort=name --owner=0 --group=0 --mtime='2026-01-01' -cf "$work/$pkg/migrations.tar" migrations
  fi
  chown -R "$user" "$work/$pkg"
  (
    cd "$work/$pkg"
    # -d: the packages depend on each other; build tools were installed above.
    runuser -u "$user" -- env PHOTON_PKGVER="$pkgver" PHOTON_BUILD_ID="$build_id" \
      PKGDEST="$work/dest" PKGEXT=.pkg.tar.zst makepkg --force --nodeps --noconfirm --nosign
    echo "-- namcap PKGBUILD"
    PHOTON_PKGVER="$pkgver" namcap PKGBUILD | tee "$work/namcap-$pkg.txt"
  )
  for f in "$work"/dest/"$pkg"-"$pkgver"-*.pkg.tar.zst; do
    echo "-- namcap $(basename "$f")"
    namcap "$f" | tee -a "$work/namcap-$pkg.txt"
    gpg --batch --yes --local-user "$fpr" --detach-sign --output "$f.sig" "$f"
    gpg --batch --verify "$f.sig" "$f" 2>/dev/null || die "signature check failed for $f"
    cp "$f" "$f.sig" "$out/"
  done
  # polkit's rules directory is root:polkitd (gid 102) mode 750 in the polkit
  # package, and a package that adds a rule must ship it the same way (as
  # Arch's own do); namcap calls any non-root group an error, and prints the
  # group by name once polkit is installed in the build container.
  # photon-claude-desktop links Debian's file names to files of its
  # dependencies (edk2-ovmf, virtiofsd), which the build container lacks.
  if grep ' E: ' "$work/namcap-$pkg.txt" | grep -vE 'File \(usr/share/polkit-1/rules\.d\) is owned by root:(102|polkitd)$' \
       | grep -qvE '^photon-claude-desktop E: Symlink \((usr/libexec/virtiofsd|usr/share/edk2/OVMF_(CODE|VARS)_4M\.fd)\) points to non-existing '; then
    echo "namcap reported errors for $pkg" >&2
    status=1
  fi
done
ls -l "$out"
exit $status
