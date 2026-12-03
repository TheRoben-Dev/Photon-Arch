#!/usr/bin/bash
# Plasma copies a colour scheme's colours into ~/.config/kdeglobals when the
# scheme is applied, so a desktop set up before Photon's palette became black,
# white and red (2026-12-01) still shows the old cyan-led colours: selection,
# focus rings, avatar rings, the launcher's markers. For a user whose scheme is
# one of Photon's, this copies the current scheme file's colours over the old
# copy. Another scheme, or no kdeglobals, is left alone. Idempotent; never fails.
set -u
globals=${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals
[[ -w $globals ]] || exit 0

python3 - "$globals" <<'PY' || exit 0
import os, re, sys
path = sys.argv[1]

def sections(text):
    """[(header or None, [lines])] in file order."""
    out, head, body = [], None, []
    for line in text.split("\n"):
        if line.startswith("[") and line.rstrip().endswith("]"):
            out.append((head, body))
            head, body = line.rstrip(), []
        else:
            body.append(line)
    out.append((head, body))
    return out

user = open(path, encoding="utf-8", errors="surrogateescape").read()
parts = sections(user)
scheme = None
for head, body in parts:
    if head == "[General]":
        for line in body:
            if line.startswith("ColorScheme="):
                scheme = line.split("=", 1)[1].strip()
if not scheme or not scheme.startswith("Photon"):
    sys.exit(0)
src = None
for d in [os.path.expanduser("~/.local/share/color-schemes"), "/usr/share/color-schemes"]:
    if os.path.isfile(f"{d}/{scheme}.colors"):
        src = f"{d}/{scheme}.colors"
        break
if not src:
    sys.exit(0)

wanted = re.compile(r"^\[(Colors:|ColorEffects:|WM\])")
fresh = {head: body for head, body in sections(open(src, encoding="utf-8").read()) if head and wanted.match(head)}

out, seen = [], set()
for head, body in parts:
    if head and head in fresh:
        seen.add(head)
        body = [l for l in fresh[head] if l.strip()] + [""]
    if head:
        out.append(head)
    out.extend(body)
for head, body in fresh.items():
    if head not in seen:
        out += [head] + [l for l in body if l.strip()] + [""]
new = "\n".join(out)
if new != user:
    open(path, "w", encoding="utf-8", errors="surrogateescape").write(new)
    print("refreshed the colours of " + scheme)
PY

# Running applications pick the colours up without a new login.
if command -v dbus-send >/dev/null 2>&1; then
  dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0 >/dev/null 2>&1
fi
exit 0
