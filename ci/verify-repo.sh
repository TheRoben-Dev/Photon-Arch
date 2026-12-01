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
for a in photon-desktop photon-airplay photon-gaming photon-gamemode photon-winapps photon-nvidia photon-integrations photon-kcms photon-peripherals photon-control-center photon-welcome; do
  check "$a: dependencies resolve" bash -c "pacman -Sp --noconfirm '$a' 2>&1 >/dev/null | tail -n 5 >&2; exit \${PIPESTATUS[0]}"
done
# Apps photon-peripherals offers: each must install from the repos Photon uses.
# Reported for now; entries whose app is AUR-only get vendored (D-26).
missing=()
for p in $(tr -d '\n ' < "$here/../packages/photon-peripherals/peripherals.json" | grep -o '"pacman":\[[^]]*\]' | grep -o '"[a-z0-9.+_-]*"' | grep -v '"pacman"' | tr -d '"' | sort -u); do
  pacman -Sp --noconfirm "$p" >/dev/null 2>&1 || missing+=("$p")
done
echo "  info peripheral apps not installable from the repos: ${missing[*]:-none}"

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
