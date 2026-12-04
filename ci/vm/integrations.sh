#!/usr/bin/bash
# photon-integrations check for ci/install-test.sh. Runs as root inside the
# installed system once the desktop is up, against the desktop user's
# session. Enforced: the files are installed, the KRunner runner answers a
# query over D-Bus, and an app update reaches the user's notifier. Reported
# only (lines "PHOTON_TEST_INFO integrations: ..."): kglobalaccel picking up
# the shortcuts, the Steam shortcut service's result, the Dolphin action.
set -u
phase=${1:-integrations}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
info() { say "INFO integrations: $*"; }
fail() { say "FAIL $phase: $*"; exit 1; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }

user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
home=$(getent passwd "$user" | cut -d: -f6)
for _ in $(seq 90); do pgrep -u "$user" -x plasmashell >/dev/null && break; sleep 2; done
envfile=/run/photon-test-env
tr '\0' '\n' < "/proc/$(pgrep -u "$user" -x plasmashell | head -n1)/environ" 2>/dev/null \
  | grep -E '^(DISPLAY|WAYLAND_DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_[A-Z_]+|LANG|HOME|USER|PATH|QT_[A-Z_]+|KDE_[A-Z_]+)=' > "$envfile"
as_user() {
  local -a vars; mapfile -t vars < "$envfile"
  runuser -u "$user" -- env -i "${vars[@]}" "$@"
}

# 1. Files
for f in /usr/lib/photon/photon-krunner /usr/share/krunner/dbusplugins/photon-apps.desktop \
         /usr/share/dbus-1/services/org.photon.krunner.service /usr/share/kglobalaccel/photon-savefile.desktop \
         /usr/share/kio/servicemenus/photon-scanline.desktop /usr/share/kio/servicemenus/photon-luma.desktop /usr/share/libalpm/hooks/photon-app-updates.hook \
         /usr/lib/systemd/user/default.target.wants/photon-app-updates.path; do
  [[ -e $f ]] || fail "missing $f"
done

# 2. KRunner runner: started by D-Bus on the first call, answers a query
reply=$(as_user timeout 30 busctl --user call org.photon.krunner /runner org.kde.krunner1 Match s savefile 2>&1)
info "runner Match savefile: $(cut -c1-200 <<<"$reply")"
grep -q 'sf:save' <<<"$reply" || fail "runner gave no Savefile actions"
reply=$(as_user timeout 30 busctl --user call org.photon.krunner /runner org.kde.krunner1 Match s nightgrid 2>&1)
grep -q 'app:nightgrid' <<<"$reply" || fail "runner gave no Nightgrid entry"
sleep 5   # library refresh runs in the background
info "runner Match zz (games, may be empty): $(as_user timeout 30 busctl --user call org.photon.krunner /runner org.kde.krunner1 Match s zzz 2>&1 | cut -c1-120)"
info "krunner process: $(pgrep -u "$user" -x krunner >/dev/null && echo running || echo 'not running (starts on first Alt+Space)')"

# 3. App update -> notification
as_user systemctl --user is-active --quiet photon-app-updates.path || fail "photon-app-updates.path not active"
state=$home/.local/state/photon
as_user mkdir -p "$state"
as_user touch "$state/app-updates.seen"     # as if the user had seen everything before
printf 'savefile-bin\n' | /usr/lib/photon/photon-app-updates record
line=$(tail -n1 /var/lib/photon/app-updates)
info "recorded: $line"
for _ in $(seq 20); do grep -qxF -- "$line" "$state/app-updates.seen" && break; sleep 1; done
grep -qxF -- "$line" "$state/app-updates.seen" || fail "the update did not reach the user's notifier"
info "notifier: $(as_user systemctl --user show -p ActiveState,Result photon-app-updates.service | tr '\n' ' ')"

# 3a. Nightgrid 1.28: tray at login, links, hosts for KRunner
[[ -e /etc/xdg/autostart/dev.nightgrid.Nightgrid.desktop ]] || fail "nightgrid: no autostart entry"
for t in x-scheme-handler/ssh x-scheme-handler/sftp x-scheme-handler/nightgrid; do
  d=$(as_user xdg-mime query default "$t" 2>/dev/null)
  [[ $d == dev.nightgrid.Nightgrid.desktop ]] || fail "$t opens with '${d:-nothing}', not Nightgrid"
done
ng=$(as_user timeout 20 nightgrid hosts --json 2>&1)
info "nightgrid hosts --json: $(cut -c1-160 <<<"$ng"); status: $(as_user timeout 20 nightgrid status --json 2>&1 | cut -c1-200)"
python3 -c 'import json,sys; assert isinstance(json.loads(sys.argv[1]), list)' "$ng" 2>/dev/null || fail "nightgrid hosts --json is not a JSON list"
info "nightgrid in the tray: $(pgrep -u "$user" -x nightgrid >/dev/null && echo running || echo 'not running')"

# 3a2. photon-apps (enforced): the status JSON parses and lists the six apps;
# Lightcone plays video and music, disc images open in Ark, not Scanline; the
# per-user switches round-trip without root and leave other defaults alone.
apps=$(as_user timeout 40 photon-apps status --json 2>&1)
info "photon-apps: $(cut -c1-300 <<<"$apps")"
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["version"]==1 and len(d["apps"])==6' "$apps" \
  || fail "photon-apps status --json is not the expected JSON"
d=$(as_user xdg-mime query default video/x-matroska 2>/dev/null)
[[ $d == lightcone.desktop ]] || fail "video/x-matroska opens in '$d', not Lightcone"
d=$(as_user xdg-mime query default application/x-cd-image 2>/dev/null)
[[ $d == org.kde.ark.desktop ]] || fail ".iso opens in '$d', not Ark"
as_user photon-apps set lightcone.player off >/dev/null || fail "photon-apps set lightcone.player off failed"
d=$(as_user xdg-mime query default video/mp4 2>/dev/null)
[[ $d == org.kde.haruna.desktop ]] || fail "with the player switch off video/mp4 opens in '$d'"
as_user photon-apps set lightcone.player on >/dev/null
d=$(as_user xdg-mime query default video/mp4 2>/dev/null)
[[ $d == lightcone.desktop ]] || fail "with the player switch on again video/mp4 opens in '$d'"
[[ $(as_user xdg-mime query default x-scheme-handler/ssh 2>/dev/null) == dev.nightgrid.Nightgrid.desktop ]] \
  || fail "the player switch changed the ssh:// handler"
as_user photon-apps set nightgrid.autostart off >/dev/null
grep -qx 'Hidden=true' "$home/.config/autostart/dev.nightgrid.Nightgrid.desktop" || fail "nightgrid.autostart off wrote no override"
as_user photon-apps set nightgrid.autostart on >/dev/null
[[ ! -e $home/.config/autostart/dev.nightgrid.Nightgrid.desktop ]] || fail "nightgrid.autostart on left the override"
info "photon-apps: status JSON, player and autostart switches work"

# 3b. Screening, the screenshot app (enforced: installed, packaged, answers on D-Bus)
for f in /usr/bin/screening /usr/share/applications/io.github.theroben.Screening.desktop \
         /usr/share/kglobalaccel/io.github.theroben.Screening.desktop \
         /usr/share/dbus-1/services/io.github.theroben.Screening.service /usr/share/screening/packaged; do
  [[ -e $f ]] || fail "screening: missing $f"
done
grep -q 'org.kde.KWin.ScreenShot2' /usr/share/applications/io.github.theroben.Screening.desktop || fail "screening: desktop file does not name KWin ScreenShot2"
info "screening --version: $(as_user timeout 20 screening --version 2>&1 | head -n1)"
sobj=(io.github.theroben.Screening /io/github/theroben/Screening io.github.theroben.Screening)
ver=$(as_user timeout 30 busctl --user get-property "${sobj[@]}" Version 2>&1)
info "screening D-Bus Version: $ver; Backend: $(as_user timeout 10 busctl --user get-property "${sobj[@]}" Backend 2>&1); Packaged: $(as_user timeout 10 busctl --user get-property "${sobj[@]}" Packaged 2>&1)"
[[ $ver == s\ * ]] || fail "screening did not answer on D-Bus (Version: $ver)"
info "spectacle: $(pacman -Qi spectacle 2>/dev/null | grep -E '^(Version|Required By)' | tr -s ' ' | tr '\n' ';' || echo 'not installed')"
info "kglobalaccel screenshot components: $(as_user timeout 10 busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel allComponents 2>&1 | grep -oiE '[a-z_]*(screening|spectacle)[a-z_]*' | sort -u | tr '\n' ' ')"

# 4. Reported only
comps=$(as_user timeout 10 busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel allComponents 2>&1 | grep -o 'photon_[a-z_]*' | sort -u | tr '\n' ' ')
info "kglobalaccel components: ${comps:-none}"
info "steam shortcuts service: $(as_user systemctl --user show -p ActiveState,Result,ExecMainStatus photon-steam-shortcuts.service | tr '\n' ' ')"
if command -v scanline >/dev/null; then
  as_user mkdir -p "$home/ROMs"
  as_user /usr/lib/photon/photon-servicemenu scanline-add "$home/ROMs"; info "servicemenu scanline-add: exit $?; folders: $(as_user scanline folders list 2>&1 | tr '\n' ' ')"
  # Scanline 0.14: game files open in Scanline from Dolphin (enforced)
  printf 'PFS0' > /tmp/game.nsp
  t=$(as_user xdg-mime query filetype /tmp/game.nsp 2>/dev/null)
  [[ $t == application/x-nx-nsp ]] || fail "a .nsp file is detected as '$t', not application/x-nx-nsp"
  for t in application/x-nx-nsp application/x-gba-rom application/x-nintendo-ds-rom application/x-mame-chd; do
    d=$(as_user xdg-mime query default "$t" 2>/dev/null)
    [[ $d == scanline.desktop ]] || fail "$t opens with '${d:-nothing}', not Scanline"
  done
  info "iso opens with: $(as_user xdg-mime query default application/x-cd-image 2>/dev/null)"
fi
# Peripherals (D-26): detection runs and the hotplug rule is in place (enforced)
pj=$(as_user photon-peripherals detect --json 2>&1)
python3 -c 'import json,sys; assert isinstance(json.loads(sys.argv[1]), list)' "$pj" 2>/dev/null || fail "photon-peripherals detect --json is not a JSON list: $(cut -c1-160 <<<"$pj")"
[[ -s /usr/lib/udev/rules.d/70-photon-peripherals.rules ]] || fail "peripherals udev rule missing"
udevadm verify /usr/lib/udev/rules.d/70-photon-peripherals.rules >/dev/null 2>&1 || info "udevadm verify: $(udevadm verify /usr/lib/udev/rules.d/70-photon-peripherals.rules 2>&1 | tail -2 | tr '\n' ' ')"
info "peripherals found in the VM: $(cut -c1-200 <<<"$pj")"
# 5. System apps (D-21): the AirPlay page in System Settings
so=/usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_photon_airplay.so
[[ -e $so ]] || fail "missing $so"
[[ -e /usr/lib/qt6/qml/org/photon/ui/Tokens.qml ]] || fail "missing org.photon.ui"
json=$(as_user photon-airplay status --json 2>&1)
python3 -c 'import json,sys; json.loads(sys.argv[1])' "$json" 2>/dev/null || fail "photon-airplay status --json is not JSON: $(cut -c1-160 <<<"$json")"
info "airplay json: $(cut -c1-200 <<<"$json")"
as_user photon-airplay print screen | grep -q -- ' -pin [0-9]\{4\} -reg ' || fail "screen mirroring does not ask new devices for a PIN"
for k in networks effectivePin audioOutput fixedVolume offsetMs screenResolution screenFps screenTakeover sendGroup sendFavourite screenPairedDevices; do
  grep -q "\"$k\"" <<<"$json" || fail "photon-airplay status --json has no $k"
done
spk=$(as_user photon-airplay speakers list 2>&1)
python3 -c 'import json,sys; assert isinstance(json.loads(sys.argv[1]), list)' "$spk" 2>/dev/null || fail "photon-airplay speakers list is not a JSON list: $(cut -c1-160 <<<"$spk")"
outs=$(as_user photon-airplay speakers outputs 2>&1)
info "speakers: $spk outputs: $(cut -c1-200 <<<"$outs")"
[[ -L /usr/lib/systemd/user/default.target.wants/photon-airplay-send-watch.service ]] || fail "send-watch service not linked"
info "systemsettings category ids: $(grep -h '^X-KDE-System-Settings-Category=' /usr/share/systemsettings/categories/*.desktop 2>/dev/null | cut -d= -f2 | tr '\n' ' ')"
for k in /usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_pulseaudio.so /usr/lib/qt6/plugins/plasma/kcms/systemsettings/kcm_photon_airplay.so; do
  info "$(basename "$k") parent: $(grep -ao 'Parent-Category[^,}]*' "$k" 2>/dev/null | head -1)"
done
info "audio categories: $(grep -l -i 'audio\|sound' /usr/share/systemsettings/categories/*.desktop 2>/dev/null | xargs -r grep -h '^X-KDE-System-Settings-\(Category\|Parent-Category\)=' | tr '\n' ' ')"
info "kcm list: $(as_user timeout 20 kcmshell6 --list 2>/dev/null | grep -i -m3 'airplay\|pulseaudio' | tr '\n' '|')"
# 4. Control Center (D-24): every page listed and loadable, System Settings
# hidden from the menu, the Updates backend answers.
command -v photon-control-center >/dev/null || fail "photon-control-center is not installed"
pages=$(as_user timeout 60 photon-control-center --list 2>/dev/null)
info "control center: $(wc -l <<<"$pages") pages; per section: $(cut -f1 <<<"$pages" | uniq -c | awk '{printf "%s=%s ", $2, $1}')"
for p in kcm_photon_airplay kcm_photon_updates kcm_photon_remote kcm_photon_gaming kcm_photon_power kcm_photon_peripherals kcm_photon_about kcm_photon_home kcm_photon_graphics kcm_photon_apps kcm_photon_login kcm_photon_tailscale; do
  grep -q "	$p	" <<<"$pages" || fail "Control Center does not list $p"
done
info "control center in 'system' (unmapped KDE pages): $(awk -F'\t' '$1 == "system" { printf "%s ", $2 }' <<<"$pages")"
ours=$(grep -o 'kcm_photon_[a-z_]*' <<<"$pages" | sort -u | tr '\n' ' ')
# shellcheck disable=SC2086
check=$(as_user timeout 120 photon-control-center --check $ours 2>&1)
grep -a '^ok \|^FAIL \|failed$' <<<"$check" | cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true
grep -q '^0 page(s) failed' <<<"$check" || fail "a Photon page does not load in Control Center"
all=$(as_user timeout 300 photon-control-center --check 2>&1)
info "control center, every page: $(grep -c '^ok ' <<<"$all") load, failing: $(grep '^FAIL ' <<<"$all" | cut -d' ' -f2 | tr -d ':' | tr '\n' ' ')"
# Every page opened in the window one after another, twice, with the event
# loop running between them: switching away from a QML page used to crash
# (Roben, 2026-12-01). A crash or a hang fails the test.
cyc=$(as_user timeout 900 photon-control-center --cycle 2>&1); rc=$?
info "control center cycle: exit $rc, pages opened $(grep -c '^opened ' <<<"$cyc"), last: $(grep '^opened ' <<<"$cyc" | tail -n1 | cut -c1-80)"
grep -q '^cycle done' <<<"$cyc" || fail "Control Center crashed or hung while switching pages (exit $rc, after: $(grep '^opened ' <<<"$cyc" | tail -n1))"
hidden=/usr/share/photon/xdg/applications/systemsettings.desktop
[[ -f /usr/share/applications/systemsettings.desktop ]] && { grep -qx 'NoDisplay=true' "$hidden" 2>/dev/null || fail "System Settings is not hidden ($hidden)"; }
info "session XDG_DATA_DIRS: $(grep '^XDG_DATA_DIRS=' "$envfile" | cut -c1-160)"
grep -q '^XDG_DATA_DIRS=/usr/share/photon/xdg:' "$envfile" || info "the session does not put /usr/share/photon/xdg first; System Settings may still show in the menu"
upd=$(as_user timeout 60 photon-update status --json 2>&1)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert "pending" in d and "channel" in d' "$upd" 2>/dev/null || fail "photon-update status --json: $(cut -c1-160 <<<"$upd")"
info "photon-update: $(cut -c1-200 <<<"$upd")"

# Reading the firewall needs no password for wheel; changing it still does
# (50-photon-firewalld-read.rules). No polkit agent runs for this shell, so a
# request that needs a password fails instead of prompting.
q=$(as_user timeout 20 firewall-cmd --zone=home --query-service=ssh 2>&1)
# Reported only: runuser is outside the user's logind session, so polkit may
# not count it as "active" the way the desktop's own processes are.
[[ $q == yes || $q == no ]] || info "reading firewalld from outside the session was refused: $(cut -c1-160 <<<"$q")"
c=$(as_user timeout 20 firewall-cmd --permanent --zone=home --add-service=http 2>&1) && fail "the user changed the firewall without a password"
info "firewall: read as user: $q; change as user refused: $(cut -c1-120 <<<"$c" | tr '\n' ' ')"
info "photon-ssh status firewall line: $(as_user photon-ssh status 2>&1 | grep '^firewall' | cut -c1-160)"

# Tailscale (D-44): off by default; reading its state as the user needs no
# password before or after it is on; "on" (as if through pkexec) starts it,
# makes the user the operator, moves DNS to systemd-resolved with names still
# resolving, and puts the tailnet in the home zone; the user then changes
# settings and starts signing in without root.
command -v photon-tailscale >/dev/null || fail "photon-tailscale is not installed"
systemctl -q is-enabled tailscaled.service 2>/dev/null && fail "tailscaled is on by default"
ts=$(as_user timeout 20 photon-tailscale status --json 2>&1)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["installed"] and not d["service"]["active"]' "$ts" 2>/dev/null \
  || fail "photon-tailscale status --json while off: $(cut -c1-200 <<<"$ts")"
dns_before=$(readlink /etc/resolv.conf || echo file)
on=$(PKEXEC_UID=$(id -u "$user") timeout 120 photon-tailscale on 2>&1) || fail "photon-tailscale on failed: $(cut -c1-200 <<<"$on")"
info "tailscale on: $on; resolv.conf before: $dns_before, after: $(readlink /etc/resolv.conf || echo file)"
systemctl -q is-active tailscaled.service || fail "tailscaled is not running after 'on'"
ts=$(as_user timeout 20 photon-tailscale status --json 2>&1)
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["service"]["active"] and d["canChange"], d' "$ts" 2>/dev/null \
  || fail "after 'on' the user is not Tailscale's operator: $(cut -c1-240 <<<"$ts")"
info "tailscale status: $(cut -c1-240 <<<"$ts")"
[[ $(firewall-cmd --permanent --get-zone-of-interface=tailscale0 2>/dev/null) == home ]] || fail "the tailnet is not in the home zone"
if [[ $(readlink /etc/resolv.conf) == */run/systemd/resolve/stub-resolv.conf ]]; then
  timeout 10 getent ahosts archlinux.org >/dev/null || fail "names do not resolve after the move to systemd-resolved"
  info "dns: systemd-resolved, $(resolvectl status 2>/dev/null | grep -m1 'Current DNS' | xargs)"
else
  info "dns: left as it was (no working DNS before, or the move was undone)"
fi
as_user timeout 20 photon-tailscale set routes on >/dev/null 2>&1 || fail "the operator could not change a Tailscale setting"
as_user timeout 20 photon-tailscale status --json | grep -q '"acceptRoutes":true' || fail "accept-routes did not stick"
as_user timeout 20 photon-tailscale set routes off >/dev/null 2>&1
url=$(as_user timeout 60 photon-tailscale login 2>&1)
if [[ $url == https://* ]]; then info "tailscale login address: ${url%%/a/*}/a/…"
elif grep -qi 'sudo\|denied' <<<"$url"; then fail "the operator was refused while signing in: $(cut -c1-200 <<<"$url")"
else info "tailscale login gave no address (no internet in the VM?): $(cut -c1-160 <<<"$url")"; fi
sleep 3
as_user timeout 20 photon-tailscale status --json | grep -q '"canChange":true' || fail "the user is no longer Tailscale's operator after starting to sign in"
timeout 60 photon-tailscale off >/dev/null || fail "photon-tailscale off failed"
systemctl -q is-active tailscaled.service && fail "tailscaled still runs after 'off'"

# 5. Welcome: installed, starts at login (not in this test: photon.smoke).
for f in /usr/bin/photon-welcome /etc/xdg/autostart/org.photon.Welcome.desktop /usr/share/applications/org.photon.Welcome.desktop; do
  [[ -e $f ]] || fail "missing $f"
done
info "welcome: credential $(ls /run/credentials/@system/ 2>/dev/null | tr '\n' ' '), running: $(pgrep -u "$user" -f '^photon-welcome' >/dev/null && echo yes || echo no)"

# The AirPlay page in Control Center, opened the way "AirPlay" in the menu
# opens it (photon-airplay settings), left on screen for the phase screenshot.
as_user photon-airplay settings > /run/photon-test-kcm.log 2>&1 &
sleep 15
if pgrep -u "$user" -f '^photon-control-center' >/dev/null; then info "Control Center: running"; else
  info "Control Center exited"; fi
grep -a -i -m5 'qml\|error\|warning' /run/photon-test-kcm.log | cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true
grep -aqi 'photon/ui.*error\|is not a type\|module "org.photon.ui" is not installed\|kcm_photon_airplay.*fail' /run/photon-test-kcm.log && fail "the AirPlay page did not load (see PHOTON_TEST_LOG lines)"
say "SHOT"; sleep 8   # Control Center on the AirPlay page, for the phase screenshot
# The wallet (reported only, for now): Roben is asked for its password at
# every boot. What the login manager's PAM files do with it, whether a wallet
# exists after an automatic login, and whether it is open.
say "INFO integrations: wallet pam: $(grep -rsH kwallet /etc/pam.d /usr/lib/pam.d 2>/dev/null | sed 's|^/[a-z/]*pam.d/||' | tr -s ' \t' ' ' | tr '\n' '|' | cut -c1-600)"
say "INFO integrations: wallet files: $(ls "$(getent passwd "$user" | cut -d: -f6)/.local/share/kwalletd" 2>&1 | tr '\n' ' ') ; kwalletd: $(pgrep -u "$user" -a 'kwalletd|ksecretd' | tr '\n' '|' | cut -c1-200)"
say "INFO integrations: wallet open: $(as_user timeout 10 busctl --user call org.kde.kwalletd6 /modules/kwalletd6 org.kde.KWallet isOpen s kdewallet 2>&1 | cut -c1-120) ; enabled: $(as_user timeout 10 busctl --user call org.kde.kwalletd6 /modules/kwalletd6 org.kde.KWallet isEnabled 2>&1 | cut -c1-80) ; secrets owner: $(as_user timeout 10 busctl --user status org.freedesktop.secrets 2>&1 | grep -m1 -i 'comm\|exe\|fail' | cut -c1-100)"
say "INFO integrations: wallet service: ksecretd isOpen: $(as_user timeout 10 busctl --user call org.kde.ksecretd /ksecretd org.kde.KWallet isOpen s kdewallet 2>&1 | cut -c1-100) ; locked: $(as_user timeout 10 busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/kdewallet org.freedesktop.Secret.Collection Locked 2>&1 | cut -c1-100) ; kwl bytes: $(stat -c %s "$(getent passwd "$user" | cut -d: -f6)/.local/share/kwalletd/kdewallet.kwl" 2>&1) ; log: $(journalctl -b --no-pager -o cat -g 'opened by PAM|Hash or environment' 2>/dev/null | tail -n 3 | tr '\n' '|' | cut -c1-240)"
# D-41: this VM logs in without a password, so the wallet must have been made
# and opened by photon-wallet; "remember" must work on a wallet that already
# exists, and must refuse a wrong password without changing anything.
home=$(getent passwd "$user" | cut -d: -f6)
wstatus=$(as_user timeout 20 photon-wallet status 2>&1 | tr -s ' ' | tr '\n' '|')
say "INFO integrations: photon-wallet: ${wstatus:0:200} ; unit: $(as_user systemctl --user is-active photon-wallet.service 2>&1)"
[[ $wstatus == *"remember: yes"* && $wstatus == *"open: yes"* ]] || {
  journalctl -b --no-pager -o cat _UID="$(id -u "$user")" -g 'photon-wallet' 2>/dev/null | tail -n 6 | dump
  fail "the wallet is not open after a login without a password"; }
[[ -s $home/.local/share/photon/wallet.password ]] || fail "no password kept for the wallet Photon made"
as_user timeout 20 photon-wallet forget > /dev/null 2>&1
wout=$(as_user timeout 40 photon-wallet remember --password-stdin < "$home/.local/share/photon/wallet.password" 2>&1)
wstatus=$(as_user timeout 20 photon-wallet status 2>&1 | tr -s ' ' | tr '\n' '|')
[[ $wout == Done.* && $wstatus == *"remember: yes"* && $wstatus == *"open: yes"* ]] || { dump <<< "$wout"; dump <<< "$wstatus"; fail "photon-wallet remember did not open an existing wallet"; }
before=$(sha256sum "$home/.local/share/photon/wallet.key" | cut -d' ' -f1)
wout=$(echo nope | as_user timeout 40 photon-wallet remember --password-stdin 2>&1) && fail "photon-wallet remember took a wrong password"
[[ $(sha256sum "$home/.local/share/photon/wallet.key" | cut -d' ' -f1) == "$before" ]] || fail "a wrong password changed the kept wallet key"
say "INFO integrations: wallet opens at login, remember works, a wrong password is refused"
say "PASS $phase"
