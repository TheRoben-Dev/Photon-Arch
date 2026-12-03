#!/usr/bin/bash
# Secure Boot with the computer's own keys, for ci/install-test.sh. Runs as
# root inside the installed system; the VM's firmware enforces Secure Boot and
# starts without keys (Setup Mode). One phase per boot:
#
#   sbsetup   photon-secureboot setup: keys, enrolled configuration, signed loader
#   sbverify  Secure Boot is on and the system booted; then everything that
#             rewrites limine.conf runs once more (kernel entries, snapshots,
#             the boot menu's Look); unsigned modules (NVIDIA DKMS) may load
#   sbagain   it still boots after that, with Secure Boot on
set -u
phase=${1:-}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
fail() { say "FAIL $phase: $*"; { photon-secureboot status; sbctl verify; } 2>&1 | dump; exit 1; }
sb_on() { [[ $(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | tr -d ' ') == 1 ]]; }
state() { photon-secureboot status 2>&1 | tr -s ' ' | tr '\n' '|' | cut -c1-400; }

case $phase in
sbsetup)
  say "INFO $phase: before: $(state)"
  sb_on && fail "Secure Boot is already on before the setup"
  photon-secureboot setup > /run/photon-sb.log 2>&1 || { tail -n 30 /run/photon-sb.log | dump; fail "photon-secureboot setup failed"; }
  tail -n 14 /run/photon-sb.log | dump
  photon-secureboot status | grep -q '^boot loader: signed' || fail "Limine is not signed"
  photon-secureboot status | grep -q '^fallback:    signed' || fail "the fallback loader is not signed"
  photon-secureboot status | grep -q '^setup mode:  no' || fail "the firmware is still in Setup Mode after enrolling"
  grep -q '#' /boot/limine.conf && grep -Eq '(kernel_path|path|module_path):.*#[0-9a-f]{32,}' /boot/limine.conf || fail "limine.conf has no file checksums"
  say "INFO $phase: after: $(state)" ;;
sbverify)
  sb_on || fail "Secure Boot is not on after the setup and a restart"
  say "INFO $phase: booted with Secure Boot on: $(state)"
  limine-update > /run/photon-sb.log 2>&1 || { tail -n 20 /run/photon-sb.log | dump; fail "limine-update failed with Secure Boot on"; }
  snapper --no-dbus -c root create -d "secure boot test" || fail "could not create a snapshot"
  limine-snapper-sync > /run/photon-sb2.log 2>&1 || { tail -n 20 /run/photon-sb2.log | dump; fail "limine-snapper-sync failed with Secure Boot on"; }
  photon-secureboot status | grep -q '^boot loader: signed' || fail "Limine is not signed after the entries were rewritten"
  photon-secureboot status | grep -q '^fallback:    signed' || fail "the fallback loader is not signed after the entries were rewritten"
  cmp -s /boot/EFI/limine/limine_x64.efi /boot/EFI/BOOT/BOOTX64.EFI || fail "the fallback loader is not a copy of the signed one"
  # Edits outside limine-update must re-enroll too, or the next boot stops at
  # "CHECKSUM MISMATCH FOR CONFIG FILE" (sbagain boots with this menu).
  if [[ -x /usr/lib/photon/photon-limine-theme ]]; then
    /usr/lib/photon/photon-limine-theme --look paper > /run/photon-sb3.log 2>&1 || { dump < /run/photon-sb3.log; fail "changing the boot menu's Look failed with Secure Boot on"; }
    grep -Eq '^wallpaper: .*#[0-9a-f]{128}$' /boot/limine.conf || fail "the boot menu wallpaper has no checksum, so Limine skips it under Secure Boot"
  fi
  photon-secureboot status | grep -q '^boot loader: signed' || fail "Limine is not signed after the Look changed"
  cmp -s /boot/EFI/limine/limine_x64.efi /boot/EFI/BOOT/BOOTX64.EFI || fail "the fallback loader was not updated after the Look changed"
  # NVIDIA's DKMS modules are not signed: the kernel must still load them.
  [[ $(cat /sys/module/module/parameters/sig_enforce 2>/dev/null) != Y ]] || fail "the kernel enforces module signatures; unsigned NVIDIA modules would not load"
  lockdown=$(cat /sys/kernel/security/lockdown 2>/dev/null || echo '[none]')
  [[ $lockdown == *'[none]'* ]] || fail "kernel lockdown is on under Secure Boot ($lockdown); unsigned modules would not load"
  say "INFO $phase: modules: sig_enforce=$(cat /sys/module/module/parameters/sig_enforce 2>/dev/null || echo n/a) lockdown=$lockdown" ;;
sbagain)
  sb_on || fail "Secure Boot is not on"
  say "INFO $phase: booted again after the boot entries and the boot menu's Look were rewritten: $(state)" ;;
*) fail "unknown phase" ;;
esac
say "PASS $phase"
