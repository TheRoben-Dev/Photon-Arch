#!/usr/bin/bash
# Zen's "make Zen your default browser" prompt (switched off in zen-browser-bin
# 2, through its policies) wrote ~/.local/share/applications/userapp-Zen-*.desktop:
# a copy of Zen with no icon, "Custom definition for Zen" as its comment, made
# the default browser in ~/.config/mimeapps.list. The launcher's and the
# panel's browser pin (preferred://browser) then showed that copy: "Zen", no
# icon. This points the defaults back at zen.desktop and moves the copies to
# ~/.local/state/photon/migrate/0003-backup/. Zen stays the default browser.
# Idempotent; never fails.
set -u
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
backup=${XDG_STATE_HOME:-$HOME/.local/state}/photon/migrate/0003-backup
[[ -d $apps ]] || exit 0

python3 - "$apps" "$backup" "${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list" "$apps/mimeapps.list" <<'PY' || true
import os, re, shlex, shutil, sys
apps, backup, *lists = sys.argv[1:]

def is_zen_copy(path):
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return False
    m = re.search(r"^Exec=(.*)$", text, re.M)
    if not m:
        return False
    try:
        prog = shlex.split(m.group(1))[0]
    except (ValueError, IndexError):
        return False
    return os.path.basename(prog) in ("zen", "zen-bin", "zen-browser") or prog.startswith("/opt/zen-browser")

copies = sorted(f for f in os.listdir(apps)
                if f.startswith("userapp-") and f.endswith(".desktop") and is_zen_copy(os.path.join(apps, f)))
if not copies:
    sys.exit(0)

for path in lists:
    if not os.path.isfile(path):
        continue
    lines = open(path, encoding="utf-8", errors="surrogateescape").read().split("\n")
    changed = False
    for n, line in enumerate(lines):
        key, sep, value = line.partition("=")
        if not sep or line.startswith("[") or not any(c in value for c in copies):
            continue
        seen, out = set(), []
        for entry in value.split(";"):
            entry = "zen.desktop" if entry in copies else entry
            if entry and entry not in seen:
                seen.add(entry)
                out.append(entry)
        new = key + "=" + ";".join(out) + (";" if value.endswith(";") else "")
        if new != line:
            lines[n], changed = new, True
    if changed:
        open(path, "w", encoding="utf-8", errors="surrogateescape").write("\n".join(lines))

os.makedirs(backup, exist_ok=True)
for f in copies:
    shutil.move(os.path.join(apps, f), os.path.join(backup, f))
print("moved " + " ".join(copies))
PY

command -v kbuildsycoca6 >/dev/null 2>&1 && kbuildsycoca6 >/dev/null 2>&1
exit 0
