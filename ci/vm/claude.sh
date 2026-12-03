#!/usr/bin/bash
# Claude desktop app check for ci/install-test.sh (D-49). Runs as root inside
# the installed system once the desktop is up: installs photon-claude-desktop
# from the test site, lets it fetch Anthropic's app, starts Claude in the
# desktop user's Plasma Wayland session and takes the phase screenshot.
#
# Reported, not enforced (the phase always passes): it downloads from
# Anthropic, whose servers this test must not depend on (D-32).
#   PHOTON_TEST_INFO claude: ...
set -u
phase=${1:-claude}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
info() { say "INFO claude: $*"; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
done_() { say "PASS $phase"; exit 0; }

user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
envfile=/run/photon-test-env
tr '\0' '\n' < "/proc/$(pgrep -u "$user" -x plasmashell | head -n1)/environ" 2>/dev/null \
  | grep -E '^(DISPLAY|WAYLAND_DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_[A-Z_]+|LANG|LC_[A-Z]+|HOME|USER|PATH|QT_[A-Z_]+|KDE_[A-Z_]+)=' > "$envfile"
as_user() { local -a vars; mapfile -t vars < "$envfile"; runuser -u "$user" -- env -i "${vars[@]}" "$@"; }

site=http://10.0.2.2:8037/repo-stable
pkg=$(curl -fsS "$site/" | grep -o 'photon-claude-desktop-[0-9][^"<>]*-x86_64\.pkg\.tar\.zst' | head -n1)
[[ -n $pkg ]] || { info "no photon-claude-desktop on the test site"; done_; }
t0=$SECONDS
pacman -U --noconfirm "$site/$pkg" > /run/photon-test-claude-pacman.log 2>&1 || { tail -n 20 /run/photon-test-claude-pacman.log | dump; info "pacman -U failed"; done_; }
info "installed $pkg in $((SECONDS - t0))s"
grep -a 'Claude downloads\|beta' /run/photon-test-claude-pacman.log | dump

# post_install started the download in the background; wait for it.
t0=$SECONDS
timeout 600 systemctl start photon-claude-desktop-update.service
info "update service: $(systemctl show -P Result photon-claude-desktop-update.service) after $((SECONDS - t0))s; $(photon-claude-desktop status 2>&1 | head -n1)"
journalctl -u photon-claude-desktop-update.service -o cat --no-pager | tail -n 6 | dump
info "timer: $(systemctl is-enabled photon-claude-desktop-update.timer 2>&1) $(systemctl is-active photon-claude-desktop-update.timer 2>&1)"
[[ -x /opt/claude-desktop/current/claude-desktop ]] || { info "app not in /opt, nothing to start"; done_; }
info "set-uid files in /opt: $(find /opt/claude-desktop -perm -4000 | wc -l)"

# What Cowork's start-up check looks for (the app's own Debian paths).
for f in /usr/bin/qemu-system-x86_64 /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_VARS_4M.fd /usr/libexec/virtiofsd; do
  if [[ -e $f ]]; then info "cowork path ok: $f -> $(readlink -f "$f")"; else info "cowork path MISSING: $f"; fi
done
for d in /dev/kvm /dev/vhost-vsock; do
  info "$d: $(stat -c '%A %G' "$d" 2>&1) user-rw=$(as_user test -r "$d" -a -w "$d" && echo yes || echo no)"
done
info "vhost_vsock module: $(lsmod | awk '$1=="vhost_vsock"{print "loaded"}')"

# Start it the way the menu entry does.
log=/run/photon-test-claude.log
as_user claude-desktop > "$log" 2>&1 &
pid=$!
for _ in $(seq 45); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
if kill -0 "$pid" 2>/dev/null; then
  info "app: running after 45s"
  main=$(pgrep -u "$user" -f '/opt/claude-desktop/.*/claude-desktop' | head -n1)
  info "window system: $(ss -xp 2>/dev/null | grep "pid=${main:-0}," | grep -o 'wayland-[0-9]*\|X11-unix/X[0-9]*' | sort -u | tr '\n' ' ')"
  info "sandbox: $(grep -a -c -i 'sandbox' "$log") sandbox lines in the log"
  say "SHOT"; sleep 8
else
  wait "$pid"; info "app: exited $?"
fi
grep -a -i -m6 'error\|sandbox\|fatal' "$log" | dump
home=$(getent passwd "$user" | cut -d: -f6)
for f in "$home"/.config/Claude/logs/*.log; do
  [[ -f $f ]] || continue
  grep -a -i -h 'cowork\|safeStorage\|kwallet\|globalShortcut\|virtualization\|qemu' "$f" | tail -n 12 | dump
done
pkill -TERM -u "$user" -f '/opt/claude-desktop/' 2>/dev/null; sleep 2; pkill -KILL -u "$user" -f '/opt/claude-desktop/' 2>/dev/null
done_
