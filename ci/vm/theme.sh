#!/usr/bin/bash
# Theme check for ci/install-test.sh. Runs as root inside the installed
# system once the desktop is up. Two phases, one boot each:
#   theme     checks that the Nightgrid parts are installed and selected,
#             then leaves a file manager, System Settings and a terminal open
#   launcher  opens the application launcher over the desktop
#   gtk       opens a GTK window with the usual controls
#   icons     opens the icon theme picker, where the folder finish is chosen
#   lockkeys  presses Caps Lock and shows Photon's lock-key strip
#   looks     switches to the Paper Look with photon-look, checks what changed,
#             shows Control Center > Looks, and switches back
#   widgets   puts Photon's desktop widgets on the desktop, checks they load
#             without QML errors, then switches to Paper so the screenshot
#             shows them following the Look live
# install-test.sh takes the screenshot when the phase reports done, so
# whatever this script leaves on the screen is what a reviewer sees.
set -u
phase=${1:-theme}
out=${PHOTON_SMOKE_OUT:-/dev/ttyS0}
say() { printf 'PHOTON_TEST_%s\r\n' "$*" > "$out" 2>/dev/null || true; }
dump() { cut -c1-220 | sed 's/^/PHOTON_TEST_LOG /; s/$/\r/' > "$out" 2>/dev/null || true; }
fail() { say "FAIL $phase: $*"; exit 1; }

user=$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { print $1; exit }')
envfile=/run/photon-test-env
tr '\0' '\n' < "/proc/$(pgrep -u "$user" -x plasmashell | head -n1)/environ" 2>/dev/null \
  | grep -E '^(DISPLAY|WAYLAND_DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_[A-Z_]+|LANG|LC_[A-Z]+|HOME|USER|PATH|QT_[A-Z_]+|KDE_[A-Z_]+)=' > "$envfile"
as_user() {
  local -a vars; mapfile -t vars < "$envfile"
  runuser -u "$user" -- env -i "${vars[@]}" "$@"
}
open() { as_user setsid "$@" > /dev/null 2>&1 & }

if [[ $phase == theme ]]; then
  for f in /usr/share/aurorae/themes/Photon/decoration.svg /usr/share/aurorae/themes/Photon/Photonrc \
           /usr/share/plasma/desktoptheme/Photon/widgets/panel-background.svg \
           /usr/share/icons/Photon/index.theme /usr/share/icons/Photon/places/scalable/folder.svg \
           /usr/share/plasma/look-and-feel/org.photon.nightgrid.desktop/contents/splash/Splash.qml \
           /usr/share/Kvantum/Photon/Photon.svg /usr/share/Kvantum/Photon/Photon.kvconfig /etc/xdg/Kvantum/kvantum.kvconfig \
           /usr/lib/qt6/plugins/styles/libkvantum.so \
           /usr/lib/qt6/plugins/org.kde.kdecoration3/org.kde.kwin.aurorae.so; do
    [[ -e $f ]] || fail "missing $f"
  done
  # The icon theme beyond folders, and the sound theme.
  for f in apps/scalable/org.photon.Welcome.svg apps/small/systemsettings.svg preferences/scalable/preferences-desktop-color.svg \
           devices/scalable/computer.svg mimetypes/scalable/text-plain.svg status/small/audio-volume-high.svg status/small@2x \
           actions/scalable/edit-copy.svg actions/scalable/go-next-symbolic.svg actions/scalable@2x \
           animations/scalable/process-working.svg emotes/scalable/face-smile.svg status/scalable/klipper-symbolic.svg; do
    [[ -e /usr/share/icons/Photon/$f ]] || fail "missing icon $f"
  done
  [[ -s /usr/share/icons/hicolor/scalable/apps/org.photon.Welcome.svg ]] || fail "Welcome has no icon outside the Photon icon theme"
  [[ -s /usr/share/sounds/Photon/index.theme && -s /usr/share/sounds/Photon/stereo/dialog-information.wav ]] || fail "the Photon sound theme is missing"
  [[ -d /usr/share/sounds/ocean ]] || fail "the sound theme Photon inherits (ocean) is missing"
  # No stock sound left (2026-12-04): every name of the freedesktop theme is drawn here.
  for f in message-new-email window-attention camera-shutter network-connectivity-lost audio-channel-front-left; do
    [[ -s /usr/share/sounds/Photon/stereo/$f.wav ]] || fail "the Photon sound theme has no $f"
  done
  [[ -s /usr/share/sounds/Photon-Dossier/index.theme && -s /usr/share/sounds/Photon-Dossier/stereo/dialog-information.wav ]] \
    || fail "the Photon Dossier sound theme is missing"
  sound=$(as_user kreadconfig6 --file kdeglobals --group Sounds --key Theme)
  [[ $sound == Photon ]] || fail "the sound theme is '$sound', not Photon"
  if command -v canberra-gtk-play >/dev/null; then
    say "INFO theme: canberra-gtk-play dialog-information: $(as_user env CANBERRA_DRIVER=null canberra-gtk-play -i dialog-information 2>&1 | head -n1; echo "exit ${PIPESTATUS[0]}")"
  fi
  # The login sound plays by default (D-35) and can be switched off. Since
  # D-40 the power animations' service plays it, with its picture.
  [[ -x /usr/bin/photon-login-sound && -x /usr/bin/photon-curtain ]] || fail "the login sound player is missing"
  [[ ! -e /etc/xdg/autostart/photon-login-sound.desktop ]] || fail "the old login sound autostart entry is still there (it would play twice)"
  [[ -s /usr/share/sounds/Photon/stereo/desktop-login.wav ]] || fail "the Photon sound theme has no login sound"
  command -v pw-play >/dev/null || fail "pw-play, which plays the login sound, is missing"
  [[ $(as_user photon-login-sound status) == true ]] || fail "the login sound is not on by default"
  # The animated backdrop (D-36): installed, the new user's wallpaper type,
  # and loaded without QML errors. Its two optional parts (window state,
  # power source) may be missing on a Plasma release; that is reported.
  grid=/usr/share/plasma/wallpapers/org.photon.grid
  for f in metadata.json contents/ui/main.qml contents/ui/config.qml contents/ui/Windows.qml contents/ui/Power.qml \
           contents/config/main.xml contents/images/wordmark.png; do
    [[ -s $grid/$f ]] || fail "missing $grid/$f"
  done
  rc=$(getent passwd "$user" | cut -d: -f6)/.config/plasma-org.kde.plasma.desktop-appletsrc
  wp=$(grep -m1 '^wallpaperplugin=' "$rc" 2>/dev/null | cut -d= -f2)
  if [[ -z $wp ]]; then say "INFO theme: the desktop has not written its wallpaper type yet"
  else [[ $wp == org.photon.grid ]] || fail "the desktop's wallpaper type is '$wp', not org.photon.grid"; fi
  gridlog=$(journalctl -b --no-pager -o cat 2>/dev/null | grep -i 'org\.photon\.grid\|photon grid:' | sort -u | head -n 12)
  bad=$(grep -v 'photon grid:\|Windows\.qml\|Power\.qml' <<< "$gridlog" | grep . || true)
  [[ -z $bad ]] || { dump <<< "$bad"; fail "the grid wallpaper logged errors"; }
  say "INFO theme: grid wallpaper log: $(tr '\n' '|' <<< "${gridlog:-none}" | cut -c1-400)"
  icons=$(as_user kreadconfig6 --file kdeglobals --group Icons --key Theme)
  style=$(as_user kreadconfig6 --file plasmarc --group Theme --key name)
  deco=$(as_user kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme)
  scheme=$(as_user kreadconfig6 --file kdeglobals --group General --key ColorScheme)
  say "INFO theme: icons=$icons plasma=$style decoration=$deco scheme=$scheme"
  # For the Screening integration: who pulls Spectacle in (it also claims Print).
  # Screening takes the screenshots: Spectacle and the meta package that pulls it in are not installed.
  pacman -Qq spectacle >/dev/null 2>&1 && fail "Spectacle is installed"
  pacman -Qq plasma-meta >/dev/null 2>&1 && fail "plasma-meta is installed (it depends on Spectacle)"
  # No one else's outage may block OS updates (D-32): pacman.conf holds only
  # Arch's and Photon's repositories.
  other=$(pacman-conf --repo-list | grep -vxE 'core|extra|multilib|photon(-[a-z]+)?' | tr '\n' ' ')
  [[ -z $other ]] || fail "third-party repository in pacman.conf: $other"
  say "INFO theme: repositories: $(pacman-conf --repo-list | tr '\n' ' ')"
  pacman -Q fluxer >/dev/null 2>&1 || fail "Fluxer is not installed"
  [[ $(pacman -Qi fluxer | sed -n 's/^Packager *: //p') != *Fluxer* ]] || fail "fluxer is Fluxer's own build, not the one from [photon]"
  [[ $(stat -c %a /opt/fluxer/chrome-sandbox 2>/dev/null) == 4755 ]] || fail "Fluxer's chrome-sandbox lost its setuid bit"
  # Web browser (D-29).
  pacman -Q zen-browser-bin >/dev/null 2>&1 || fail "Zen is not installed"
  pacman -Q firefox >/dev/null 2>&1 && fail "Firefox is still installed"
  browser=$(as_user xdg-mime query default x-scheme-handler/https)
  [[ $browser == zen.desktop ]] || fail "web links open with '$browser', not Zen"
  pdf=$(as_user xdg-mime query default application/pdf)
  [[ $pdf == org.kde.okular.desktop ]] || fail "PDFs open with '$pdf', not Okular"
  # Mouse pointer: Photon's arrow, the other shapes from Breeze.
  [[ -s /usr/share/icons/Photon-cursors/cursors/default && -d /usr/share/icons/breeze_cursors/cursors ]] || fail "the pointer theme or the Breeze pointers it inherits are missing"
  for f in wait progress not-allowed grab grabbing crosshair help copy alias col-resize; do
    [[ -e /usr/share/icons/Photon-cursors/cursors/$f ]] || fail "the pointer theme has no $f pointer"
  done
  pointer=$(as_user kreadconfig6 --file kcminputrc --group Mouse --key cursorTheme)
  [[ $pointer == Photon-cursors ]] || fail "the pointer theme is '$pointer', not Photon-cursors"
  # Boot splash: on after a fresh install, in the initramfs, and Plymouth ran with the theme.
  [[ $(photon-boot-splash status) == "boot splash: on" ]] || fail "the boot splash is off after the install ($(photon-boot-splash status 2>&1))"
  grep -qw splash /proc/cmdline || fail "'splash' is not on the kernel command line: $(cut -c1-160 /proc/cmdline)"
  [[ $(plymouth-set-default-theme) == photon ]] || fail "the Plymouth theme is '$(plymouth-set-default-theme)', not photon"
  # limine-entry-tool keeps them as /boot/<machine id>/<kernel>/initramfs.
  n=0
  for img in /boot/*/*/initramfs; do
    [[ -f $img ]] || continue
    n=$((n + 1))
    lsinitcpio "$img" 2>/dev/null | grep -q 'plymouth/themes/photon/photon.script' || fail "the initramfs $img does not hold the splash theme"
  done
  (( n > 0 )) || fail "found no initramfs under /boot/*/*/ to look into: $(ls /boot /boot/*/ 2>/dev/null | tr '\n' ' ' | cut -c1-200)"
  say "INFO theme: other images on the ESP: $(ls /boot/*.img 2>/dev/null | tr '\n' ' ')"
  say "INFO theme: splash: $(photon-boot-splash status) plymouth-start=$(systemctl show plymouth-start.service -p ActiveState,Result --value | tr '\n' ' ') renderer: $(journalctl -b -t plymouthd --no-pager -o cat 2>/dev/null | tail -n 2 | tr '\n' ' ' | cut -c1-160)"
  # GTK applications take their colours from the colour scheme (kde-gtk-config writes them at login).
  home=$(getent passwd "$user" | cut -d: -f6)
  say "INFO theme: gtk: theme=$(sed -n 's/^gtk-theme-name=//p' "$home/.config/gtk-3.0/settings.ini" 2>/dev/null) colors.css=$([[ -s $home/.config/gtk-3.0/colors.css ]] && echo yes || echo no) gtk4=$([[ -s $home/.config/gtk-4.0/colors.css ]] && echo yes || echo no)"
  [[ $icons == Photon ]] || fail "the icon theme is '$icons', not Photon"
  [[ $style == Photon ]] || fail "the Plasma style is '$style', not Photon"
  [[ $deco == __aurorae__svg__Photon ]] || fail "the window decoration is '$deco'"
  widget=$(as_user kreadconfig6 --file kdeglobals --group KDE --key widgetStyle)
  [[ $widget == kvantum ]] || fail "the widget style is '$widget', not kvantum"
  # Nightgrid's yellow must not be a desktop role any more.
  grep -q '243,230,0' /usr/share/color-schemes/PhotonNightgrid.colors && fail "the colour scheme still uses the yellow accent"

  open systemsettings
  sleep 10
  open konsole --hold -e bash -c 'printf "\033[36m// PHOTON.ORCHESTRATOR\033[0m\n\n"; ls --color=always -la /usr/share/photon/theme /usr/share/icons/Photon; printf "\n\033[35m> \033[0mready\n"'
  sleep 10
  say "SHOT"; sleep 8
  as_user qdbus6 org.kde.KWin /KWin supportInformation 2>/dev/null | grep -i -m3 'decoration\|plugin:' | dump
  journalctl -b --no-pager -g 'aurorae|kdecoration' -n 6 2>/dev/null | dump
  for p in systemsettings konsole; do
    pgrep -u "$user" -x "$p" >/dev/null || say "INFO theme: $p is not running"
  done
elif [[ $phase == files ]]; then
  open dolphin --new-window /usr/share
  sleep 12
  pgrep -u "$user" -x dolphin >/dev/null || say "INFO files: dolphin is not running"
  say "SHOT"; sleep 8
elif [[ $phase == icons ]]; then
  # The folder finish is a choice between icon themes: all four must be there
  # and inherit Photon, and the picker is what the reviewer sees.
  for t in Photon-RedTab Photon-Outline Photon-Light; do
    [[ -s /usr/share/icons/$t/places/scalable/folder.svg ]] || fail "icon theme $t has no folder"
    grep -q '^Inherits=Photon,' "/usr/share/icons/$t/index.theme" || fail "icon theme $t does not inherit Photon"
  done
  open systemsettings kcm_icons
  sleep 14
  pgrep -u "$user" -x systemsettings >/dev/null || say "INFO icons: System Settings is not running"
  say "SHOT"; sleep 8
elif [[ $phase == gtk ]]; then
  # A GTK 3 window with the usual controls, to show what GTK applications
  # look like (Breeze's GTK theme with the colour scheme's colours). Reported:
  # the picture is the result, and a system without PyGObject only says so.
  cat > /run/photon-gtk-demo.py <<'PY'
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk
w = Gtk.Window(title="GTK application")
w.set_default_size(760, 520)
hb = Gtk.HeaderBar(title="GTK application", subtitle="Breeze GTK, Photon colours", show_close_button=True)
hb.pack_start(Gtk.Button(label="Open"))
w.set_titlebar(hb)
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14, margin=22)
row = Gtk.Box(spacing=10)
ok = Gtk.Button(label="Suggested"); ok.get_style_context().add_class("suggested-action")
bad = Gtk.Button(label="Destructive"); bad.get_style_context().add_class("destructive-action")
for b in (Gtk.Button(label="Button"), ok, bad, Gtk.ToggleButton(label="Toggled", active=True)):
    row.pack_start(b, False, False, 0)
box.pack_start(row, False, False, 0)
entry = Gtk.Entry(text="Text field"); box.pack_start(entry, False, False, 0)
row = Gtk.Box(spacing=18)
row.pack_start(Gtk.CheckButton(label="Check box", active=True), False, False, 0)
row.pack_start(Gtk.RadioButton(label="Radio button"), False, False, 0)
row.pack_start(Gtk.Switch(active=True), False, False, 0)
combo = Gtk.ComboBoxText(); combo.append_text("Drop-down list"); combo.set_active(0)
row.pack_start(combo, False, False, 0)
box.pack_start(row, False, False, 0)
box.pack_start(Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1), False, False, 0)
bar = Gtk.ProgressBar(fraction=0.6); box.pack_start(bar, False, False, 0)
nb = Gtk.Notebook()
store = Gtk.ListStore(str, str)
for a, b in (("photon-theme", "Nightgrid look"), ("photon-idle", "Idle Node"), ("photon-gamemode", "Game Mode"), ("photon-boot", "Limine and snapshots")):
    store.append([a, b])
tree = Gtk.TreeView(model=store)
for i, t in enumerate(("Package", "What")):
    tree.append_column(Gtk.TreeViewColumn(t, Gtk.CellRendererText(), text=i))
tree.get_selection().select_path(1)
sw = Gtk.ScrolledWindow(); sw.add(tree)
nb.append_page(sw, Gtk.Label(label="List"))
nb.append_page(Gtk.Label(label="Second tab"), Gtk.Label(label="Tab"))
box.pack_start(nb, True, True, 0)
w.add(box); w.connect("destroy", Gtk.main_quit); w.show_all(); Gtk.main()
PY
  chmod 644 /run/photon-gtk-demo.py
  if as_user python3 -c 'import gi; gi.require_version("Gtk", "3.0"); from gi.repository import Gtk' 2>/dev/null; then
    open python3 /run/photon-gtk-demo.py
    sleep 12
    pgrep -u "$user" -f photon-gtk-demo.py >/dev/null || say "INFO gtk: the demo window is not running"
    say "INFO gtk: theme=$(as_user gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null) pointer=$(as_user gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null)"
  else
    say "INFO gtk: no PyGObject with GTK 3 on this system, no picture"
  fi
  say "SHOT"; sleep 8
elif [[ $phase == launcher ]]; then
  # Photon Launcher replaces Kickoff on a new user's panel, and loads without QML errors.
  [[ -s /usr/share/plasma/plasmoids/org.photon.launcher/contents/ui/main.qml && -s /usr/share/plasma/plasmoids/org.photon.launcher/contents/ui/tokens.js ]] \
    || fail "the Photon launcher is not installed"
  rc=$(getent passwd "$user" | cut -d: -f6)/.config/plasma-org.kde.plasma.desktop-appletsrc
  grep -q '^plugin=org.photon.launcher$' "$rc" || fail "the panel has no Photon launcher: $(grep -m3 '^plugin=org.kde.plasma.kick' "$rc" | tr '\n' ' ')"
  grep -q '^plugin=org.kde.plasma.kickoff$' "$rc" && fail "Kickoff is still on the panel"
  # Search by meaning (D-43): the KRunner service answers, and a plain
  # question finds the right settings page first.
  [[ -s /usr/share/krunner/dbusplugins/org.photon.search.desktop && -s /usr/share/photon-search/wordllama.safetensors ]] \
    || fail "photon-search is not installed"
  reply=$(as_user timeout 90 busctl --user call org.photon.search /runner org.kde.krunner1 Match s "make the screen warmer" 2>&1)
  say "INFO launcher: search 'make the screen warmer': $(cut -c1-300 <<< "$reply")"
  grep -qE '^a\(sssida\{sv\}\) [1-9][0-9]* "page:kcm_nightlight"' <<< "$reply" || fail "search by meaning did not put Night Light first"
  for q in "connect my headphones" "check for updates" "take a screenshot" "lock the computer"; do
    say "INFO launcher: search '$q': $(as_user timeout 30 photon-search --json "$q" 2>&1 | cut -c1-200)"
  done
  # The launcher follows the active Look (D-46): photon-look links the Look's
  # Look.qml into the user's data folder, and the launcher reads it each time
  # it opens. A light test Look, so the picture shows paper, not the dossier.
  home=$(getent passwd "$user" | cut -d: -f6)
  as_user mkdir -p "$home/.local/share/photon/look" "$home/.local/share/photon-test"
  as_user tee "$home/.local/share/photon-test/Look.qml" > /dev/null <<'QML'
import QtQuick
QtObject {
    readonly property color bg_0: "#ECEAE5"
    readonly property color bg_1: "#E2DFD9"
    readonly property color bg_2: "#D6D3CC"
    readonly property color line: "#C4C0B8"
    readonly property color text_0: "#111113"
    readonly property color text_1: "#4E4C48"
    readonly property color magenta: "#D11F35"
}
QML
  as_user ln -sfn "$home/.local/share/photon-test/Look.qml" "$home/.local/share/photon/look/Look.qml"
  as_user qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu > /dev/null 2>&1 \
    || say "INFO launcher: could not open the application launcher"
  sleep 8
  qmllog=$(journalctl -b --no-pager -o cat 2>/dev/null | grep -i 'org\.photon\.launcher' | sort -u | head -n 12)
  say "INFO launcher: log: $(tr '\n' '|' <<< "${qmllog:-none}" | cut -c1-600)"
  grep -qiE 'error|is not a type|not installed|ReferenceError|TypeError|cannot read the Look' <<< "$qmllog" && { dump <<< "$qmllog"; fail "the Photon launcher logged QML errors"; }
  say "SHOT"; sleep 8
  rm -f "$home/.local/share/photon/look/Look.qml"; rm -rf "$home/.local/share/photon-test"
fi
if [[ $phase == looks ]]; then
  # The Looks (D-46): every Look is installed, and switching one changes the
  # user's colour scheme, Plasma style, window frames, controls, icons and
  # photon-ui palette in the running session. The screenshot is the Looks
  # page in Paper with the panel along the top; then everything goes back.
  [[ -s /usr/share/photon/theme/looks/index.json ]] || fail "no Looks installed"
  as_user photon-look list | dump
  # (not $out: that is where say and dump write)
  res=$(as_user photon-look set paper 2>&1) || { dump <<< "$res"; fail "photon-look set paper failed"; }
  [[ -n $res ]] && dump <<< "$res"
  as_user photon-look panel top 2>&1 | dump
  cfg=$(as_user sh -c 'echo ${XDG_CONFIG_HOME:-$HOME/.config}')
  data=$(as_user sh -c 'echo ${XDG_DATA_HOME:-$HOME/.local/share}')
  grep -qx 'ColorScheme=PhotonPaper' "$cfg/kdeglobals" || { grep -A2 '^\[General\]' "$cfg/kdeglobals" | dump; fail "the colour scheme did not change"; }
  grep -q '^Theme=PhotonPaper' "$cfg/kdeglobals" || fail "the icon theme did not change"
  grep -qx 'name=PhotonPaper' "$cfg/plasmarc" || fail "the Plasma style did not change"
  grep -qx 'theme=PhotonPaper' "$cfg/Kvantum/kvantum.kvconfig" || fail "the Kvantum theme did not change"
  grep -qx 'theme=__aurorae__svg__PhotonPaper' "$cfg/kwinrc" || fail "the window frames did not change"
  [[ $(readlink "$data/photon/look/Look.qml") == /usr/share/photon/theme/looks/paper/Look.qml ]] || fail "photon-ui's Look.qml is not linked"
  sleep 3
  open photon-control-center kcm_photon_looks
  sleep 14
  say "SHOT"; sleep 9
  pkill -u "$user" -x photon-control-center || true
  as_user photon-look set dossier > /dev/null 2>&1 || fail "photon-look could not switch back"
  as_user photon-look panel classic > /dev/null 2>&1 || true
  grep -qx 'ColorScheme=PhotonNightgrid' "$cfg/kdeglobals" || fail "switching back did not restore the colour scheme"
  [[ ! -e $data/photon/look/Look.qml ]] || fail "switching back left photon-ui's Look.qml"
  sleep 3
fi
if [[ $phase == curtain ]]; then
  # The power animations (D-40): installed, the service runs and holds its
  # place before sleep, one scene plays to its end without QML errors, and
  # the scenes show above the lock screen (the screenshot).
  for f in /usr/share/photon/curtain/Curtain.qml /usr/share/photon/curtain/wordmark.png \
           /usr/share/sounds/Photon/stereo/suspend-start.wav /usr/share/sounds/Photon/stereo/suspend-resume.wav \
           /usr/share/sounds/Photon/stereo/system-shutdown.wav; do
    [[ -s $f ]] || fail "missing $f"
  done
  [[ $(as_user photon-curtain status) == true ]] || fail "the power animations are not on by default"
  active=no
  for _ in $(seq 20); do as_user systemctl --user -q is-active photon-curtain.service && { active=yes; break; }; sleep 1; done
  [[ $active == yes ]] || { as_user systemctl --user status photon-curtain.service 2>&1 | tail -n 12 | dump; fail "photon-curtain.service is not running"; }
  held=no
  for _ in $(seq 10); do systemd-inhibit --list 2>/dev/null | grep -q 'Photon Orchestrator' && { held=yes; break; }; sleep 1; done
  [[ $held == yes ]] || { systemd-inhibit --list 2>&1 | dump; fail "the service does not hold its place before sleep"; }
  played=$(as_user timeout 25 photon-curtain wake 2>&1)
  grep -q 'played wake' <<< "$played" || { dump <<< "$played"; journalctl -b --no-pager -n 600 2>/dev/null | grep -iE 'qml|curtain' | tail -n 15 | cut -c1-300 | dump; fail "the wake scene did not play"; }
  # The sleep and wake scenes have to show with the screen locked, which is
  # how a real computer goes to sleep (Plasma locks first, and KWin then shows
  # only the lock screen and windows it was asked to keep above it). Lock the
  # session, play the sleep scene, and leave a half-open wake scene up for the
  # screenshot: the lock screen must be visible between the shutters.
  [[ -x /usr/lib/photon/photon-curtain-view ]] || fail "photon-curtain-view is missing (photon-kcms)"
  [[ $(systemd-analyze cat-config systemd/logind.conf 2>/dev/null | grep -c '^InhibitDelayMaxSec=10') -ge 1 ]] || fail "logind does not give the sleep scene its 10 s"
  is_locked() { [[ $(as_user timeout 5 busctl --user call org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver GetActive 2>/dev/null) == 'b true' ]]; }
  loginctl lock-sessions
  lockstate=no
  for _ in $(seq 20); do is_locked && { lockstate=yes; break; }; sleep 0.5; done
  if [[ $lockstate == yes ]]; then
    sleep 2
    played=$(as_user timeout 25 photon-curtain sleep 2>&1)
    say "INFO curtain: locked; sleep scene: $(tr '\n' '|' <<< "$played" | cut -c1-200)"
    grep -q 'played sleep (above the lock screen: yes)' <<< "$played" || fail "the sleep scene did not play above the lock screen"
    pkill -u "$user" -f photon-curtain-view || true      # the black frame the sleep scene leaves up
    sleep 1
  else
    say "INFO curtain: the session did not lock in this VM; the scene is shown without a lock screen"
  fi
  as_user photon-curtain still wake 0.33 > /run/photon-curtain-test.log 2>&1 &
  sleep 5
  if ! grep -q PHOTON_CURTAIN_GO /run/photon-curtain-test.log; then
    dump < /run/photon-curtain-test.log
    fail "the stopped wake scene did not start (locked=$lockstate)"
  fi
  if [[ $lockstate == yes ]] && ! grep -q 'PHOTON_CURTAIN_OVERLAY yes' /run/photon-curtain-test.log; then
    dump < /run/photon-curtain-test.log
    fail "KWin did not let the wake scene above the lock screen"
  fi
  bad=$(grep -v 'PHOTON_CURTAIN_' /run/photon-curtain-test.log | grep -i 'error\|is not a type\|not installed\|unavailable\|cannot assign' || true)
  [[ -z $bad ]] || { dump <<< "$bad"; fail "the scene logged QML errors"; }
  say "INFO curtain: wake played; stopped wake scene up, locked=$lockstate, $(grep -m1 PHOTON_CURTAIN_OVERLAY /run/photon-curtain-test.log || echo 'no overlay mark'); log: $(grep -v PHOTON_CURTAIN_ /run/photon-curtain-test.log | head -n 4 | tr '\n' '|' | cut -c1-300)"
  say "SHOT"; sleep 9
  pkill -u "$user" -f photon-curtain-view || true
  loginctl unlock-sessions || true
fi
if [[ $phase == lockkeys ]]; then
  # Caps Lock and Num Lock (photon-lockkeys): the indicator runs, sees a real
  # Caps Lock press (sent by install-test.sh through QEMU's monitor), turns
  # OpenLogi's own popup off once, and the strip shows without taking focus
  # (the screenshot).
  for f in /usr/lib/photon/photon-lockkeys /usr/lib/photon/photon-lockkeys-openlogi \
           /usr/share/photon/lockkeys/LockKeys.qml /usr/share/applications/org.photon.lockkeys.desktop \
           /etc/xdg/kwinrulesrc; do
    [[ -e $f ]] || fail "missing $f"
  done
  grep -q '^wmclass=openlogi-lock-key-osd$' /etc/xdg/kwinrulesrc || fail "the OpenLogi focus rule is missing"
  active=no
  for _ in $(seq 20); do as_user systemctl --user -q is-active photon-lockkeys.service && { active=yes; break; }; sleep 1; done
  [[ $active == yes ]] || { as_user systemctl --user status photon-lockkeys.service 2>&1 | tail -n 12 | dump; fail "photon-lockkeys.service is not running"; }
  # OpenLogi's popup: off once, and a setting already chosen is kept.
  home=$(getent passwd "$user" | cut -d: -f6)
  as_user mkdir -p "$home/.config/openlogi"
  printf 'schema_version = 12\n\n[app_settings]\nlanguage = "en"\n' | as_user tee "$home/.config/openlogi/config.toml" > /dev/null
  as_user /usr/lib/photon/photon-lockkeys-openlogi > /dev/null 2>&1
  grep -qx 'lock_key_notifications = false' "$home/.config/openlogi/config.toml" || { dump < "$home/.config/openlogi/config.toml"; fail "OpenLogi's lock-key popup was not turned off"; }
  [[ $(as_user kreadconfig6 --file photonrc --group LockKeys --key OpenLogiQuieted) == true ]] || fail "photonrc does not record OpenLogi as done"
  sed -i 's/^lock_key_notifications = false$/lock_key_notifications = true/' "$home/.config/openlogi/config.toml"
  as_user kwriteconfig6 --file photonrc --group LockKeys --key OpenLogiQuieted --delete
  as_user /usr/lib/photon/photon-lockkeys-openlogi > /dev/null 2>&1
  grep -qx 'lock_key_notifications = true' "$home/.config/openlogi/config.toml" || fail "a lock-key setting the user chose in OpenLogi was changed"
  rm -rf "$home/.config/openlogi"
  # A real key press: the service must see it through KWin's keystate.
  since=$(date '+%Y-%m-%d %H:%M:%S')
  say "PRESS caps_lock"
  seen=no
  for _ in $(seq 30); do
    journalctl -b --no-pager --since "$since" 2>/dev/null | grep -q 'photon-lockkeys: caps on' && { seen=yes; break; }
    sleep 1
  done
  leds=$(cat /sys/class/leds/*capslock*/brightness 2>/dev/null | tr '\n' ' ')
  [[ $seen == yes ]] || { journalctl -b --no-pager --since "$since" 2>/dev/null | grep -iE 'lockkeys|keystate|qml' | tail -n 10 | cut -c1-300 | dump; fail "the indicator did not see Caps Lock turn on (LEDs: ${leds:-none})"; }
  say "INFO lockkeys: Caps Lock press seen; LEDs: ${leds:-none}"
  # The strip for the screenshot, held long enough for it, over a terminal
  # that keeps focus.
  open konsole
  sleep 6
  as_user /usr/lib/photon/photon-lockkeys --show caps on > /run/photon-lockkeys-test.log 2>&1 &
  sleep 1
  bad=$(grep -i 'error\|is not a type\|not installed\|unavailable\|cannot assign\|ReferenceError\|TypeError' /run/photon-lockkeys-test.log || true)
  [[ -z $bad ]] || { dump <<< "$bad"; fail "the strip logged QML errors"; }
  say "SHOT"; sleep 6
  pkill -u "$user" -x konsole || true
fi
if [[ $phase == widgets ]]; then
  # Photon's desktop widgets (org.photon.desk): installed, added to the
  # desktop by script, loaded without QML errors and reading real data. Then
  # the Paper Look, which they must follow without plasmashell restarting:
  # the screenshot is the four widgets (and the dial) in Paper.
  for w in clock telemetry nowplaying status; do
    [[ -s /usr/share/plasma/plasmoids/org.photon.widget.$w/contents/ui/main.qml ]] || fail "the $w widget is not installed"
  done
  [[ -s /usr/lib/qt6/qml/org/photon/desk/qmldir ]] || fail "org.photon.desk is not installed"
  since=$(date '+%Y-%m-%d %H:%M:%S')
  js='var d = desktops()[0];
var g = screenGeometry(d.screen);
var R = g.x + g.width;
function add(id, x, y, w, h) { return d.addWidget(id, R - x, g.y + y, w, h); }
add("org.photon.widget.clock", 520, 60, 460, 262);
add("org.photon.widget.telemetry", 540, 360, 480, 400);
add("org.photon.widget.nowplaying", 1120, 60, 540, 228);
add("org.photon.widget.status", 960, 330, 380, 318);
var dial = add("org.photon.widget.clock", 960, 680, 240, 264);
dial.currentConfigGroup = ["General"]; dial.writeConfig("face", "dial");'
  res=$(as_user qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" 2>&1) \
    || { dump <<< "$res"; fail "could not add the widgets"; }
  [[ -n $res ]] && dump <<< "$res"
  sleep 12
  rc=$(getent passwd "$user" | cut -d: -f6)/.config/plasma-org.kde.plasma.desktop-appletsrc
  for w in clock telemetry nowplaying status; do
    grep -q "^plugin=org.photon.widget.$w$" "$rc" || fail "the $w widget is not on the desktop"
  done
  qmllog=$(journalctl -b --no-pager -o cat --since "$since" 2>/dev/null | grep -iE 'org\.photon\.(widget|desk|ui)' | sort -u | head -n 16)
  say "INFO widgets: log: $(tr '\n' '|' <<< "${qmllog:-none}" | cut -c1-800)"
  grep -qiE 'error|is not a type|not installed|ReferenceError|TypeError|module .* is not|Binding loop' <<< "$qmllog" && { dump <<< "$qmllog"; fail "the widgets logged QML errors"; }
  # what the status widget reads, as the user (it must never ask for a password)
  for c in "photon-update status --json" "photon-tailscale status --json" "photon-idle status --json"; do
    say "INFO widgets: $c: $(as_user timeout 30 $c 2>&1 | head -c 160 | tr '\n' ' ')"
  done
  as_user photon-look set paper > /dev/null 2>&1 || fail "photon-look set paper failed"
  sleep 14
  say "SHOT"; sleep 8
  as_user photon-look set dossier > /dev/null 2>&1 || true
  sleep 3
fi
say "PASS $phase"
