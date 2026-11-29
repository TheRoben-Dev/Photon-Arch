#!/usr/bin/bash
# Install from the live ISO to a virtual disk, unattended, then boot the
# installed system and wait for the desktop.
#
#   ci/install-test.sh <iso> <site dir> <outdir>
#
# <site dir> holds the channels as release tags (repo-stable, repo-testing,
# repo-dev), as made for the upgrade test. It is served over HTTP to the VM,
# so the install uses this commit's packages instead of the published ones.
# Arch packages come from the real mirrors.
#
# Leaves in <outdir>: install-serial.log, boot-serial.log, *.png,
# result.txt, serial-tail.txt. Needs KVM to finish in reasonable time.
#
# Environment: INSTALL_TIMEOUT (default 2400), BOOT_TIMEOUT (default 600),
#              VM_MEM (MiB, default 6144), VM_DISK (default 40G).
set -euo pipefail
iso=$(realpath "${1:?usage: install-test.sh <iso> <site dir> <outdir>}")
site=$(realpath "${2:?site dir}")
out=$(realpath -m "${3:?outdir}")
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
REPO_BASE_URL=http://10.0.2.2:$port
KERNEL_CMDLINE_EXTRA="console=tty0 console=ttyS0,115200"
C
)

# run_vm <serial log> <extra qemu args...>
run_vm() {
  local log=$1; shift
  : > "$log"
  qemu-system-x86_64 -name photon-install-test \
    -machine q35,accel=$accel -cpu $cpu -smp "$cpus" -m "${VM_MEM:-6144}" \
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
  local log=$1 ok=$2 bad=$3 timeout=$4 png=$5 start=$SECONDS n=0
  result=timeout
  while (( SECONDS - start < timeout )); do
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
    for f in "$out"/install-serial.log "$out"/boot-serial.log; do
      if [[ -f $f ]]; then tr -d '\r' < "$f" | grep -a '^PHOTON_\(INSTALL\|SMOKE\)_\(START\|OK\|INFO\|BOOT\|DONE\)' | cut -c1-400 || true; fi
    done
  } > "$out/result.txt"
  tr -d '\r' < "$2" | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\x1b[]P][^\x1b]*\x1b\\//g' | grep -av '^[[:space:]]*$' | tail -n 160 > "$out/serial-tail.txt" || true
  rm -f "$out/vars.fd" "$disk"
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
echo "    installed in ${install_took}s; packages served to the VM: $(grep -c 'GET .*\.pkg\.tar\.zst ' "$out/http.log" || true)"

echo "==> Stage 2: first boot of the installed system"
run_vm "$out/boot-serial.log" -no-reboot \
  -smbios "type=11,value=io.systemd.credential:photon.smoke=1"
wait_for "$out/boot-serial.log" 'PHOTON_SMOKE_DONE' 'PHOTON_SMOKE_FAIL_END' "${BOOT_TIMEOUT:-600}" boot.png
boot_took=$took
[[ $result == ok ]] && sleep 20
shot boot.png
stop_vm
finish first-boot "$out/boot-serial.log"
