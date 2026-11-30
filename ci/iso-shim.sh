# Sourced into a patched copy of mkarchiso by ci/build-iso.sh (D-19, part 2).
# Makes the live medium start with Secure Boot on:
#
#   firmware -> shim (Fedora's, signed by Microsoft) as EFI/BOOT/BOOTx64.EFI
#            -> systemd-boot as EFI/BOOT/grubx64.efi (the name shim looks for),
#               signed with this build's own key
#            -> one unified kernel image per boot entry in EFI/Linux, signed
#               with the same key (a bare kernel has no SBAT section, and
#               shim refuses anything without one)
#
# The firmware trusts shim; shim trusts the build's key once the user has
# enrolled EFI/BOOT/PHOTON-MOK.cer in MokManager (mmx64.efi), which shim
# starts by itself when the loader is not trusted yet. With Secure Boot off
# the same files start without any enrollment.
#
# Needs: PHOTON_SHIM_DIR with shimx64.efi, mmx64.efi, mok.key, mok.crt;
# sbsign and ukify on the build host.
photon_shim_hook() {
  local d=${PHOTON_SHIM_DIR:?} b="${isofs_dir}/EFI/BOOT" conf name linux initrd options title rel n=0
  _msg_info "Photon: shim, signed systemd-boot and unified kernel images..."
  sbsign --key "$d/mok.key" --cert "$d/mok.crt" --output "$b/grubx64.efi" "$b/BOOTx64.EFI"
  install -m 0644 -- "$d/shimx64.efi" "$b/BOOTx64.EFI"
  install -m 0644 -- "$d/mmx64.efi" "$b/mmx64.efi"
  openssl x509 -in "$d/mok.crt" -outform DER -out "$b/PHOTON-MOK.cer"
  install -d -m 0755 -- "${isofs_dir}/EFI/Linux"
  for conf in "${isofs_dir}/loader/entries/"*.conf; do
    name=$(basename "$conf" .conf)
    title=$(sed -n 's/^title[[:space:]]\+//p' "$conf")
    linux=$(awk '$1 == "linux" { print $2 }' "$conf")
    initrd=$(awk '$1 == "initrd" { print $2 }' "$conf")
    options=$(sed -n 's/^options[[:space:]]\+//p' "$conf")
    [[ -f ${isofs_dir}${linux} && -f ${isofs_dir}${initrd} && -n $options ]] \
      || _msg_error "Photon: cannot turn boot entry '$conf' into a unified kernel image" 1
    rel=$(mktemp)
    # systemd-boot takes the menu title from here.
    printf 'ID=photon-orchestrator\nNAME="Photon Orchestrator"\nPRETTY_NAME="%s"\nVERSION_ID=%s\n' "$title" "${iso_version}" > "$rel"
    ukify build \
      --linux "${isofs_dir}${linux}" --initrd "${isofs_dir}${initrd}" \
      --cmdline "$options" --os-release "@$rel" \
      --stub "${pacstrap_dir}/usr/lib/systemd/boot/efi/linuxx64.efi.stub" \
      --secureboot-private-key "$d/mok.key" --secureboot-certificate "$d/mok.crt" \
      --output "${isofs_dir}/EFI/Linux/${name}.efi"
    rm -f -- "$rel" "$conf"
    n=$((n + 1))
  done
  (( n > 0 )) || _msg_error "Photon: no boot entries found" 1
  # The entries are the images now; the default is the first one.
  sed -i 's/^default .*/default 01-*/' "${isofs_dir}/loader/loader.conf"
  PHOTON_SHIM_DONE=1
  _msg_info "Photon: done ($n unified kernel images)."
}
