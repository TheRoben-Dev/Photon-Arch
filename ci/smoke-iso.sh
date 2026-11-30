#!/usr/bin/bash
# Boot the live ISO headless in QEMU (UEFI) and wait for the marker that
# photon-smoke writes to the serial port once KWin and plasmashell run
# for the live user.
#
#   ci/smoke-iso.sh <iso> <outdir>
#
# Uses KVM when /dev/kvm is usable, otherwise TCG (slow). Leaves in <outdir>:
# serial.log, screen.png (last screenshot), result.txt.
#
# Environment: SMOKE_TIMEOUT (seconds; default 900 with KVM, 3000 with TCG),
#              SMOKE_MEM (MiB, default 6144), SMOKE_CPUS (default: up to 4).
set -euo pipefail
iso=$(realpath "${1:?usage: smoke-iso.sh <iso> <outdir>}")
out=$(realpath -m "${2:?outdir}")
mkdir -p "$out"

code=; vars=
for c in /usr/share/OVMF/OVMF_CODE_4M.fd:/usr/share/OVMF/OVMF_VARS_4M.fd \
         /usr/share/edk2/x64/OVMF_CODE.4m.fd:/usr/share/edk2/x64/OVMF_VARS.4m.fd \
         /usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd; do
  if [[ -f ${c%%:*} && -f ${c##*:} ]]; then code=${c%%:*}; vars=${c##*:}; break; fi
done
[[ -n $code ]] || { echo "OVMF firmware not found" >&2; exit 2; }
cp "$vars" "$out/vars.fd"
# SMOKE_SECUREBOOT=<certificate, DER>: boot with Secure Boot enforced. The
# firmware gets Microsoft's keys (which trust shim) and the medium's own
# certificate as an enrolled machine owner key, i.e. the state after the user
# has been through MokManager once. MokManager's screens are not tested.
machine_extra=; sb_args=()
if [[ -n ${SMOKE_SECUREBOOT:-} ]]; then
  sbcode=; msvars=
  for c in /usr/share/OVMF/OVMF_CODE_4M.secboot.fd:/usr/share/OVMF/OVMF_VARS_4M.ms.fd \
           /usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd:/usr/share/edk2/x64/OVMF_VARS.4m.fd; do
    if [[ -f ${c%%:*} && -f ${c##*:} ]]; then sbcode=${c%%:*}; msvars=${c##*:}; break; fi
  done
  [[ -n $sbcode ]] || { echo "no Secure Boot firmware on this host" >&2; exit 2; }
  command -v virt-fw-vars >/dev/null || { echo "virt-fw-vars not found (pip install virt-firmware)" >&2; exit 2; }
  openssl x509 -inform DER -in "$SMOKE_SECUREBOOT" -out "$out/mok.pem"
  virt-fw-vars --input "$msvars" --output "$out/vars.fd" --secure-boot \
    --add-mok 605dab50-e046-4300-abb6-3dd810dd8b23 "$out/mok.pem" > "$out/virt-fw-vars.log" 2>&1 \
    || { cat "$out/virt-fw-vars.log" >&2; exit 2; }
  code=$sbcode; machine_extra=,smm=on
  sb_args=(-global driver=cfi.pflash01,property=secure,value=on)
fi

if [[ -r /dev/kvm && -w /dev/kvm ]]; then accel=kvm; cpu=host; timeout=${SMOKE_TIMEOUT:-900}
else accel=tcg; cpu=max; timeout=${SMOKE_TIMEOUT:-3000}; fi
cpus=${SMOKE_CPUS:-$(n=$(nproc); echo $(( n > 4 ? 4 : n )))}
echo "==> QEMU: accel=$accel cpus=$cpus mem=${SMOKE_MEM:-6144}M timeout=${timeout}s"
: > "$out/serial.log"

qemu-system-x86_64 -name photon-smoke \
  -machine "q35,accel=$accel$machine_extra" "${sb_args[@]}" -cpu $cpu -smp "$cpus" -m "${SMOKE_MEM:-6144}" \
  -drive if=pflash,format=raw,readonly=on,file="$code" \
  -drive if=pflash,format=raw,file="$out/vars.fd" \
  -cdrom "$iso" -boot d \
  -smbios "type=11,value=io.systemd.boot.kernel-cmdline-extra=console=tty0 console=ttyS0,,115200" \
  -device virtio-vga -display none \
  -serial "file:$out/serial.log" \
  -monitor "unix:$out/mon.sock,server,nowait" \
  -nic user,model=virtio-net-pci -no-reboot &
qpid=$!
trap 'kill $qpid 2>/dev/null || true' EXIT

shot() { echo "screendump $out/screen.png -f png" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true; }

start=$SECONDS; result=timeout; n=0
while (( SECONDS - start < timeout )); do
  if ! kill -0 $qpid 2>/dev/null; then result=qemu-exited; break; fi
  if grep -q 'PHOTON_SMOKE_DONE' "$out/serial.log"; then result=ok; break; fi
  if grep -q 'PHOTON_SMOKE_FAIL_END' "$out/serial.log"; then result=fail; break; fi
  sleep 5; n=$((n + 1))
  (( n % 12 == 0 )) && { shot; echo "    $((SECONDS - start))s: waiting ($(grep -c . "$out/serial.log") serial lines)"; }
done
took=$((SECONDS - start))
# Let the desktop finish painting, and the info lines arrive, before the screenshot.
[[ $result == ok ]] && sleep $([[ $accel == kvm ]] && echo 30 || echo 120)
shot
# A second, uncompressed screenshot for the palette check below.
echo "screendump $out/screen.ppm" | socat - "UNIX-CONNECT:$out/mon.sock" >/dev/null 2>&1 || true
sleep 2
kill $qpid 2>/dev/null || true
rm -f "$out/vars.fd" "$out/mon.sock"

echo "==> Serial log"
tr -d '\r' < "$out/serial.log" | grep -a 'PHOTON_SMOKE' || true
{
  echo "result=$result"
  echo "accel=$accel"
  echo "seconds=$took"
  tr -d '\r' < "$out/serial.log" | grep -a '^PHOTON_SMOKE_\(BOOT\|OK\|INFO\)' || true
} > "$out/result.txt"
# Does the desktop on screen use the Nightgrid palette? (Plasma running is
# not proof that the theme applied.)
theme=skipped
if [[ $result == ok ]]; then
  if python3 "$(dirname "$0")/check-theme.py" "$out/screen.ppm" "$(dirname "$0")/../packages/photon-theme/tokens.json" | tee "$out/theme.txt"; then
    theme=ok
  else
    theme=fail
  fi
  sed 's/^/theme: /' "$out/theme.txt" >> "$out/result.txt"
fi
rm -f "$out/screen.ppm"
echo "==> Result: $result after ${took}s ($accel), theme check: $theme"
# The readable end of the serial log, for the job log and for result.txt.
tr -d '\r' < "$out/serial.log" | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\x1b[]P][^\x1b]*\x1b\\//g' | grep -av '^[[:space:]]*$' | tail -n 60 > "$out/serial-tail.txt"
if [[ -n ${SMOKE_SECUREBOOT:-} ]]; then
  grep -q 'PHOTON_SMOKE_INFO secure-boot: on' "$out/serial.log" || { echo "==> Secure Boot was not on in the booted system"; echo "secureboot=not-on" >> "$out/result.txt"; exit 1; }
  echo "secureboot=on" >> "$out/result.txt"
fi
[[ $result == ok && $theme == ok ]] || exit 1
