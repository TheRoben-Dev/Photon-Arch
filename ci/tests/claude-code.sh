#!/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# photon-claude-code's launcher (D-47), with Anthropic's installer stubbed:
# installs on first run, then only starts Claude Code, passes arguments
# through, reinstalls on request and fails cleanly without a network.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
launcher=$here/../../packages/photon-claude-code/claude
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
check() { local name=$1; shift; if "$@"; then echo "  ok   $name"; else echo "  FAIL $name"; fail=1; fi; }

mkdir -p "$t/bin" "$t/home"
# A fake curl that "downloads" an installer which counts its runs and puts a
# fake claude in ~/.local/bin, the way Anthropic's does.
cat > "$t/bin/curl" <<'STUB'
#!/usr/bin/bash
[[ -n ${OFFLINE:-} ]] && exit 6
while (( $# )); do [[ $1 == -o ]] && { out=$2; shift; }; shift; done
cat > "$out" <<'INST'
echo run >> "$HOME/installs"; echo "${1:-latest}" > "$HOME/channel"
mkdir -p "$HOME/.local/share/claude/versions" "$HOME/.local/bin"
printf '#!/usr/bin/bash\necho "real claude: $*"\n' > "$HOME/.local/share/claude/versions/9.9.9"
chmod +x "$HOME/.local/share/claude/versions/9.9.9"
ln -sfn "$HOME/.local/share/claude/versions/9.9.9" "$HOME/.local/bin/claude"
INST
STUB
chmod +x "$t/bin/curl"
run() { HOME=$t/home PATH=$t/bin:$PATH "$launcher" "$@" 2>/dev/null; }
installs() { wc -l < "$t/home/installs" 2>/dev/null || echo 0; }

echo "==> photon-claude-code launcher"
check "offline first run fails cleanly" bash -c "! OFFLINE=1 HOME='$t/home' PATH='$t/bin:$PATH' '$launcher' --version 2>/dev/null"
check "first run installs and starts it" [ "$(run --version)" = "real claude: --version" ]
check "installed once" [ "$(installs)" -eq 1 ]
check "default channel" [ "$(cat "$t/home/channel")" = latest ]
check "arguments pass through" [ "$(run -p 'a b' --model x)" = "real claude: -p a b --model x" ]
check "second run does not reinstall" [ "$(installs)" -eq 1 ]
check "--photon-reinstall reinstalls" [ "$(PHOTON_CLAUDE_CHANNEL=stable run --photon-reinstall doctor)" = "real claude: doctor" ]
check "channel passed to the installer" [ "$(cat "$t/home/channel")" = stable ]
check "reinstall counted" [ "$(installs)" -eq 2 ]
# ~/.local/bin/claude pointing back at the launcher must not loop.
rm -f "$t/home/.local/bin/claude"; ln -s "$launcher" "$t/home/.local/bin/claude"
check "a link back to the launcher reinstalls instead of looping" [ "$(timeout 5 bash -c "HOME='$t/home' PATH='$t/bin:$PATH' '$launcher' x 2>/dev/null")" = "real claude: x" ]
exit $fail
