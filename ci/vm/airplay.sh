#!/usr/bin/bash
# AirPlay check for ci/install-test.sh. Runs as root inside the installed
# system once the desktop is up.
#
# Enforced: the system services run, the firewall rules were added once, the
# audio receiver (shairport-sync) listens and is advertised, and switching a
# receiver off and on in the settings works.
# Reported only: the screen receiver (UxPlay may refuse a VM without a GPU)
# and RAOP discovery in PipeWire. Nothing here proves that an Apple device
# can play to it; that is on the hardware checklist (docs/testing.md).
set -u
phase=${1:-airplay}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
fail() {
  say "FAIL $phase: $*"
  journalctl -b --no-pager -n 25 _COMM=shairport-sync _COMM=nqptp _COMM=uxplay _COMM=photon-airplay 2>/dev/null | dump
  exit 1
}

user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
uid=$(id -u "$user")
as_user() {
  runuser -u "$user" -- env "HOME=$(getent passwd "$user" | cut -d: -f6)" "USER=$user" PATH=/usr/bin \
    "XDG_RUNTIME_DIR=/run/user/$uid" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$uid/bus" "$@"
}
listening() { ss -H -ltn "sport = :$1" 2>/dev/null | grep -q .; }
wait_for() { # wait_for <seconds> <command...>
  local n=$1; shift
  for _ in $(seq "$n"); do "$@" && return 0; sleep 1; done
  return 1
}
not() { ! "$@"; }

for unit in avahi-daemon.service nqptp.service firewalld.service; do
  wait_for 30 systemctl -q is-active "$unit" || fail "$unit is not running"
done

# Firewall: added once, to the home zone, and the network of that moment is
# marked as the home network.
wait_for 60 test -s /var/lib/photon/airplay-firewall-v2 || { journalctl -b --no-pager -u photon-airplay-firewall -n 8 | dump; fail "the firewall step did not finish"; }
# firewalld answers "active" a moment before it answers queries, and another
# first-boot step may be reloading it: ask for a while before calling it wrong.
in_home() { firewall-cmd --permanent --zone=home --query-service=photon-airplay >/dev/null 2>&1; }
wait_for 30 in_home || {
  # Seen with firewalld in its "failed" state: show why it could not start cleanly.
  journalctl -b --no-pager -u firewalld -n 25 2>&1 | dump
  ls -la /etc/firewalld/zones 2>&1 | dump
  cat /etc/firewalld/zones/home.xml 2>&1 | dump
  cat /var/lib/photon/airplay-firewall-v2 2>&1 | dump
}
in_home || fail "AirPlay is not in the home zone: $(firewall-cmd --permanent --zone=home --query-service=photon-airplay 2>&1 | tr '\n' ' ' | cut -c1-160); state: $(firewall-cmd --state 2>&1 | tr '\n' ' ')"
firewall-cmd --zone=public --query-service=photon-airplay >/dev/null 2>&1 && fail "AirPlay is open in the public zone"
# On a later boot the mark is already there, and NetworkManager may not have
# brought the connection (and with it the zone) up yet: give it time.
home_active() { firewall-cmd --get-active-zones 2>/dev/null | grep -q '^home'; }
wait_for 45 home_active || {
  # "connection show --active" cannot print the zone: ask each connection.
  nmcli -t -f UUID,NAME,DEVICE,STATE connection show --active 2>&1 | while IFS=: read -r u n d st; do
    echo "$n ($d, $st): zone '$(nmcli -g connection.zone connection show "$u" 2>&1)', file $(nmcli -g connection.filename connection show "$u" 2>&1)"
  done | dump
  journalctl -b --no-pager -u photon-airplay-firewall -n 8 2>&1 | dump
  ls -la /var/lib/photon/ 2>&1 | dump
  fail "no network is in the home zone: $(firewall-cmd --get-active-zones 2>/dev/null | tr '\n' ' ')"
}
# Remote login (D-23): installed, off, no root logins, and SSH is not open
# outside the home network.
command -v sshd >/dev/null || fail "openssh is not installed"
systemctl is-enabled sshd.service >/dev/null 2>&1 && fail "sshd is enabled by default"
grep -qx 'PermitRootLogin no' /etc/ssh/sshd_config.d/10-photon.conf || fail "the sshd drop-in is missing"
wait_for 30 test -s /var/lib/photon/ssh-firewall-v1 || fail "the SSH firewall step did not run"
firewall-cmd --permanent --zone=public --query-service=ssh >/dev/null 2>&1 && fail "SSH is open in the public zone"
firewall-cmd --permanent --zone=home --query-service=ssh >/dev/null 2>&1 || fail "SSH is not in the home zone"
firewall-cmd --info-service=photon-airplay 2>/dev/null | grep -q '7000/tcp' || fail "firewalld does not know the photon-airplay service"

# Audio receiver.
wait_for 45 listening 7000 || { as_user systemctl --user status photon-airplay-audio.service 2>&1 | tail -n 12 | dump; fail "the audio receiver does not listen on TCP 7000"; }
as_user systemctl --user -q is-active photon-airplay-audio.service || fail "photon-airplay-audio.service is not active"
host=$(hostnamectl hostname)
found=$(timeout 20 avahi-browse -t -p _airplay._tcp 2>/dev/null | cut -d';' -f4 | sort -u | tr '\n' ',')
say "INFO airplay: advertised as: ${found:-nothing}"
grep -qF "$host" <<<"$found" || fail "the audio receiver is not advertised (looked for $host)"
say "INFO airplay: audio receiver $(pacman -Q shairport-sync | cut -d' ' -f2) listening on 7000, active zones: $(firewall-cmd --get-active-zones 2>/dev/null | grep -v "^ " | tr "\n" " ")"

# Screen receiver: report.
if wait_for 20 listening 7200; then
  say "INFO airplay: screen receiver listening on 7200"
  screen=up
else
  screen=down
  say "INFO airplay: screen receiver NOT listening: $(as_user systemctl --user is-active photon-airplay-screen.service 2>&1)"
  as_user journalctl --user -b --no-pager -n 8 -u photon-airplay-screen.service 2>/dev/null | dump
fi

# Sending: is RAOP discovery loaded in the user's PipeWire?
if as_user pw-cli ls Module 2>/dev/null | grep -q raop-discover; then
  say "INFO airplay: PipeWire RAOP discovery loaded"
else
  say "INFO airplay: PipeWire RAOP discovery NOT loaded ($(ls /usr/lib/pipewire-0.3/ 2>/dev/null | grep -c raop) raop modules installed)"
fi

# Settings: switch the audio receiver off and on again.
as_user photon-airplay set AIRPLAY_AUDIO no || fail "photon-airplay set failed"
as_user photon-airplay apply
wait_for 20 not listening 7000 || fail "the audio receiver still listens after AIRPLAY_AUDIO=no"
state=$(as_user systemctl --user is-failed photon-airplay-audio.service 2>&1)
[[ $state != failed ]] || fail "switching the receiver off left the service failed"
as_user photon-airplay set AIRPLAY_AUDIO yes
as_user photon-airplay set AIRPLAY_NAME 'Photon Test'
as_user photon-airplay apply
wait_for 45 listening 7000 || fail "the audio receiver did not come back after AIRPLAY_AUDIO=yes"
found=""
for _ in 1 2 3; do
  found=$(timeout 15 avahi-browse -t -p _airplay._tcp 2>/dev/null | cut -d';' -f4 | sort -u | tr '\n' ',')
  grep -q 'Photon.*Test' <<<"$found" && break
  sleep 3
done
grep -q 'Photon.*Test' <<<"$found" || fail "the new name is not advertised (found: $found)"
say "INFO airplay: off/on and rename work; advertised as: $found; screen=$screen"
as_user photon-airplay status 2>&1 | dump

# Firewall repair (D-39): an empty home.xml and an empty mark, as a power cut
# soon after the first boot left them, must not leave the computer without a
# firewall or without its home network.
[[ -s /etc/firewalld/zones/home.xml ]] || fail "home.xml is empty or missing before the repair check"
systemctl stop firewalld.service
: > /etc/firewalld/zones/home.xml
: > /var/lib/photon/airplay-firewall-v2
systemctl start firewalld.service
systemctl start photon-airplay-firewall.service || fail "the AirPlay firewall step failed over an empty mark"
[[ -s /var/lib/photon/airplay-firewall-v2 ]] || fail "the AirPlay firewall step left its mark empty"
wait_for 30 systemctl -q is-active firewalld.service || { journalctl -b --no-pager -u firewalld -u photon-firewall-heal -n 15 2>&1 | dump; fail "firewalld did not start with an empty home.xml"; }
repaired() {
  [[ ! -e /var/lib/photon/firewall-repair ]] \
    && firewall-cmd --permanent --zone=home --query-service=photon-airplay >/dev/null 2>&1 \
    && firewall-cmd --permanent --zone=home --query-service=ssh >/dev/null 2>&1 \
    && firewall-cmd --zone=home --query-service=photon-airplay >/dev/null 2>&1
}
wait_for 60 repaired || {
  journalctl -b --no-pager -u firewalld -u photon-firewall-heal -u photon-firewall-repair -n 20 2>&1 | dump
  ls -la /etc/firewalld/zones /var/lib/photon 2>&1 | dump
  fail "the Photon rules did not come back after the repair: $(firewall-cmd --state 2>&1 | tr '\n' ' ')"
}
firewall-cmd --permanent --zone=public --query-service=ssh >/dev/null 2>&1 && fail "SSH is open in the public zone after the repair"
wait_for 45 home_active || fail "no network is in the home zone after the repair: $(firewall-cmd --get-active-zones 2>/dev/null | tr '\n' ' ')"
wait_for 20 listening 7000 || fail "the audio receiver does not listen after the repair"
say "INFO airplay: firewall repair works (empty home.xml removed, rules back, home zone active)"
say "PASS $phase"
