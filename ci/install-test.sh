#!/usr/bin/bash
# Install from the live ISO to a virtual disk, unattended, boot the installed
# system and wait for the desktop, then break an update and roll it back
# through a snapshot boot (ci/vm/rollback.sh).
#
#   ci/install-test.sh <iso> <site dir> <outdir>
#
# The install takes the Photon packages from the ISO itself, like a real
# install; Arch packages come from the real mirrors. <site dir> holds the
# channels as release tags (repo-stable, repo-testing, repo-dev), as made for
# the upgrade test. It is served over HTTP to the VM (port 8037, also named
# in ci/vm/rollback.sh) and provides the update for the rollback test.
#
# Leaves in <outdir>: *-serial.log, *.png,
# result.txt, serial-tail.txt. Needs KVM to finish in reasonable time.
#
# Environment: INSTALL_TIMEOUT (default 2400), BOOT_TIMEOUT (default 600),
#              VM_MEM (MiB, default 6144), VM_DISK (default 40G).
set -euo pipefail
iso=$(realpath "${1:?usage: install-test.sh <iso> <site dir> <outdir>}")
site=$(realpath "${2:?site dir}")
out=$(realpath -m "${3:?outdir}")
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
[[ -d $site/repo-stable ]] || { echo "$site has no repo-stable" >&2; exit 2; }

code=; vars=
for c in /usr/share/OVMF/OVMF_CODE_4M.fd:/usr/share/OVMF/OVMF_VARS_4M.fd \
         /usr/share/edk2/x64/OVMF_CODE.4m.fd:/usr/share/edk2/x64/OVMF_VARS.4m.fd \
         /usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd; do
  if [[ -f ${c%%:*} && -f ${c##*:} ]]; then code=${c%%:*}; vars=${c##*:}; break; fi
done
[[ -n $code ]] || { echo "OVMF firmware not found" >&2; exit 2; }
# One set of UEFI variables for all boots, like a real machine: the boot
# entry the installer registers must still be there afterwards.
cp "$vars" "$out/vars.fd"

if [[ -r /dev/kvm && -w /dev/kvm ]]; then accel=kvm; cpu=host; else accel=tcg; cpu=max; fi
cpus=$(n=$(nproc); echo $(( n > 4 ? 4 : n )))
disk=$out/disk.qcow2
qemu-img create -q -f qcow2 "$disk" "${VM_DISK:-40G}"

port=8037
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$site" > "$out/http.log" 2>&1 &
hpid=$!
qpid=
trap 'kill $hpid ${qpid:-} 2>/dev/null || true' EXIT

# Passed to the VM as systemd credentials (SMBIOS type 11).
config=$(cat <<C
DISK=/dev/vda
WIPE=yes
HOSTNAME=photon-ci
USERNAME=tester
PASSWORD=tester
AUTOLOGIN=yes
KERNEL_CMDLINE_EXTRA="console=tty0 console=ttyS0,115200"
C
)

# run_vm <serial log> <extra qemu args...>
run_vm() {
  local log=$1; shift
  : > "$log"
  qemu-system-x86_64 -name photon-install-test \
    -machine "q35,accel=$accel${machine_extra:-}" -cpu $cpu -smp "$cpus" -m "${VM_MEM:-6144}" \
    -drive if=pflash,format=raw,readonly=on,file="$code" \
    -drive if=pflash,format=raw,file="$out/vars.fd" \
    -drive if=virtio,format=qcow2,file="$disk",discard=unmap \
    -device virtio-vga -display none \
    -serial "file:$log" \
    -monitor "unix:$out/mon.sock,server,nowait" \
    -nic user,model=virtio-net-pci "$@" &
  qpid=$!
}
shot() { echo "screendump $out/$1 -f png" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true; }
stop_vm() { kill "$qpid" 2>/dev/null || true; wait "$qpid" 2>/dev/null || true; qpid=; rm -f "$out/mon.sock"; }

# wait_for <log> <ok pattern> <fail pattern> <timeout> <screenshot> -> sets $result
wait_for() {
  local log=$1 ok=$2 bad=$3 timeout=$4 png=$5 start=$SECONDS n=0 asked=0 pressed=
  result=timeout
  while (( SECONDS - start < timeout )); do
    # A script that has put something on screen asks for the picture itself.
    # A script that needs a real key press asks for it (QEMU's monitor).
    if [[ -z ${pressed:-} ]] && grep -aq 'PHOTON_TEST_PRESS ' "$log"; then
      pressed=$(grep -a -m1 -o 'PHOTON_TEST_PRESS [a-z_]*' "$log" | cut -d' ' -f2)
      echo "sendkey $pressed" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true
    fi
    if (( ! asked )) && grep -aq 'PHOTON_TEST_SHOT' "$log"; then asked=1; shot "$png"; cp -f "$out/$png" "$out/${png%.png}-asked.png" 2>/dev/null || true; fi
    if grep -aq "$ok" "$log"; then result=ok; break; fi
    if grep -aq "$bad" "$log"; then result=fail; break; fi
    if ! kill -0 "$qpid" 2>/dev/null; then result=qemu-exited; break; fi
    sleep 5; n=$((n + 1))
    if (( n % 12 == 0 )); then
      shot "$png"
      echo "    $((SECONDS - start))s: waiting ($(grep -ac . "$log") serial lines; last: $(tr -d '\r' < "$log" | grep -a 'PHOTON_' | tail -n1 | cut -c1-100))"
    fi
  done
  took=$((SECONDS - start))
}

finish() { # finish <stage> <log>
  {
    echo "stage=$1"
    echo "result=$result"
    echo "accel=$accel"
    echo "install_seconds=${install_took:-}"
    echo "boot_seconds=${boot_took:-}"
    # The installer's own steps, then each boot of the installed system.
    tr -d '\r' < "$out/install-serial.log" | grep -a '^PHOTON_INSTALL_\(START\|OK\|FAIL\)\|^PHOTON_INSTALL_INFO ==> [A-Z][a-z]* the \|^PHOTON_INSTALL_INFO ==> \(Partitioning\|Done\)' | cut -c1-200 || true
    # A failed installation: the end of the installer's own log.
    tr -d '\r' < "$out/install-serial.log" | sed -n '/^PHOTON_INSTALL_FAIL exit/,/^PHOTON_INSTALL_FAIL_END/p' | grep -av '^PHOTON_INSTALL_FAIL' | tail -n 35 | cut -c1-240 | sed 's/^/install-log: /' || true
    echo "${menu:-}"
    for f in "$out"/boot-serial.log "$out"/rollback-*-serial.log; do
      if [[ -f $f ]]; then
        echo "--- $(basename "$f" -serial.log)"
        tr -d '\r' < "$f" | grep -a 'PHOTON_SMOKE_\(OK\|INFO\|FAIL\)\|^PHOTON_TEST_' | sed 's/^.*PHOTON_SMOKE_OK/PHOTON_SMOKE_OK/' | cut -c1-300 || true
      fi
    done
  } > "$out/result.txt"
  tr -d '\r' < "$2" | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\x1b[]P][^\x1b]*\x1b\\//g' | grep -av '^[[:space:]]*$' | tail -n 160 > "$out/serial-tail.txt" || true
  rm -f "$out/vars.fd" "$out/script.cred" "$disk"
  echo "==> $1: $result"
  [[ $result == ok ]]
}

echo "==> Stage 1: unattended install (accel=$accel)"
run_vm "$out/install-serial.log" -cdrom "$iso" -boot d -no-reboot \
  -smbios "type=11,value=io.systemd.boot.kernel-cmdline-extra=console=tty0 console=ttyS0,,115200" \
  -smbios "type=11,value=io.systemd.credential.binary:photon.autoinstall=$(printf '%s\n' "$config" | base64 -w0)"
wait_for "$out/install-serial.log" 'PHOTON_INSTALL_OK' 'PHOTON_INSTALL_FAIL_END' "${INSTALL_TIMEOUT:-2400}" install.png
install_took=$took
shot install.png
if [[ $result == ok ]]; then
  # The installer powers the VM off; give it a moment to flush the disk.
  for _ in $(seq 60); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
fi
stop_vm
[[ $result == ok ]] || { finish install "$out/install-serial.log"; exit 1; }
echo "    installed in ${install_took}s"

echo "==> Stage 2: first boot of the installed system"
run_vm "$out/boot-serial.log" -no-reboot \
  -smbios "type=11,value=io.systemd.credential:photon.smoke=1"
# The boot menu shows for 3 seconds. Sample the screen while it does and keep
# the frame that matches the Nightgrid palette best (reported, not enforced:
# the timing depends on the firmware).
menu="boot-menu: no frame captured"
for i in $(seq 14); do
  echo "screendump $out/menu-$i.ppm" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true
  sleep 0.5
done
best=0
for f in "$out"/menu-*.ppm; do
  [[ -s $f ]] || continue
  line=$(python3 "$here/check-theme.py" "$f" "$here/../packages/photon-theme/tokens.json" 2>/dev/null | head -n1) || true
  pct=$(sed -n 's/.* bg-0=\([0-9]*\).*/\1/p' <<<"$line"); pct=${pct:-0}   # black firmware frames score 0 here
  if (( pct >= best )); then best=$pct; menu="boot-menu: $(basename "$f" .ppm) $line"; fi
done
rm -f "$out"/menu-*.ppm
echo "    $menu"
wait_for "$out/boot-serial.log" 'PHOTON_SMOKE_DONE' 'PHOTON_SMOKE_FAIL_END' "${BOOT_TIMEOUT:-600}" boot.png
boot_took=$took
[[ $result == ok ]] && sleep 20
shot boot.png
# Stopping the VM here is a power cut, about 20 seconds after the desktop
# came up, and it is meant to be one: what the first boot wrote has to
# survive it (D-39). The power button is no use here; Plasma takes it and asks.
stop_vm
[[ $result == ok ]] || { finish first-boot "$out/boot-serial.log"; exit 1; }

# Stage 3 starts each packaged app (ci/vm/apps.sh). Stages 4 to 6: a broken
# update is rolled back through a snapshot boot.
# ci/vm/rollback.sh runs inside the VM, one phase per boot; the VM powers
# itself off after each phase.
# The script travels as a second SMBIOS credential, read from a file so its
# length and characters need no quoting.
n=3
for spec in theme:theme.sh files:theme.sh launcher:theme.sh gtk:theme.sh icons:theme.sh looks:theme.sh curtain:theme.sh lockkeys:theme.sh widgets:theme.sh apps:apps.sh claude:claude.sh integrations:integrations.sh airplay:airplay.sh gamemode:gamemode.sh update:rollback.sh restore:rollback.sh verify:rollback.sh; do
  phase=${spec%%:*}
  printf 'io.systemd.credential.binary:photon.smoke-script=%s' "$(base64 -w0 "$here/vm/${spec##*:}")" > "$out/script.cred"
  echo "==> Stage $n: phase '$phase' (ci/vm/${spec##*:})"
  log=$out/rollback-$phase-serial.log
  run_vm "$log" -no-reboot \
    -smbios "type=11,value=io.systemd.credential:photon.smoke=$phase" \
    -smbios "type=11,path=$out/script.cred"
  # The boot splash is only on screen for the first seconds of a boot.
  if [[ $phase == theme ]]; then
    ( for t in 03 05 07 09 11 13 15 17 20 24 28 36; do
        sleep $(( 10#$t - ${prev:-0} )); prev=$((10#$t))
        echo "screendump $out/splash-$t.ppm" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true
      done ) &
    splash_pid=$!
  fi
  wait_for "$log" 'PHOTON_SMOKE_DONE' 'PHOTON_SMOKE_FAIL_END' "${BOOT_TIMEOUT:-600}" "rollback-$phase.png"
  if [[ $result == ok ]] && ! grep -aq "PHOTON_TEST_PASS $phase" "$log"; then result=script-did-not-run; fi
  if [[ $phase == theme ]]; then
    # Which colours each early frame holds (reported): the splash is bg-0
    # almost everywhere, with a little text-0, cyan and magenta.
    wait "$splash_pid" 2>/dev/null || true
    for f in "$out"/splash-*.ppm; do
      [[ -s $f ]] || continue
      echo "    $(basename "$f" .ppm): $(python3 "$here/check-theme.py" "$f" "$here/../packages/photon-theme/tokens.json" 2>/dev/null | head -n1 | cut -c1-200)"
    done
    # Keep one as a picture: the first frame that is nearly all bg-0 with
    # some white in it (the name). The active segment pulses, so its colour
    # is not in every frame.
    for f in "$out"/splash-*.ppm; do
      [[ -s $f ]] || continue
      if python3 "$here/check-theme.py" "$f" "$here/../packages/photon-theme/tokens.json" 2>/dev/null | head -n1 | grep -q ' bg-0=9[5-9]\..*text-0=0\.0*[1-9]'; then
        if command -v magick >/dev/null; then magick "$f" "$out/splash.png" 2>/dev/null || true
        elif command -v convert >/dev/null; then convert "$f" "$out/splash.png" 2>/dev/null || true
        else python3 - "$f" "$out/splash.png" <<'PY' || true
import struct, sys, zlib
d = open(sys.argv[1], "rb").read()
parts = d.split(None, 4)[:4]
w, h = int(parts[1]), int(parts[2])
px = d[len(d) - w * h * 3:]
def chunk(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
raw = b"".join(b"\x00" + px[y * w * 3:(y + 1) * w * 3] for y in range(h))
open(sys.argv[2], "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))
PY
        fi
        break
      fi
    done
    rm -f "$out"/splash-*.ppm
  fi
  shot "rollback-$phase.png"
  # The picture the script asked for wins over one taken while the VM powers off.
  [[ -s $out/rollback-$phase-asked.png ]] && mv -f "$out/rollback-$phase-asked.png" "$out/rollback-$phase.png"
  if [[ $result == ok ]]; then
    for _ in $(seq 45); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
  fi
  stop_vm
  [[ $result == ok ]] || { finish "rollback-$phase" "$log"; exit 1; }
  n=$((n + 1))
done
# Secure Boot with own keys (D-19 part 1, ci/vm/secureboot.sh). Same disk and
# UEFI variables, but firmware that enforces Secure Boot; the variables hold
# no keys, which is Setup Mode. Reported, not enforced, until it has been
# seen to pass: a failure here does not fail the job.
sbcode=
for c in /usr/share/OVMF/OVMF_CODE_4M.secboot.fd /usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd; do
  [[ -f $c ]] && { sbcode=$c; break; }
done
if [[ -n $sbcode ]]; then
  keep=$result; code=$sbcode; sb=ok
  machine_extra=,smm=on
  for phase in sbsetup sbverify sbagain; do
    printf 'io.systemd.credential.binary:photon.smoke-script=%s' "$(base64 -w0 "$here/vm/secureboot.sh")" > "$out/script.cred"
    echo "==> Stage $n: phase '$phase' (ci/vm/secureboot.sh, not enforced)"
    log=$out/rollback-$phase-serial.log
    run_vm "$log" -no-reboot -global driver=cfi.pflash01,property=secure,value=on \
      -smbios "type=11,value=io.systemd.credential:photon.smoke=$phase" \
      -smbios "type=11,path=$out/script.cred"
    wait_for "$log" 'PHOTON_SMOKE_DONE' 'PHOTON_SMOKE_FAIL_END' "${BOOT_TIMEOUT:-600}" "rollback-$phase.png"
    if [[ $result == ok ]] && ! grep -aq "PHOTON_TEST_PASS $phase" "$log"; then result=script-did-not-run; fi
    shot "rollback-$phase.png"
    if [[ $result == ok ]]; then
      for _ in $(seq 45); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
    fi
    stop_vm
    n=$((n + 1))
    [[ $result == ok ]] || { sb="$phase: $result"; break; }
  done
  echo "secureboot=$sb" | tee "$out/secureboot-result.txt"
  result=$keep
else
  echo "secureboot=skipped (no Secure Boot firmware on this host)" | tee "$out/secureboot-result.txt"
fi
finish rollback "$out/rollback-verify-serial.log"
