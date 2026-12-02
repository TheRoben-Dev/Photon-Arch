#!/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Unit test for packages/photon-boot/photon-rollback: the boot guard's
# counting, the Limine redirect and its reset, against a fake system in a
# temporary directory (no root, no snapper, no reboot).
#   ci/tests/rollback.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tool=$here/../../packages/photon-boot/photon-rollback
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/state" "$t/esp" "$t/efi" "$t/snaps"
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }

# Fakes: snapper prints two update pairs; systemctl and systemd-detect-virt.
cat > "$t/bin/snapper" <<'S'
#!/bin/bash
printf '%s\n' 'number	type	pre-number	date	description' \
  '0	single		2026-12-01 10:00:00	current' \
  '5	pre		2026-12-01 11:00:00	pacman -Syu' \
  '6	post	5	2026-12-01 11:05:00	steam' \
  '9	pre		2026-12-02 09:00:00	pacman -Syu' \
  '10	post	9	2026-12-02 09:04:00	linux-zen plasma-workspace'
S
printf '#!/bin/bash\necho "$@" >> %s/systemctl.log\n' "$t" > "$t/bin/systemctl"
printf '#!/bin/bash\nexit 1\n' > "$t/bin/systemd-detect-virt"
chmod +x "$t/bin/"*
mkdir -p "$t/etc"
for n in 9 10; do mkdir -p "$t/snaps/$n/snapshot/var/lib/pacman/local"; done
mkdir "$t/snaps/9/snapshot/var/lib/pacman/local/"{linux-zen-6.17.1.zen1-1,steam-1.0.0.83-1,oldthing-2-1}
mkdir "$t/snaps/10/snapshot/var/lib/pacman/local/"{linux-zen-6.17.2.zen1-1,steam-1.0.0.83-1,newthing-1.0-1}

cat > "$t/esp/limine.conf" <<'L'
timeout: 3
default_entry: 2
/+Photon Orchestrator
//linux-zen
    protocol: linux
    cmdline: root=UUID=x rootflags=subvol=/@
//linux-lts
    cmdline: root=UUID=x rootflags=subvol=/@
//Snapshots
///10 │ 2026-12-02 09:04
////linux-zen
    cmdline: root=UUID=x rootflags=subvol=/@/.snapshots/10/snapshot
///9 │ 2026-12-02 09:00
////linux-zen
    cmdline: root=UUID=x rootflags=subvol=/@/.snapshots/9/snapshot
////linux-lts
    cmdline: root=UUID=x rootflags=subvol=/@/.snapshots/9/snapshot
L
cp "$t/esp/limine.conf" "$t/limine.orig"
touch "$t/efi/LimineLastBootedEntry-abc"
echo "root=UUID=x rootflags=subvol=/@" > "$t/cmdline"

export PATH="$t/bin:$PATH" PHOTON_ROLLBACK_STATE=$t/state PHOTON_ROLLBACK_ESP=$t/esp \
  PHOTON_ROLLBACK_SNAPSHOTS=$t/snaps PHOTON_ROLLBACK_CMDLINE=$t/cmdline \
  PHOTON_ROLLBACK_BOOT_ID=$t/bootid PHOTON_ROLLBACK_EFIVARS=$t/efi
boot() { echo "$1" > "$t/bootid"; }
# guard-arm needs /etc/snapper/configs/root; run it through a copy that looks in $t.
sed "s|/etc/snapper/configs/root|$t/etc/root|" "$tool" > "$t/tool"; chmod +x "$t/tool"; touch "$t/etc/root"
rb() { "$t/tool" "$@"; }

check "show lists the changed packages" '[[ $(rb show 9 | wc -l) == 3 ]] && rb show 9 | grep -q "linux-zen *6.17.1.zen1-1 -> 6.17.2.zen1-1"'

boot A; rb guard-arm
check "arm records the pre snapshot of the newest update" '[[ $(sed -n s/^pre=//p "$t/state/pending") == 9 ]]'
rb guard-arm
check "a second transaction in the same boot keeps the armed state" '[[ $(sed -n s/^armed=//p "$t/state/pending") == A ]]'
boot B; rb guard-check
check "the first boot after the update is not counted yet" '[[ $(sed -n s/^fails=//p "$t/state/pending") == 0 ]]'
boot C; rb guard-check
check "boot B ended without a desktop: one failure" '[[ $(sed -n s/^fails=//p "$t/state/pending") == 1 ]] && [[ ! -s $t/systemctl.log ]]'
rb guard-check
check "running the check twice in one boot does not count twice" '[[ $(sed -n s/^fails=//p "$t/state/pending") == 1 ]]'
boot D; rb guard-check
check "second failure: reboot requested" 'grep -q reboot "$t/systemctl.log"'
check "pending cleared" '[[ ! -f $t/state/pending ]]'
check "default_entry points at snapshot 9 (7th visible entry: its kernel)" 'grep -q "^default_entry: 7$" "$t/esp/limine.conf"'
check "the Snapshots directory and entry 9 were opened" 'grep -q "^//+Snapshots" "$t/esp/limine.conf" && grep -q "^///+9 " "$t/esp/limine.conf"'
check "remembered Limine entry cleared" '[[ ! -e $t/efi/LimineLastBootedEntry-abc ]]'
check "old default saved on the ESP" 'grep -q "^default_entry: 2$" "$t/esp/photon-rollback/default-entry"'

# The snapshot boot puts the normal default back and leaves a notice.
echo "root=UUID=x rootflags=subvol=/@/.snapshots/9/snapshot" > "$t/cmdline"
sed "s|/run/photon-rollback|$t/run|g" "$t/tool" > "$t/tool2"; chmod +x "$t/tool2"
boot E; "$t/tool2" guard-check
check "snapshot boot restores default_entry: 2" 'grep -q "^default_entry: 2$" "$t/esp/limine.conf" && [[ ! -f $t/esp/photon-rollback/default-entry ]]'
check "snapshot boot writes the notice" 'grep -q "^reason=guard$" "$t/run/notice" && grep -q "^snapshot=9$" "$t/run/notice"'
echo "root=UUID=x rootflags=subvol=/@" > "$t/cmdline"

# A desktop that comes up disarms the guard.
cp "$t/limine.orig" "$t/esp/limine.conf"; : > "$t/systemctl.log"
boot F; rb guard-arm; boot G; rb guard-check
echo G > "$t/state/ok-G"
boot H; rb guard-check
check "a proven boot disarms" '[[ ! -f $t/state/pending ]] && [[ ! -s $t/systemctl.log ]]'

# No default_entry line at all: it goes above the first entry.
grep -v '^default_entry' "$t/limine.orig" > "$t/esp/limine.conf"; rm -rf "$t/esp/photon-rollback"
boot I; rb guard-arm; boot J; rb guard-check; boot K; rb guard-check; boot L; rb guard-check
check "missing default_entry is added before the entries" '[[ $(sed -n 1p "$t/esp/limine.conf") == "default_entry: 7" ]] && grep -q "^none$" "$t/esp/photon-rollback/default-entry"'

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; exit 1; }
