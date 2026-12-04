#!/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Unit test for the Looks (D-46): photon-theme's generate.py writes every
# Look, photon-look switches between them in a fake home (commands printed,
# not run), and photon-limine-theme --look puts a Look in a fake boot menu.
#   ci/tests/look.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
theme=$here/../../packages/photon-theme
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }

python3 "$theme/generate.py" --tokens "$theme/tokens.json" --looks "$theme/looks.json" \
  --wallpaper-size 640x360 "$t/tree" > /dev/null
share=$t/tree/usr/share
looks=$share/photon/theme/looks
ids=$(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))["looks"]))' "$theme/looks.json")
for id in $ids; do
  m=$looks/$id/look.json
  check "$id: manifest, Look.qml, boot menu" "[[ -s $m && -s $looks/$id/Look.qml && -s $looks/$id/limine.conf ]]"
  for key in colorScheme kvantum aurorae plasmaStyle icons wallpaper; do
    n=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])' "$m" "$key")
    case $key in
      colorScheme) f=$share/color-schemes/$n.colors ;;
      kvantum) f=$share/Kvantum/$n/$n.kvconfig ;;
      aurorae) f=$share/aurorae/themes/$n/decoration.svg ;;
      plasmaStyle) f=$share/plasma/desktoptheme/$n/metadata.json ;;
      icons) f=$share/icons/$n/index.theme ;;
      wallpaper) f=$share/wallpapers/$n/metadata.json ;;
    esac
    [[ -e $f ]] || { echo "FAIL $id: $key $n has no $f"; fails=$((fails + 1)); }
  done
  for f in $(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))["folders"].values()))' "$m"); do
    [[ -e $share/icons/$f/index.theme ]] || { echo "FAIL $id: folder theme $f missing"; fails=$((fails + 1)); }
  done
done
check "Paper's icons fall back to light Breeze" "grep -q '^Inherits=breeze,breeze-dark' $share/icons/PhotonPaper/index.theme"
check "Mono has no red in its colour scheme" "! grep -qi '227,38,60' $share/color-schemes/PhotonMono.colors"

# photon-look, in a fake home.
export HOME=$t/home XDG_CONFIG_HOME=$t/home/.config XDG_DATA_HOME=$t/home/.local/share
export PHOTON_LOOK_DIR=$looks PHOTON_LOOK_DRYRUN=1
mkdir -p "$XDG_CONFIG_HOME"
printf '[General]\nColorScheme=Mine\n\n[KDE]\nSingleClick=false\n' > "$XDG_CONFIG_HOME/kdeglobals"
look() { python3 "$theme/photon-look" "$@"; }
st() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$XDG_CONFIG_HOME/photon/look.json" "$1"; }

check "list: every Look, the default active" \
  "[[ \$(look list --json | python3 -c 'import json,sys; l=json.load(sys.stdin); print(len(l), [m[\"id\"] for m in l if m[\"active\"]][0])') == '$(wc -w <<< "$ids") dossier' ]]"
out=$(look set paper)
check "set: colour scheme" "grep -q 'plasma-apply-colorscheme PhotonPaper' <<< \"\$out\""
check "set: Plasma style" "grep -q 'plasma-apply-desktoptheme PhotonPaper' <<< \"\$out\""
check "set: icons (graphite folders)" "grep -q 'plasma-changeicons PhotonPaper\$' <<< \"\$out\""
check "set: wallpaper follows only Photon's own" "grep -q 'org.photon.grid.paper' <<< \"\$out\""
check "set: Kvantum" "grep -qx 'theme=PhotonPaper' $XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig"
check "set: window frames" "grep -qx 'theme=__aurorae__svg__PhotonPaper' $XDG_CONFIG_HOME/kwinrc"
check "set: Konsole" "grep -qx 'ColorScheme=PhotonPaper' $XDG_DATA_HOME/konsole/Photon.profile"
check "set: photon-ui Look.qml" "[[ \$(readlink $XDG_DATA_HOME/photon/look/Look.qml) == $looks/paper/Look.qml ]]"
check "set: saved, with the step before" "[[ \$(st 'd[\"look\"], d[\"previous\"][\"look\"]') == \"('paper', 'dossier')\" ]]"
out=$(look folders red-tab)
check "folders: the Look's red-tab theme" "grep -q 'plasma-changeicons PhotonPaper-RedTab' <<< \"\$out\""
look motion reduced > /dev/null
check "motion: animation speed, other keys kept" \
  "grep -qx 'AnimationDurationFactor=0.5' $XDG_CONFIG_HOME/kdeglobals && grep -qx 'ColorScheme=Mine' $XDG_CONFIG_HOME/kdeglobals && grep -qx 'SingleClick=false' $XDG_CONFIG_HOME/kdeglobals"
out=$(look panel island)
check "panel: island fits its contents" "grep -q 'lengthMode = \"fit\"' <<< \"\$out\""
look undo > /dev/null
check "undo: the panel goes back" "[[ \$(st 'd[\"panel\"]') == classic ]]"
look undo > /dev/null
check "undo twice: redo" "[[ \$(st 'd[\"panel\"]') == island ]]"
look set dossier > /dev/null
check "default Look: photon-ui's built-in palette (no link)" "[[ ! -e $XDG_DATA_HOME/photon/look/Look.qml && ! -L $XDG_DATA_HOME/photon/look/Look.qml ]]"
check "unknown Look refused" "! look set nosuch 2>/dev/null"
check "unknown panel refused" "! look panel sideways 2>/dev/null"

# The boot menu.
mkdir -p "$t/esp"
printf 'timeout: 3\n\n/Photon\n    protocol: linux\n' > "$t/esp/limine.conf"
PHOTON_THEME_DIR=$share/photon/theme PHOTON_LIMINE_CONF=$t/esp/limine.conf PHOTON_BOOT_LOOK_FILE=$t/boot-look \
  bash "$theme/photon-limine-theme" --look paper
check "boot: the Look's colours" "grep -q \"^backdrop: \$(grep '^backdrop' $looks/paper/limine.conf | cut -d' ' -f2)\" $t/esp/limine.conf"
check "boot: wallpaper carries its checksum (Secure Boot skips files without one)" \
  "grep -qx \"wallpaper: boot():/photon/boot-wallpaper.png#\$(b2sum $t/esp/photon/boot-wallpaper.png | cut -d' ' -f1)\" $t/esp/limine.conf"
check "boot: entries kept" "grep -q '^/Photon' $t/esp/limine.conf && grep -q '^timeout: 3' $t/esp/limine.conf"
check "boot: the Look's picture" "cmp -s $looks/paper/boot-wallpaper.png $t/esp/photon/boot-wallpaper.png"
check "boot: remembered" "[[ \$(cat $t/boot-look) == paper ]]"
check "boot: unknown Look refused" "! PHOTON_THEME_DIR=$share/photon/theme PHOTON_LIMINE_CONF=$t/esp/limine.conf PHOTON_BOOT_LOOK_FILE=$t/boot-look bash $theme/photon-limine-theme --look ../x 2>/dev/null"

echo "$fails failure(s)"
[[ $fails -eq 0 ]]
