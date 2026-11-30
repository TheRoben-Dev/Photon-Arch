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
echo "PROBE owners of /etc/xdg files photon-theme writes: $(for f in kwinrc plasmarc kscreenlockerrc kdeglobals ksplashrc konsolerc; do printf '%s=%s ' "$f" "$(pacman -Fq "etc/xdg/$f" 2>/dev/null | tr '\n' ',')"; done)"
echo "PROBE kvantum files: $(pacman -Fl kvantum 2>/dev/null | awk '{print $2}' | grep -E 'Kvantum/Kv(Flat|Dark)/|styles/' | tr '\n' ' ' | cut -c1-500)"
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
exit 0
