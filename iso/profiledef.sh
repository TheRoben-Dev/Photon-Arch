#!/usr/bin/env bash
# shellcheck disable=SC2034
# archiso profile for the Photon Orchestrator live medium.
# Built by ci/build-iso.sh, which fills in pacman.conf and the version.

iso_name="photon-orchestrator"
iso_label="PHOTON_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Photon Orchestrator <https://github.com/TheRoben-Dev/Photon-Arch>"
iso_application="Photon Orchestrator live medium"
iso_version="${PHOTON_ISO_VERSION:-$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)}"
install_dir="photon"
buildmodes=('iso')
# UEFI only (D-19).
bootmodes=('uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' "${PHOTON_ISO_ZSTD_LEVEL:-15}" '-b' '1M')
