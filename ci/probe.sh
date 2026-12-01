#!/usr/bin/bash
# Facts about Arch packages that the next milestones depend on, printed in the
# CI log (the build sandbox this project is developed in cannot reach the
# Arch mirrors). Runs in the clean Arch container; never fails the job.
# Edit the lists below when a new question comes up.
set -u
exists=(shairport-sync nqptp uxplay pipewire-zeroconf gamescope steam mangohud gamemode lutris
        protontricks bottles heroic-games-launcher vulkan-swrast plymouth gamescope-session
        gamescope-session-steam lib32-mesa lib32-vulkan-radeon wine umu-launcher proton-ge-custom
        steam-devices game-devices-udev kdeconnect switcheroo-control lib32-vulkan-intel lib32-pipewire
        gst-plugins-bad gst-libav avahi nss-mdns
        aurorae kvantum kvantum-qt5 plasma-workspace plasma-login-manager kde-gtk-config qqc2-breeze-style imagemagick librsvg)
files=(shairport-sync nqptp pipewire-zeroconf gamescope)

# multilib (Steam, 32-bit drivers) is off in the container image: turn it on here.
grep -q '^\[multilib\]' /etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
pacman -Sy >/dev/null 2>&1
pacman -Fy >/dev/null 2>&1
for p in "${exists[@]}"; do
  if info=$(pacman -Si "$p" 2>/dev/null); then
    echo "PROBE pkg $p: $(awk -F': ' '/^Repository/{r=$2} /^Version/{v=$2} END{print r" "v}' <<<"$info")"
  else
    echo "PROBE pkg $p: not in the enabled repositories"
  fi
done
pacman -S --noconfirm --needed "${files[@]}" >/dev/null 2>&1 || echo "PROBE install failed for some of: ${files[*]}"
for p in "${files[@]}"; do
  pacman -Qq "$p" >/dev/null 2>&1 || continue
  echo "PROBE files $p: $(pacman -Qlq "$p" | grep -v '/$' | grep -E 'systemd|/etc/|/usr/bin/|dbus|firewalld|sysusers|modules/libpipewire|\.conf' | tr '\n' ' ' | cut -c1-900)"
done
echo "PROBE shairport-sync -V: $(shairport-sync -V 2>&1 | head -n1)"
echo "PROBE shairport-sync.conf keys: $(grep -E '^[[:space:]]*(//)?[[:space:]]*(name|port|output_backend|interpolation|airplay_device_id_offset|udp_port_base) *=' /etc/shairport-sync.conf 2>/dev/null | tr -s ' \t' ' ' | tr '\n' '|' | cut -c1-600)"
echo "PROBE gamescope: $(gamescope --help 2>&1 | grep -E -- '--(steam|backend|prefer-output|mangoapp|adaptive-sync|hdr-enabled) ' | cut -c1-90 | tr '\n' '|' | cut -c1-600)"
echo "PROBE steam depends: $(pacman -Si steam 2>/dev/null | sed -n 's/^Depends On *: //p' | cut -c1-400)"
: "PROBE uxplay -h: $(uxplay -h 2>&1 | grep -E '^ *-(p|n|nh|fs|vs|as|reg|pin|key|dacp|taper) ' | cut -c1-110 | tr '\n' '|' | cut -c1-900)"
for u in /usr/lib/systemd/system/shairport-sync.service /usr/lib/systemd/user/shairport-sync.service /usr/lib/systemd/system/nqptp.service; do
  [[ -f $u ]] && echo "PROBE unit $u: $(grep -E '^(ExecStart|User|Group|Requires|After|Wants|DynamicUser)=' "$u" | tr '\n' ' ')"
done
# Theme rework (M4): what pulls in Aurorae, and where the login manager takes its look from.
echo "PROBE aurorae required by: $(pacman -Sii aurorae 2>/dev/null | sed -n 's/^Required By *: //p' | cut -c1-300)"
echo "PROBE aurorae files: $(pacman -Fl aurorae 2>/dev/null | awk '{print $2}' | grep -E 'kdecoration|aurorae/themes|kwin/aurorae' | tr '\n' ' ' | cut -c1-700)"
echo "PROBE plasma-login-manager files: $(pacman -Fl plasma-login-manager 2>/dev/null | awk '{print $2}' | grep -vE '/$|locale|/doc/' | tr '\n' ' ' | cut -c1-1500)"
echo "PROBE owners of /etc/xdg files photon-theme writes: $(for f in kwinrc plasmarc kscreenlockerrc kdeglobals ksplashrc konsolerc kcminputrc; do printf '%s=%s ' "$f" "$(pacman -Fq "etc/xdg/$f" 2>/dev/null | tr '\n' ',')"; done)"
echo "PROBE kvantum files: $(pacman -Fl kvantum 2>/dev/null | awk '{print $2}' | grep -E 'Kvantum/Kv(Flat|Dark)/|styles/' | tr '\n' ' ' | cut -c1-500)"
# Fluxer (D-31): what its pacman repository holds, to pin and repackage it into [photon].
fx=$(mktemp -d); fxu=https://pkgs.fluxer.com/arch/fluxer/os/x86_64
pacman -S --noconfirm --needed curl >/dev/null 2>&1
if curl -fsSL -o "$fx/fluxer.db" "$fxu/fluxer.db"; then
  mkdir "$fx/db"; bsdtar -xf "$fx/fluxer.db" -C "$fx/db"
  echo "PROBE fluxer db entries: $(ls "$fx/db" | tr '\n' ' ')"
  for d in "$fx"/db/*/desc; do
    echo "PROBE fluxer desc $(basename "$(dirname "$d")"): $(awk '/^%/{k=$0;next} NF{printf "%s=%s; ",k,$0}' "$d" | sed 's/%PGPSIG%=[^;]*;/%PGPSIG%=(present);/' | cut -c1-1800)"
    f=$(awk '/^%FILENAME%/{getline;print}' "$d")
    curl -fsSL -o "$fx/$f" "$fxu/$f" && echo "PROBE fluxer file $f: sha256 $(sha256sum "$fx/$f" | cut -d' ' -f1) size $(stat -c %s "$fx/$f")"
    curl -fsSL -o "$fx/$f.sig" "$fxu/$f.sig" && echo "PROBE fluxer sig $f.sig: present, sha256 $(sha256sum "$fx/$f.sig" | cut -d' ' -f1)" || echo "PROBE fluxer sig $f.sig: MISSING"
    echo "PROBE fluxer pkginfo $f: $(bsdtar -xOf "$fx/$f" .PKGINFO 2>/dev/null | grep -v '^#' | tr '\n' '|' | cut -c1-1500)"
    echo "PROBE fluxer install script $f: $(bsdtar -xOf "$fx/$f" .INSTALL 2>/dev/null | tr '\n' '|' | cut -c1-1200)"
    echo "PROBE fluxer top-level files $f: $(bsdtar -tf "$fx/$f" | grep -vE '^opt/[^/]+/.+/.+' | tr '\n' ' ' | cut -c1-1800)"
  done
  echo "PROBE fluxer headers: $(curl -fsSI "$fxu/$f" | grep -iE '^(last-modified|content-length|etag|cache-control):' | tr -d '\r' | tr '\n' '|')"
else
  echo "PROBE fluxer db: download failed"
fi
# Desktop without Spectacle: plasma-meta's dependency list, and who needs spectacle.
echo "PROBE plasma-meta depends: $(LC_ALL=C pacman -Si plasma-meta 2>/dev/null | sed -n '/^Depends On/,/^Optional Deps/p' | sed '$d' | sed 's/^Depends On *: *//' | tr -s ' \n' ' ')"
echo "PROBE spectacle required by: $(LC_ALL=C pacman -Sii spectacle 2>/dev/null | sed -n 's/^Required By *: //p')"
echo "PROBE sbctl: $(LC_ALL=C pacman -Si sbctl 2>/dev/null | awk -F': ' '/^Version/{print $2}')"
# Drift check for photon-desktop's Plasma list: what plasma-meta has that photon-desktop lacks.
want=$(LC_ALL=C pacman -Si plasma-meta 2>/dev/null | sed -n '/^Depends On/,/^Optional Deps/p' | sed '$d' | sed 's/^Depends On *: *//' | tr -s ' \n' '\n' | grep -vx spectacle)
missing=; for p in $want; do grep -q "'$p'" packages/photon-desktop/PKGBUILD || missing+="$p "; done
echo "PROBE plasma components missing from photon-desktop: ${missing:-none}"
# Boot splash (photon-boot-splash): what the plymouth package ships.
pacman -Sw --noconfirm plymouth >/dev/null 2>&1 || true
ply=$(ls /var/cache/pacman/pkg/plymouth-[0-9]*.pkg.tar.zst 2>/dev/null | head -n1)
if [[ -n $ply ]]; then
  echo "PROBE plymouth package: $(basename "$ply") backup: $(bsdtar -xOf "$ply" .PKGINFO | sed -n 's/^backup = //p' | tr '\n' ' ') depends: $(bsdtar -xOf "$ply" .PKGINFO | sed -n 's/^depend = //p' | tr '\n' ' ')"
  echo "PROBE plymouth files: $(bsdtar -tf "$ply" | grep -E '^etc/|initcpio|plugins/(script|label)|plymouthd\.defaults|bin/plymouth-set|systemd/system/plymouth-(start|quit)' | tr '\n' ' ' | cut -c1-1500)"
  echo "PROBE plymouth defaults: $(bsdtar -xOf "$ply" usr/share/plymouth/plymouthd.defaults 2>/dev/null | grep -v '^#' | tr '\n' '|')"
  echo "PROBE plymouth hook: $(bsdtar -xOf "$ply" usr/lib/initcpio/install/plymouth 2>/dev/null | grep -v '^ *#' | tr -s ' \n' ' ' | cut -c1-1500)"
else
  echo "PROBE plymouth: could not download the package"
fi
# Apple devices (D-25): which pieces Arch ships, and how the DAV resource is configured.
for p in keyd rclone krfb merkuro kdepim-runtime kdepim-addons akonadi localsend localsend-bin libfdk-aac \
         libimobiledevice ifuse usbmuxd librepods pipewire-audio libspa-bluetooth bluez bluez-utils; do
  if info=$(pacman -Si "$p" 2>/dev/null); then
    echo "PROBE pkg $p: $(awk -F': ' '/^Repository/{r=$2} /^Version/{v=$2} /^Installed Size/{s=$2} END{print r" "v" "s}' <<<"$info")"
  else
    echo "PROBE pkg $p: not in the enabled repositories"
  fi
done
echo "PROBE akonadi depends: $(pacman -Si akonadi 2>/dev/null | sed -n 's/^Depends On *: //p;s/^Optional Deps *: //p' | cut -c1-500)"
echo "PROBE krfb files: $(pacman -Fl krfb 2>/dev/null | awk '{print $2}' | grep -E 'bin/|virtualmonitor' | tr '\n' ' ' | cut -c1-400)"
echo "PROBE libspa-bluetooth depends: $(pacman -Si libspa-bluetooth 2>/dev/null | sed -n 's/^Depends On *: //p' | cut -c1-400)"
pacman -S --noconfirm --needed kdepim-runtime >/dev/null 2>&1 || echo "PROBE install kdepim-runtime failed"
for f in $(pacman -Qlq kdepim-runtime 2>/dev/null | grep -iE 'dav.*(\.xml|\.kcfg)$|davgroupware.*\.desktop$|interfaces/.*[Dd]av'); do
  echo "PROBE file $f:"; sed 's/^/PROBE   /' "$f" | head -n 120
done
echo "PROBE dav agent files: $(pacman -Qlq kdepim-runtime 2>/dev/null | grep -i dav | tr '\n' ' ' | cut -c1-1200)"
# Icons and sounds (2026-12-01): which icon names the desktop asks for, which
# Breeze has per context, and how the stock sound theme is laid out.
pacman -S --noconfirm --needed breeze-icons ocean-sound-theme libcanberra libarchive >/dev/null 2>&1 || echo "PROBE install breeze-icons failed"
for ctx in apps preferences categories devices mimetypes places status applets emblems actions; do
  names=$(find -L /usr/share/icons/breeze-dark/$ctx -type f -o -type l 2>/dev/null | sed 's|.*/||; s|\.svg$||' | sort -u)
  echo "PROBE breeze $ctx count: $(wc -l <<<"$names")"
  [[ $ctx == actions ]] && continue
  tr '\n' ' ' <<<"$names" | fold -w 3000 | sed "s/^/PROBE breeze $ctx: /"; echo
done
echo "PROBE breeze dirs: $(sed -n 's/^Directories=//p' /usr/share/icons/breeze-dark/index.theme | cut -c1-1500)"
echo "PROBE ocean index: $(tr '\n' '|' < /usr/share/sounds/ocean/index.theme | cut -c1-600)"
echo "PROBE ocean files: $(find /usr/share/sounds/ocean -type f -o -type l | sed 's|/usr/share/sounds/ocean/||' | sort | tr '\n' ' ')"
echo "PROBE canberra suffixes: $(strings /usr/lib/libcanberra.so.0 2>/dev/null | grep -E '^\.(oga|ogg|wav|disabled|flac|opus)$' | tr '\n' ' ')"
echo "PROBE canberra depends: $(pacman -Si libcanberra | sed -n 's/^Depends On *: //p')"
mkdir -p /tmp/icons && cd /tmp/icons
desk=(systemsettings plasma-workspace plasma-desktop kinfocenter discover dolphin konsole kate ark gwenview okular kcalc
      haruna plasma-systemmonitor kwin powerdevil bluedevil plasma-nm plasma-pa kscreen plasma-firewall plasma-disks
      plasma-vault plasma-welcome print-manager kmenuedit kdeplasma-addons kde-cli-tools kde-gtk-config flatpak-kcm
      plasma-thunderbolt krdp kup plasma-keyboard plasma-login-manager kscreenlocker drkonqi kdeconnect
      knotifications kio kwallet baloo kcmutils kglobalacceld plasma-integration xdg-desktop-portal-kde steam)
pacman -Sddw --noconfirm --cachedir /tmp/icons "${desk[@]}" >/dev/null 2>&1 || echo "PROBE download of desktop packages failed for some"
for f in /tmp/icons/*.pkg.tar.zst; do
  n=$(basename "$f" | sed -E 's/-[^-]+-[^-]+-[^-]+\.pkg\.tar\.zst$//')
  icons=$(bsdtar -xOf "$f" --include='*.desktop' --include='*.json' --include='*.notifyrc' 2>/dev/null \
    | grep -hoE '^Icon=[^ ]+|^IconName=[^ ]+|"Icon": *"[^"]+"' | sed -E 's/^Icon(Name)?=//; s/"Icon": *"//; s/"$//' | sort -u | tr '\n' ' ')
  echo "PROBE wants $n: $icons"
done
cd /
# shairport-sync-classic (D-38): the source checksum and Arch's build flags.
echo "PROBE shairport-sync 5.0.4 tarball sha256: $(curl -fsSL https://github.com/mikebrady/shairport-sync/archive/refs/tags/5.0.4.tar.gz | sha256sum | cut -d' ' -f1)"
curl -fsSL https://gitlab.archlinux.org/archlinux/packaging/packages/shairport-sync/-/raw/main/PKGBUILD | sed -n '/depends/,/^}/p' | sed 's/^/PROBE arch shairport-sync PKGBUILD: /' | head -60
exit 0
