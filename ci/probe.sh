#!/usr/bin/bash
# Facts about Arch packages that the next milestones depend on, printed in the
# CI log (the build sandbox this project is developed in cannot reach the
# Arch mirrors). Runs in the clean Arch container; never fails the job.
# Edit the lists below when a new question comes up.
set -u
exists=(shairport-sync nqptp uxplay pipewire-zeroconf gamescope steam mangohud gamemode lutris
        protontricks bottles heroic-games-launcher vulkan-swrast plymouth gamescope-session
        gamescope-session-steam lib32-mesa lib32-vulkan-radeon wine umu-launcher proton-ge-custom
        steam-devices game-devices-udev kdeconnect switcheroo-control)
files=(shairport-sync nqptp uxplay pipewire-zeroconf)

pacman -Sy >/dev/null 2>&1
grep -q '^\[multilib\]' /etc/pacman.conf && echo "PROBE multilib: enabled" || echo "PROBE multilib: not enabled in the container image"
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
echo "PROBE uxplay -h: $(uxplay -h 2>&1 | grep -E '^ *-(p|n|nh|fs|vs|as|reg|pin|key|dacp|taper) ' | cut -c1-110 | tr '\n' '|' | cut -c1-900)"
for u in /usr/lib/systemd/system/shairport-sync.service /usr/lib/systemd/user/shairport-sync.service /usr/lib/systemd/system/nqptp.service; do
  [[ -f $u ]] && echo "PROBE unit $u: $(grep -E '^(ExecStart|User|Group|Requires|After|Wants|DynamicUser)=' "$u" | tr '\n' ' ')"
done
exit 0
