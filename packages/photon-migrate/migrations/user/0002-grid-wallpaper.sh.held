#!/usr/bin/bash
# The desktop backdrop becomes "Photon Grid" (the Photon picture with glow
# pulses along its grid lines, D-36) for users who still have the plain
# Photon picture. Anyone who chose another picture or wallpaper type keeps it.
# Idempotent; never fails (a desktop without the plugin, or no desktop
# configuration at all, is simply left alone).
set -u
[[ -r /usr/share/plasma/wallpapers/org.photon.grid/metadata.json ]] || exit 0
rc=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc

if pgrep -u "$(id -u)" -x plasmashell >/dev/null 2>&1; then
  # The running desktop owns that file: ask it.
  busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s '
    var all = desktops();
    for (var i = 0; i < all.length; i++) {
        var d = all[i];
        if (d.wallpaperPlugin !== "org.kde.image") continue;
        d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
        var image = String(d.readConfig("Image", ""));
        if (image === "" || image.indexOf("/wallpapers/Photon") >= 0 || image.indexOf("Photon") === 0)
            d.wallpaperPlugin = "org.photon.grid";
    }' >/dev/null 2>&1 || true
  exit 0
fi

[[ -w $rc ]] || exit 0
python3 - "$rc" <<'PY' || true
import re, sys
path = sys.argv[1]
lines = open(path, encoding="utf-8", errors="surrogateescape").read().split("\n")
group, images, plugin_at = None, {}, {}
for n, line in enumerate(lines):
    if line.startswith("["):
        group = line
        continue
    m = re.fullmatch(r"\[Containments\]\[(\d+)\]", group or "")
    if m and line.strip() == "wallpaperplugin=org.kde.image":
        plugin_at[m.group(1)] = n
    m = re.fullmatch(r"\[Containments\]\[(\d+)\]\[Wallpaper\]\[org\.kde\.image\]\[General\]", group or "")
    if m and line.startswith("Image="):
        images[m.group(1)] = line[6:]
changed = False
for ident, n in plugin_at.items():
    image = images.get(ident, "")
    if image == "" or "/wallpapers/Photon" in image or image.startswith("Photon"):
        lines[n] = "wallpaperplugin=org.photon.grid"
        changed = True
if changed:
    open(path, "w", encoding="utf-8", errors="surrogateescape").write("\n".join(lines))
PY
exit 0
