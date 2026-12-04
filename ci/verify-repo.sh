#!/usr/bin/bash
# Verify a published (or locally built) repository from a clean Arch system.
#
#   ci/verify-repo.sh upgrade <base url>          stable -> testing upgrade test
#   ci/verify-repo.sh smoke <base url> <channel>  install from one channel
#
# <base url> is what 'Server = <base>/repo-<channel>' points at; file:// works.
# Run as root in a fresh archlinux container. It changes the system it runs on.
set -euo pipefail
mode=${1:?mode}; base=${2:?base url}; channel=${3:-stable}
here=$(cd "$(dirname "$0")" && pwd)

pass=0
ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$*"; }
fail() { printf '  FAIL %s\n' "$*" >&2; exit 1; }
check() { local d=$1; shift; if "$@"; then ok "$d"; else fail "$d"; fi; }
ver() { pacman -Q "$1" | awk '{print $2}'; }

echo "==> Preparing a clean pacman keyring"
pacman-key --init >/dev/null 2>&1
pacman-key --populate archlinux >/dev/null 2>&1
pacman -Sy --noconfirm --needed curl >/dev/null

start=stable; [[ $mode == smoke ]] && start=$channel
echo "==> Bootstrap from $base ($start)"
PHOTON_BASE_URL=$base bash "$here/bootstrap.sh" "$start" --yes

echo "==> Checks after install"
check "three base packages installed" pacman -Q photon-keyring photon-release photon-migrate
check "channel is $start" test "$(photon-channel get)" = "$start"
check "/etc/os-release identifies Photon Orchestrator" bash -c '. /etc/os-release; [[ $ID == photon-orchestrator && $ID_LIKE == arch ]]'
check "VERSION_ID matches the package version" bash -c '. /etc/os-release; [[ "$VERSION_ID-1" == "$(pacman -Q photon-release | cut -d" " -f2)" ]]'
check "pacman.conf includes the Photon repos once" test "$(grep -cxF 'Include = /etc/pacman.d/photon-repos.conf' /etc/pacman.conf)" = 1
check "repo key is locally signed in the pacman keyring" bash -c 'pacman-key --list-sigs 2>/dev/null | grep -q "Photon\|photon" || pacman-key --finger | grep -qi photon'
check "repos require signatures" bash -c '! grep -v "^#" /etc/pacman.d/photon-repos.conf | grep -q "SigLevel" || ! grep "SigLevel" /etc/pacman.d/photon-repos.conf | grep -qv "Required"'
check "system migration 0001 applied by the pacman hook" grep -qxF 0001-baseline /var/lib/photon/migrate/system.state
check "baseline marker written" test -s /var/lib/photon/installed-at
check "user migration unit is enabled for all users" test -L /usr/lib/systemd/user/default.target.wants/photon-migrate.service

if [[ $mode == smoke ]]; then
  echo "==> Smoke test passed ($pass checks)"; exit 0
fi

v1=$(ver photon-release)
echo "==> Switch to testing and upgrade (from $v1)"
check "no CI test migration before the upgrade" test ! -e /var/lib/photon/ci-test-migration
photon-channel set testing
pacman -Syu --noconfirm
v2=$(ver photon-release)
check "photon-release upgraded ($v1 -> $v2)" test "$(vercmp "$v2" "$v1")" = 1
check "channel is testing" test "$(photon-channel get)" = testing
check "os-release follows the upgrade" bash -c '. /etc/os-release; [[ "$VERSION_ID-1" == "'"$v2"'" ]]'
check "new migration delivered and run by the upgrade" grep -qxF 9999-ci-test /var/lib/photon/migrate/system.state
check "test migration ran exactly once" test "$(wc -l < /var/lib/photon/ci-test-migration)" = 1
photon-migrate --system
check "running migrations again changes nothing" test "$(wc -l < /var/lib/photon/ci-test-migration)" = 1
check "pacman.conf still includes the Photon repos once" test "$(grep -cxF 'Include = /etc/pacman.d/photon-repos.conf' /etc/pacman.conf)" = 1

echo "==> Switch back to stable"
photon-channel set stable
pacman -Sy >/dev/null
check "channel is stable" test "$(photon-channel get)" = stable
check "only [photon] is enabled on stable" bash -c '[[ "$(grep -c "^\[" /etc/pacman.d/photon-repos.conf)" == 1 ]] && grep -qx "\[photon\]" /etc/pacman.d/photon-repos.conf'
# App packages are built from release artifacts with hand-written depends:
# make sure every dependency exists in the repos (nothing is installed).
mapfile -t apps < <(pacman -Slq photon | grep -- '-bin$' || true)
if (( ${#apps[@]} )); then
  for a in "${apps[@]}"; do
    check "$a: dependencies resolve" bash -c "pacman -Sp --noconfirm '$a' >/dev/null"
  done
fi
# The meta packages: the same check, with multilib (Steam and the 32-bit
# libraries), which migration 0004 switched on.
check "multilib enabled by migration 0004" grep -qx '\[multilib\]' /etc/pacman.conf
pacman -Sy >/dev/null 2>&1 || true
for a in photon-desktop photon-airplay photon-gaming photon-gamemode photon-winapps photon-nvidia photon-integrations photon-apple photon-kcms sidra-bin photon-peripherals photon-control-center photon-welcome photon-guide photon-search photon-tailscale photon-claude-code photon-claude-desktop; do
  check "$a: dependencies resolve" bash -c "pacman -Sp --noconfirm '$a' 2>&1 >/dev/null | tail -n 5 >&2; exit \${PIPESTATUS[0]}"
done
# Apps photon-peripherals offers: each must install from the repos Photon uses.
# Reported for now; entries whose app is AUR-only get vendored (D-26).
missing=()
for p in $(tr -d '\n ' < "$here/../packages/photon-peripherals/peripherals.json" | grep -o '"pacman":\[[^]]*\]' | grep -o '"[a-z0-9.+_-]*"' | grep -v '"pacman"' | tr -d '"' | sort -u); do
  pacman -Sp --noconfirm "$p" >/dev/null 2>&1 || missing+=("$p")
done
echo "  info peripheral apps not installable from the repos: ${missing[*]:-none}"

echo "==> photon-apple against a fake /sys (D-25)"
pacman -S --noconfirm --needed photon-apple >/dev/null
f=$(mktemp -d)
mkdir -p "$f/bus/hid/drivers/apple" "$f/bus/hid/drivers/magicmouse" "$f/class/power_supply/hid-aa-battery" "$f/module/hid_apple/parameters"
fake_hid() { # dir name uniq driver
  mkdir -p "$f/bus/hid/devices/$1"
  printf 'HID_NAME=%s\nHID_UNIQ=%s\n' "$2" "$3" > "$f/bus/hid/devices/$1/uevent"
  ln -s "../../drivers/$4" "$f/bus/hid/devices/$1/driver"
}
fake_hid 0005:004C:029C.0001 'Magic Keyboard' aa apple
fake_hid 0003:05AC:0265.0002 'Apple Inc. Magic Trackpad' bb magicmouse
echo 64 > "$f/class/power_supply/hid-aa-battery/capacity"; ln -s "$f/bus/hid/devices/0005:004C:029C.0001" "$f/class/power_supply/hid-aa-battery/device"
echo 3 > "$f/module/hid_apple/parameters/fnmode"
check "photon-apple finds the keyboard and trackpad" bash -c "PHOTON_APPLE_SYS=$f photon-apple devices | grep -q 'keyboard  Magic Keyboard (bluetooth, battery 64%)' && PHOTON_APPLE_SYS=$f photon-apple detect trackpad"
check "photon-apple status is JSON" bash -c "PHOTON_APPLE_SYS=$f photon-apple status --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d[\"keyboard\"][\"fnmode\"]==\"3\" and len(d[\"devices\"])==2'"
check "root helper refuses bad values" bash -c "! PHOTON_APPLE_MODPROBE=$f/m.conf /usr/lib/photon/photon-apple-root keyboard 'fnmode=1;x' 2>/dev/null"
check "root helper writes the boot options" bash -c "PHOTON_APPLE_SYS=$f PHOTON_APPLE_MODPROBE=$f/m.conf /usr/lib/photon/photon-apple-root keyboard fnmode=2 iso_layout=1 && grep -qx 'options hid_apple fnmode=2 iso_layout=1' $f/m.conf && grep -qx 2 $f/module/hid_apple/parameters/fnmode"
if keyd help 2>&1 | grep -qw check; then
  check "keyd accepts the Mac-style shortcuts config" keyd check /usr/share/photon/apple/keyd-mac.conf
else
  echo "  skip keyd has no 'check' command in this version"
fi
check "iCloud is in KDE's DAV provider list" grep -qx 'X-DavGroupware-CalDavHost=caldav.icloud.com' /usr/share/akonadi/davgroupware-providers/icloud.desktop
check "photon-apple icloud status is JSON" bash -c "photon-apple icloud status --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d[\"connected\"] is False'"
check "photon-apple icloud refuses a bad code" bash -c "! photon-apple icloud code 12 2>/dev/null"
check "AirPods: BlueZ DeviceID goes in under [General] and comes out again" bash -c "printf '[General]\\n#Name = x\\n[Policy]\\n' > $f/bt.conf && cp $f/bt.conf $f/bt.orig && PHOTON_APPLE_BT_CONF=$f/bt.conf PHOTON_APPLE_SYSTEMCTL=true /usr/lib/photon/photon-apple-root airpods on && grep -qx 'DeviceID = bluetooth:004C:0000:0000' $f/bt.conf && PHOTON_APPLE_BT_CONF=$f/bt.conf PHOTON_APPLE_SYSTEMCTL=true /usr/lib/photon/photon-apple-root airpods off && [[ \"\$(<$f/bt.conf)\" == \"\$(<$f/bt.orig)\" ]]"
pacman -S --noconfirm --needed krfb >/dev/null 2>&1 || true
# A Qt GUI program: give it the offscreen platform, there is no display here.
(QT_QPA_PLATFORM=offscreen krfb-virtualmonitor --help 2>&1 || true) | sed 's/^/  krfb-virtualmonitor: /' | head -n 30
check "krfb-virtualmonitor takes the options photon-apple uses" bash -c 'h=$(QT_QPA_PLATFORM=offscreen krfb-virtualmonitor --help 2>&1); for o in --name --resolution --scale --password --port; do grep -q -- "$o" <<<"$h" || { echo "missing $o" >&2; exit 1; }; done'
check "AirDrop refuses an adapter that does not exist" bash -c "! /usr/lib/photon/photon-apple-root airdrop start nosuchwifi 2>/dev/null"
check "photon-apple airdrop status is JSON" bash -c "photon-apple airdrop status --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d[\"running\"] is False'"
check "Control Center section file installed" python3 -c "import json; assert json.load(open('/usr/share/photon/control-center/sections/apple-devices.json'))['title']"

echo "==> Apple symbols in KDE apps (D-25): KI18n loads qt_<LANGUAGE tag>.qm"
check "symbol catalogues installed" test -s /usr/share/qt6/translations/qt_en_Psym.qm -a -s /usr/share/qt6/translations/qt_en_Pmac.qm
pacman -S --noconfirm --needed ki18n qt6-base gcc >/dev/null 2>&1 || true
q=$(mktemp -d)
cat > "$q/t.cpp" <<'CPP'
#include <QGuiApplication>
#include <QKeySequence>
#include <QLocale>
#include <cstdio>
int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QCoreApplication::processEvents();
    std::printf("uiLanguages=%s\n", qPrintable(QLocale::system().uiLanguages().join(QLatin1Char(','))));
    for (const char *s : {"Ctrl+Shift+C", "Meta+Return", "Alt+Backspace", "Ctrl+Alt+Left"})
        std::printf("%s => %s\n", s, qPrintable(QKeySequence(QString::fromLatin1(s)).toString(QKeySequence::NativeText)));
}
CPP
# Linked against KF6I18n only for its startup function, as every KDE app is.
if g++ -std=c++17 -fPIC "$q/t.cpp" -o "$q/t" -I/usr/include/qt6 -I/usr/include/qt6/QtCore -I/usr/include/qt6/QtGui \
     -Wl,--no-as-needed -lKF6I18n -lQt6Gui -lQt6Core 2>"$q/cc.log"; then
  for lang in en_US en_Psym:en_US en_Pmac:en_US en_Psym:sv_SE; do
    QT_QPA_PLATFORM=offscreen LANG=en_US.UTF-8 LANGUAGE=$lang "$q/t" > "$q/out-${lang//:/-}" 2>/dev/null || true
    sed "s/^/  [$lang] /" "$q/out-${lang//:/-}"
  done
  check "plain English keeps Ctrl+Shift+C" grep -qx 'Ctrl+Shift+C => Ctrl+Shift+C' "$q/out-en_US"
  check "en_Psym shows ⌃ and ⇧, Meta as ⌘" bash -c "grep -q '^Ctrl+Shift+C => ⌃.⇧.C$' $q/out-en_Psym-en_US && grep -q '^Meta+Return => ⌘.↩$' $q/out-en_Psym-en_US"
  check "en_Pmac shows Control as ⌘" grep -q '^Ctrl+Shift+C => ⌘.⇧.C$' "$q/out-en_Pmac-en_US"
else
  sed 's/^/  cc: /' "$q/cc.log" | head -n 20; fail "could not build the KI18n test program"
fi
h=$(mktemp -d)
check "symbols on puts en_Psym first in Plasma's language list" bash -c "XDG_CONFIG_HOME=$h LANG=en_US.UTF-8 photon-apple symbols on >/dev/null && [[ \$(XDG_CONFIG_HOME=$h kreadconfig6 --file plasma-localerc --group Translations --key LANGUAGE) == en_Psym:en_US ]]"
check "symbols off takes it out again" bash -c "XDG_CONFIG_HOME=$h LANG=en_US.UTF-8 photon-apple symbols off >/dev/null && [[ -z \$(XDG_CONFIG_HOME=$h kreadconfig6 --file plasma-localerc --group Translations --key LANGUAGE) ]]"
check "symbols on keeps a non-English list untouched" bash -c "XDG_CONFIG_HOME=$h kwriteconfig6 --file plasma-localerc --group Translations --key LANGUAGE sv && XDG_CONFIG_HOME=$h photon-apple symbols on >/dev/null; [[ \$(XDG_CONFIG_HOME=$h kreadconfig6 --file plasma-localerc --group Translations --key LANGUAGE) == sv ]]"

echo "==> Per-user migrations"
id photon-ci >/dev/null 2>&1 || useradd -m photon-ci
runuser -u photon-ci -- photon-migrate --user
check "user migration recorded" runuser -u photon-ci -- test -s /home/photon-ci/.local/state/photon/migrate/user.state

echo "==> A failing migration stops the run and is retried"
t=$(mktemp -d); mkdir -p "$t/m/system"
printf '#!/usr/bin/bash\ntouch "$PHOTON_STATE_DIR/one"\n' > "$t/m/system/0001-ok.sh"
printf '#!/usr/bin/bash\n[[ -e "$PHOTON_STATE_DIR/fixed" ]]\n' > "$t/m/system/0002-fails.sh"
printf '#!/usr/bin/bash\ntouch "$PHOTON_STATE_DIR/three"\n' > "$t/m/system/0003-after.sh"
chmod +x "$t"/m/system/*.sh
export PHOTON_MIGRATIONS_DIR=$t/m PHOTON_STATE_DIR=$t/state
mkdir -p "$t/state"
check "runner exits non-zero on a failing migration" bash -c '! photon-migrate --system 2>/dev/null'
check "migration before the failure is applied" grep -qxF 0001-ok "$t/state/migrate/system.state"
check "failed migration is not marked applied" bash -c '! grep -qxF 0002-fails "'"$t"'/state/migrate/system.state"'
check "migrations after the failure did not run" test ! -e "$t/state/three"
touch "$t/state/fixed"
check "the failed migration succeeds on the next run" photon-migrate --system
check "later migrations then run" test -e "$t/state/three"
unset PHOTON_MIGRATIONS_DIR PHOTON_STATE_DIR

echo "==> Unsigned and tampered packages are rejected"
src=${base#file://}
if [[ $base == file://* ]]; then
  bad=$(mktemp -d); chmod 755 "$bad"
  cp -r "$src/repo-stable" "$bad/repo-stable"
  pkg=$(ls "$bad"/repo-stable/photon-migrate-*.pkg.tar.zst | head -1)
  # Change one byte in the middle without changing the size, so only the
  # signature (not the size check) can catch it.
  size=$(stat -c %s "$pkg")
  printf '\\x00' | dd of="$pkg" bs=1 seek=$((size / 2)) conv=notrunc status=none
  cmp -s "$pkg" "$src/repo-stable/$(basename "$pkg")" && printf '\\xff' | dd of="$pkg" bs=1 seek=$((size / 2)) conv=notrunc status=none
  rm -f /var/cache/pacman/pkg/photon-migrate-*
  echo "file://$bad" > /etc/photon/repo-base-url
  photon-channel set stable
  pacman -Sy >/dev/null
  out=$(pacman -S --noconfirm photon-migrate 2>&1) && fail "pacman installed a tampered package"
  printf '%s\n' "$out" | sed 's/^/    | /'
  ok "pacman refused the tampered package"
  check "the installed package is unchanged" test "$(ver photon-migrate)" = "$v2"
  check "the refusal is an integrity error" grep -qiE "signature|corrupt|invalid|checksum|integrity" <<<"$out"
  echo "$base" > /etc/photon/repo-base-url
  photon-channel set stable
fi

echo "==> All $pass checks passed"
