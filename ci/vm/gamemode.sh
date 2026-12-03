#!/usr/bin/bash
# Game Mode check for ci/install-test.sh. Runs as root inside the installed
# system once the desktop is up.
#
# The test VM has no GPU, so gamescope may or may not start. Both outcomes
# are accepted, and both must end in a working desktop:
#   A  Game Mode comes up; then "Switch to Desktop" must bring Plasma back
#   B  Game Mode fails; the fallback must bring Plasma back by itself
# What is enforced either way: the stack is installed, the helper refuses
# bad callers, switching logs out of Plasma and into the Game Mode session
# without a password, and afterwards the login settings are back to normal.
set -u
phase=${1:-gamemode}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
uid=$(id -u "$user")
home=$(getent passwd "$user" | cut -d: -f6)
run=/run/user/$uid
confdir=/etc/plasmalogin.conf.d
fail() {
  say "FAIL $phase: $*"
  { loginctl list-sessions --no-pager 2>&1; grep -r . "$confdir" 2>&1
    journalctl -b --no-pager -n 12 -u plasmalogin 2>&1
    journalctl -b --no-pager -n 25 _UID="$uid" --user-unit gamescope-session.service 2>&1
    journalctl -b --no-pager -n 15 _UID="$uid" -g 'photon-gamemode|Set autologin|settle' 2>&1; } | dump
  exit 1
}
as_user() {
  runuser -u "$user" -- env "HOME=$home" "USER=$user" PATH=/usr/bin "XDG_RUNTIME_DIR=$run" \
    "DBUS_SESSION_BUS_ADDRESS=unix:path=$run/bus" "$@"
}
plasma_pid() { pgrep -u "$user" -x plasmashell | head -n1; }

# Installed and wired up.
for b in steam gamescope mangohud gamemoderun umu-run protontricks start-gamescope-session steamos-session-select xbindkeys photon-gamemode luma scanline photon-winapps; do
  command -v "$b" >/dev/null || fail "$b is not installed"
done
grep -qs "photon-gamemode switch desktop" /etc/xbindkeysrc || fail "the Game Mode exit hotkey is not configured"
as_user photon-gamemode status | grep -q "^output:" || fail "photon-gamemode status does not run"
[[ -e /usr/lib/photon/gamescope-sdr.lua ]] || fail "the HDR-off display script is missing"
# The system Proton (D-20).
sysproton=/usr/share/steam/compatibilitytools.d/proton-ge-custom
[[ -x $sysproton/proton ]] || fail "the system Proton is not installed in $sysproton"
grep -q '"Proton-GE"' "$sysproton/compatibilitytool.vdf" || fail "the system Proton does not register with Steam as Proton-GE"
[[ $(as_user systemctl --user show-environment | sed -n 's/^PROTONPATH=//p') == "$sysproton" ]] || fail "PROTONPATH does not point at the system Proton in the user session"
say "INFO gamemode: system Proton $(pacman -Q proton-ge-custom-bin | cut -d' ' -f2), version file: $(head -c 60 "$sysproton/version" 2>/dev/null | tr -d '\n'), ntsync: $(lsmod | grep -q '^ntsync' && echo loaded || echo 'not loaded')"
grep -qx '\[multilib\]' /etc/pacman.conf || fail "multilib is not enabled in the installed system"
[[ -f /usr/share/wayland-sessions/photon-gamemode.desktop ]] || fail "the Game Mode session file is missing"
[[ -e /usr/lib/systemd/user/graphical-session.target.wants/cachyos-gamescope-autologin.service ]] && fail "the vendored 'always return to Game Mode' unit is still on"
pkaction --action-id org.photon.gamemode.session >/dev/null 2>&1 || fail "the polkit action is not registered"
grep -q 'rm -rf --one-file-system' /usr/lib/steamos/gamescope-session && fail "the vendored session still deletes games when the disk is full"
say "INFO gamemode: steam $(pacman -Q steam | cut -d' ' -f2), gamescope $(pacman -Q gamescope | cut -d' ' -f2), session $(pacman -Q gamescope-session-cachyos | cut -d' ' -f2), vulkan: $(as_user vulkaninfo --summary 2>/dev/null | grep -m1 deviceName | tr -s ' ' || echo none)"

# The root helper refuses anything but its three words and a real caller.
/usr/lib/photon/photon-session-helper to-game 2>/dev/null && fail "the helper ran without pkexec"
as_user pkexec /usr/lib/photon/photon-session-helper 'x
User=root' 2>/dev/null && fail "the helper accepted a bad action"
as_user pkexec /usr/lib/steamos/steam-set-session 'x
User=root' 2>/dev/null && fail "steam-set-session accepted a session name with a line break"
grep -rqs 'User=root' "$confdir" && fail "a login setting for root was written"
[[ $(as_user photon-gamemode boot --get) == desktop ]] || fail "the default boot target is not the desktop"

# The login manager only re-reads files that existed when it started.
[[ -e $confdir/zy-photon-gamemode.conf && -e $confdir/zz-steamos-autologin.conf ]] || fail "the login settings files were not created at boot"
relogin_set() { if grep -qs '^User=' "$confdir/zy-photon-gamemode.conf"; then echo yes; else echo no; fi; }

# Switch to Game Mode.
before=$(plasma_pid)
[[ -n $before ]] || fail "plasmashell is not running before the switch"
as_user photon-gamemode switch game || fail "photon-gamemode switch game failed"
grep -qs "^User=$user$" "$confdir/zy-photon-gamemode.conf" || fail "the switch did not set the automatic login"

outcome=
for _ in $(seq 240); do
  if [[ -e $run/gamescope-environment ]]; then outcome=A; break; fi
  now=$(plasma_pid)
  if [[ -n $now && $now != "$before" && $(relogin_set) == no ]]; then outcome=B; break; fi
  sleep 1
done
[[ -n $outcome ]] || fail "after the switch neither Game Mode nor the desktop came up"
tried=$(journalctl -b --no-pager _UID="$uid" 2>/dev/null | grep -c 'gamescope-session\|photon-gamemode')
say "INFO gamemode: outcome $outcome ($([[ $outcome == A ]] && echo 'Game Mode is running' || echo 'gamescope did not start, fallback to the desktop')), session log lines: $tried"
journalctl -b --no-pager _UID="$uid" --user-unit gamescope-session.service -n 8 2>/dev/null | dump

if [[ $outcome == A ]]; then
  grep -qs '^Session=plasma.desktop$' "$confdir/zz-steamos-autologin.conf" || fail "in Game Mode the next login is not the desktop"
  sleep 10
  # What Steam's "Switch to Desktop" runs.
  as_user timeout 90 steamos-session-select plasma > /run/photon-test-switch.log 2>&1 || { dump < /run/photon-test-switch.log; say "INFO gamemode: steamos-session-select returned an error"; }
  ok=no
  for _ in $(seq 180); do
    now=$(plasma_pid)
    if [[ -n $now && $now != "$before" && $(relogin_set) == no && ! -e $run/gamescope-environment ]]; then ok=yes; break; fi
    sleep 1
  done
  [[ $ok == yes ]] || fail "Switch to Desktop did not bring Plasma back"
else
  (( tried > 0 )) || fail "Plasma restarted but the Game Mode session never ran"
fi

as_user photon-gamemode status --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["decky"]=="on" and d["boot"]=="desktop" and d["steam"] is True, d' || fail "photon-gamemode status --json is wrong: $(as_user photon-gamemode status --json)"
# Decky Loader (D-33): on by default, and the packaged loader really starts
# for this user through the same helper Game Mode uses.
[[ $(as_user photon-gamemode decky --get) == on ]] || fail "Decky Loader is not on by default"
as_user photon-gamemode decky --start || fail "photon-gamemode decky --start failed"
for _ in $(seq 30); do ss -ltn 2>/dev/null | grep -q ':1337 ' && break; sleep 1; done
if ! ss -ltn 2>/dev/null | grep -q ':1337 '; then
  { cat /run/decky-loader/env; journalctl -b --no-pager -n 30 -u plugin_loader.service; } 2>&1 | dump
  fail "Decky Loader did not start (nothing listens on port 1337)"
fi
[[ -d $home/homebrew/plugins ]] || fail "~/homebrew/plugins is missing"
say "INFO gamemode: $(as_user photon-gamemode status | grep '^decky:')"
as_user photon-gamemode decky --stop
as_user photon-gamemode decky off >/dev/null; [[ $(as_user photon-gamemode decky --get) == off ]] || fail "decky off did not stick"
as_user photon-gamemode decky on >/dev/null; [[ $(as_user photon-gamemode decky --get) == on ]] || fail "decky on did not stick"

# Idle Node (D-34): the desktop is frozen on an empty console, and comes back
# as it was: same plasmashell, same console.
pp=$(plasma_pid); vt0=$(cat /sys/class/tty/tty0/active)
airplay0=$(systemctl --user -M "$uid@.host" is-active photon-airplay-audio.service 2>/dev/null || true)
photon-idle on >/dev/null || fail "photon-idle on failed"
for _ in $(seq 30); do systemctl -q is-active photon-idle.service && break; sleep 1; done
systemctl -q is-active photon-idle.service || { journalctl -b --no-pager -n 20 -u photon-idle.service | dump; fail "Idle Node did not start"; }
[[ $(systemctl show "user@$uid.service" -p FreezerState --value) == frozen ]] || fail "the desktop session is not frozen in Idle Node"
[[ $(cat /sys/class/tty/tty0/active) == tty12 ]] || fail "Idle Node did not switch to its empty console"
photon-idle status --json | grep -q '"active":true' || fail "photon-idle status does not report Idle Node"
systemctl -q is-active NetworkManager.service || fail "the network stopped in Idle Node"
say "INFO gamemode: idle node: $(photon-idle status --json | cut -c1-200) profile=$(powerprofilesctl get 2>/dev/null)"
if [[ $airplay0 == active ]]; then
  grep -q 'photon-airplay-audio' /run/photon-idle/airplay 2>/dev/null || fail "Idle Node did not stop the AirPlay receiver"
fi
photon-idle diagnose 2 > /tmp/idle-diagnose 2>&1 || fail "photon-idle diagnose failed: $(head -c 200 /tmp/idle-diagnose)"
grep -q '^Idle Node: on' /tmp/idle-diagnose || fail "photon-idle diagnose does not see Idle Node"
grep -q 'busiest programs' /tmp/idle-diagnose || fail "photon-idle diagnose printed no process section"
head -n 14 /tmp/idle-diagnose | dump
sleep 4
photon-idle off >/dev/null || fail "photon-idle off failed"
[[ $(systemctl show "user@$uid.service" -p FreezerState --value) == running ]] || fail "the desktop session is still frozen after Idle Node"
[[ $(cat /sys/class/tty/tty0/active) == "$vt0" ]] || fail "Idle Node did not return to the desktop's console ($vt0)"
sleep 3
[[ $(plasma_pid) == "$pp" ]] || fail "plasmashell did not survive Idle Node"
[[ ! -e /run/photon-idle ]] || fail "Idle Node left its state behind"
if [[ $airplay0 == active ]]; then
  for _ in $(seq 20); do [[ $(systemctl --user -M "$uid@.host" is-active photon-airplay-audio.service 2>/dev/null) == active ]] && break; sleep 1; done
  [[ $(systemctl --user -M "$uid@.host" is-active photon-airplay-audio.service 2>/dev/null) == active ]] || fail "the AirPlay receiver did not come back after Idle Node"
fi
say "INFO gamemode: AirPlay receiver before Idle Node: ${airplay0:-unknown}"
[[ $(photon-idle wol --get) == on ]] || fail "Wake-on-LAN is not on by default"

# Idle Node by itself (D-37): off by default. Switched on with a one minute
# limit, this untouched VM must enter Idle Node on its own; the processor and
# network rules are off for the test because a VM without a graphics card is
# never quiet.
photon-idle auto --json | grep -q '"enabled":false' || fail "automatic Idle Node is on by default"
photon-idle auto set minutes 0 >/dev/null 2>&1 && fail "photon-idle auto set accepted 0 minutes"
{ photon-idle auto set minutes 1 && photon-idle auto set busy off && photon-idle auto set network off; } >/dev/null || fail "photon-idle auto set failed"
photon-idle auto on >/dev/null || fail "photon-idle auto on failed"
photon-idle auto --json | grep -q '"enabled":true,"running":true,"minutes":1,' || fail "automatic Idle Node is not running after 'auto on': $(photon-idle auto --json | cut -c1-120)"
entered=no
for _ in $(seq 200); do systemctl -q is-active photon-idle.service && { entered=yes; break; }; sleep 1; done
say "INFO gamemode: automatic idle: $(cat /run/photon-idle-auto/state.json 2>/dev/null | cut -c1-200)"
if [[ $entered != yes ]]; then
  journalctl -b --no-pager -n 20 -u photon-idle-auto.service | dump
  fail "Idle Node did not start by itself after a minute without use"
fi
sleep 3
photon-idle off >/dev/null || fail "photon-idle off failed after the automatic start"
photon-idle auto off >/dev/null || fail "photon-idle auto off failed"
photon-idle auto --json | grep -q '"enabled":false,"running":false' || fail "automatic Idle Node is still on after 'auto off'"
{ photon-idle auto set minutes 30; photon-idle auto set busy on; photon-idle auto set network on; } >/dev/null
sleep 3
[[ $(plasma_pid) == "$pp" ]] || fail "plasmashell did not survive the automatic Idle Node"

# Back on the desktop with normal login settings.
sleep 5
pgrep -u "$user" -x kwin_wayland >/dev/null || fail "kwin is not running after the round trip"
grep -qs '^Session=plasma.desktop$' "$confdir/zz-steamos-autologin.conf" || fail "the next login is not the desktop"
[[ ! -e $home/.local/state/photon-gamemode/starting ]] || fail "a stale start marker was left behind"
say "INFO gamemode: back on the desktop, login settings: $(grep -rh . "$confdir" 2>/dev/null | grep -v '^#' | tr '\n' ' ')"
say "PASS $phase"
