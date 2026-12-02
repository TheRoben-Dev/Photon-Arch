#!/usr/bin/bash
# Rollback scenario for ci/install-test.sh. It runs as root inside the
# installed system, started by photon-smoke once the desktop is up, with the
# phase as its argument. One phase per boot:
#
#   update   switch to the testing channel and update (snap-pac takes a pre
#            and a post snapshot), break the desktop on purpose, then make
#            the boot menu start the pre-update snapshot next time
#            (photon-rollback boot, the boot guard's own code path)
#   restore  running from that read-only snapshot: restore it
#   verify   normal boot again: the system is the pre-update one and works
#
# Lines for the test log go to the serial port with the prefix PHOTON_TEST_.
set -u
phase=${1:-}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
fail() { say "FAIL $phase: $*"; exit 1; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
state=/boot/photon-ci-test          # on the ESP: survives the rollback of /
conf=/boot/limine.conf
version() { pacman -Q photon-release | cut -d' ' -f2; }
snapshots() { snapper --no-dbus -c root list --columns number,type,description | tr -d '│|' | tail -n +3; }
in_snapshot() { grep -Eq 'rootflags=[^ ]*/[0-9]+/snapshot' /proc/cmdline; }

case $phase in
update)
  in_snapshot && fail "booted from a snapshot, expected the normal system"
  mkdir -p "$state"
  before=$(version); echo "$before" > "$state/version-before"
  # The update comes from the test site that the host serves.
  mkdir -p /etc/photon; echo "http://10.0.2.2:8037" > /etc/photon/repo-base-url
  photon-channel set testing > /dev/null || fail "could not switch channel"
  pacman -Syu --noconfirm > /run/photon-test-update.log 2>&1 || { tail -n 40 /run/photon-test-update.log | dump; fail "pacman -Syu failed"; }
  after=$(version)
  [[ $(vercmp "$after" "$before") == 1 ]] || fail "no update arrived ($before -> $after)"
  pre=$(snapshots | awk '$2 == "pre" { n = $1 } END { print n }')
  post=$(snapshots | awk '$2 == "post" { n = $1 } END { print n }')
  [[ -n $pre && -n $post ]] || { snapshots | dump; fail "no pre/post snapshot around the update"; }
  echo "$pre" > "$state/pre"
  say "INFO updated $before -> $after, snapshots pre=$pre post=$post"
  # The "broken update": no compositor, so no desktop on a normal boot.
  mv /usr/bin/kwin_wayland /usr/bin/kwin_wayland.broken || fail "could not break the desktop"
  limine-snapper-sync > /run/photon-test-sync.log 2>&1 || { dump < /run/photon-test-sync.log; fail "limine-snapper-sync failed"; }
  grep -n '^[[:space:]]*/' "$conf" | dump
  # The boot guard armed itself after the update (zzz-photon-boot-guard.hook).
  armed=$(sed -n 's/^pre=//p' /var/lib/photon/boot-guard/pending 2>/dev/null)
  [[ $armed == "$pre" ]] || { photon-rollback guard status | dump; fail "boot guard armed with '$armed', expected $pre"; }
  photon-rollback show "$pre" | head -n 5 | dump
  grep '^default_entry:' "$conf" > "$state/default-entry" || true
  # Start the pre-update snapshot next time: what the guard does after two
  # failed boots, and what a person does with "photon-rollback boot".
  photon-rollback boot "$pre" > /dev/null || fail "photon-rollback boot $pre failed"
  say "INFO next boot: $(grep '^default_entry:' "$conf") (snapshot $pre)"
  ;;
restore)
  pre=$(cat "$state/pre" 2>/dev/null)
  in_snapshot || { cut -c1-200 /proc/cmdline | dump; fail "not booted from a snapshot"; }
  grep -q "/$pre/snapshot" /proc/cmdline || fail "booted from another snapshot than $pre"
  [[ $(version) == "$(cat "$state/version-before")" ]] || fail "snapshot has version $(version)"
  say "INFO running from snapshot $pre: $(findmnt -no FSTYPE,OPTIONS / | cut -c1-80)"
  # photon-boot-guard.service put the normal boot entry back and left a notice.
  grep -q '^reason=manual$' /run/photon-rollback/notice 2>/dev/null || fail "no snapshot notice from photon-boot-guard"
  [[ ! -f /boot/photon-rollback/default-entry ]] || fail "the boot guard did not put the default entry back"
  [[ $(grep '^default_entry:' "$conf") == "$(cat "$state/default-entry")" ]] || fail "default entry is $(grep '^default_entry:' "$conf"), expected $(cat "$state/default-entry")"
  # The restore tool asks on the terminal: r = restore this snapshot, then a
  # description for the backup of the current system, then whether to
  # reboot. "n": the test powers the VM off itself, after reporting.
  { echo r; echo r; echo rollback-test; yes n; } | timeout 300 limine-snapper-sync --restore --no-mutex > /run/photon-test-restore.log 2>&1
  rc=$?
  sed 's/\x1b\[[0-9;]*[A-Za-z]//g' /run/photon-test-restore.log | grep -v '^[[:space:]]*$' | tail -n 25 | dump
  # Back to the normal default entry.
  old=$(cat "$state/default-entry" 2>/dev/null); old=${old:-default_entry: 2}
  sed -i "s/^default_entry:.*/$old/" "$conf"
  grep -n '^[[:space:]]*/\|^default_entry' "$conf" | head -n 12 | dump
  [[ $rc -eq 0 || $rc -eq 141 ]] || fail "restore exited with $rc"
  say "INFO restored snapshot $pre"
  ;;
verify)
  in_snapshot && fail "still booted from a snapshot"
  findmnt -no OPTIONS / | grep -q 'subvol=/@$\|subvol=/@,' || fail "root is not the @ subvolume: $(findmnt -no OPTIONS /)"
  [[ $(version) == "$(cat "$state/version-before")" ]] || fail "version is $(version), expected $(cat "$state/version-before")"
  [[ -x /usr/bin/kwin_wayland && ! -e /usr/bin/kwin_wayland.broken ]] || fail "the broken desktop is still there"
  # The snapshot was taken after the switch to testing and before the
  # packages changed, so that is the state that comes back.
  [[ $(photon-channel get) == testing ]] || fail "channel is $(photon-channel get), expected testing"
  say "INFO rolled back: version $(version), channel $(photon-channel get), root $(findmnt -no SOURCE /)"
  snapshots | dump
  rm -rf "$state"
  ;;
*) fail "unknown phase '$phase'" ;;
esac
sync
say "PASS $phase"
