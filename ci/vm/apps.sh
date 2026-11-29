#!/usr/bin/bash
# App launch check for ci/install-test.sh. Runs as root inside the installed
# system once the desktop is up. Starts each packaged app in the desktop
# user's Wayland session and reports whether it is still running after a
# while, with the end of its output.
#
# Reported, not enforced (the phase always passes): the test VM has no GPU,
# and the Godot apps may refuse a software renderer. A line per app:
#   PHOTON_TEST_INFO app <name>: running | exited <code>
set -u
phase=${1:-apps}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }

user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
uid=$(id -u "$user")
run=/run/user/$uid
display=$(basename "$(ls "$run"/wayland-? 2>/dev/null | head -n1)")
as_user() {
  runuser -u "$user" -- env XDG_RUNTIME_DIR="$run" WAYLAND_DISPLAY="$display" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=$run/bus" XDG_SESSION_TYPE=wayland "$@"
}
say "INFO apps: user=$user display=${display:-none} installed: $(pacman -Qq | grep -- '-bin$' | tr '\n' ' ')"

# Packaged files that the desktop needs.
for f in /usr/share/applications/Nightgrid.desktop /usr/share/applications/lightcone.desktop \
         /usr/share/applications/savefile.desktop /usr/share/nightgrid/packaged /usr/share/savefile/packaged; do
  [[ -e $f ]] || say "INFO apps: missing $f"
done
for b in nightgrid lightcone lightcone-app savefile; do
  command -v "$b" >/dev/null || say "INFO apps: not on PATH: $b"
done

launch() { # launch <name> <seconds> <command...>
  local name=$1 secs=$2 log=/run/photon-test-$1.log pid rc; shift 2
  as_user "$@" > "$log" 2>&1 &
  pid=$!
  for _ in $(seq "$secs"); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
  if kill -0 "$pid" 2>/dev/null; then
    say "INFO app $name: running after ${secs}s"
    pkill -TERM -P "$pid" 2>/dev/null; kill "$pid" 2>/dev/null
    sleep 2; pkill -KILL -u "$user" -f "$1" 2>/dev/null
  else
    wait "$pid"; rc=$?
    say "INFO app $name: exited $rc"
  fi
  grep -av '^[[:space:]]*$' "$log" | tail -n 6 | dump
}

launch lightcone-probe 30 lightcone probe
launch nightgrid 20 nightgrid
launch savefile 20 savefile
launch lightcone 20 lightcone-app
say "PASS $phase"
