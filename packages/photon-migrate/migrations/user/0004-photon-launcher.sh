#!/usr/bin/bash
# The panel's application launcher becomes Photon Launcher (org.photon.launcher,
# from photon-theme) where it is still Plasma's stock Kickoff. It takes
# Kickoff's place, keyboard shortcut and pinned apps (Kickoff keeps those in
# the activity database under its applet id; the new launcher is pointed at
# them). Kicker, Kickoff alternatives and other launchers are left alone.
# To go back: panel edit mode, right-click the launcher, Show Alternatives.
# Idempotent; never fails.
set -u
[[ -r /usr/share/plasma/plasmoids/org.photon.launcher/metadata.json ]] || exit 0
rc=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc

if pgrep -u "$(id -u)" -x plasmashell >/dev/null 2>&1; then
  # The running desktop owns that file: ask it.
  busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s '
    var all = panels();
    for (var p = 0; p < all.length; p++) {
        var old = all[p].widgets("org.kde.plasma.kickoff");
        for (var i = 0; i < old.length; i++) {
            var client = "org.kde.plasma.kickoff.favorites.instance-" + old[i].id;
            var at = old[i].index;
            var shortcut = old[i].globalShortcut;
            old[i].remove();
            var w = all[p].addWidget("org.photon.launcher");
            w.index = at;
            if (shortcut) w.globalShortcut = shortcut;
            w.currentConfigGroup = ["General"];
            w.writeConfig("favoritesClient", client);
            w.writeConfig("favoritesPortedToKAstats", true);
            w.reloadConfig();
        }
    }' >/dev/null 2>&1 || true
  exit 0
fi

[[ -w $rc ]] || exit 0
# Not running: the applet keeps its id (so its place and shortcut), and only
# its type changes.
python3 - "$rc" <<'PY' || true
import re, sys
path = sys.argv[1]
lines = open(path, encoding="utf-8", errors="surrogateescape").read().split("\n")
group, swapped = None, {}
for n, line in enumerate(lines):
    if line.startswith("["):
        group = line
        continue
    m = re.fullmatch(r"\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]", group or "")
    if m and line.strip() == "plugin=org.kde.plasma.kickoff":
        lines[n] = "plugin=org.photon.launcher"
        swapped[m.groups()] = True
if swapped:
    for (cont, applet) in swapped:
        head = f"[Containments][{cont}][Applets][{applet}][Configuration][General]"
        entries = [f"favoritesClient=org.kde.plasma.kickoff.favorites.instance-{applet}", "favoritesPortedToKAstats=true"]
        if head in lines:
            at = lines.index(head) + 1
            body_end = at
            while body_end < len(lines) and lines[body_end] and not lines[body_end].startswith("["):
                body_end += 1
            body = [l for l in lines[at:body_end] if not l.startswith(("favoritesClient=", "favoritesPortedToKAstats="))]
            lines[at:body_end] = body + entries
        else:
            lines += ["", head] + entries
    open(path, "w", encoding="utf-8", errors="surrogateescape").write("\n".join(lines))
PY
exit 0
