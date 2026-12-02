#!/usr/bin/env python3
"""Write brand-icons.json: the marks and colours of common outside apps, so
the Photon icon theme can show them on Nightgrid tiles in their own colours
(Roben, 2026-12-02: "add icons for as many common apps as possible, but
maintain their color and identity for easy recognition").

The marks come from Simple Icons (https://github.com/simple-icons/simple-icons,
CC0; each mark stays its owner's trademark, used here only to name the app).
Run against a checkout and commit the JSON; the package build reads only the
JSON:

    git clone --depth 1 https://github.com/simple-icons/simple-icons /tmp/si
    ./make-brand-icons.py /tmp/si
"""
import json
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent

# Simple Icons slug -> icon names the apps ask for (Arch packages, Flatpak ids).
APPS = {
    "steam": ["steam", "com.valvesoftware.Steam", "steam_tray_mono"],
    "discord": ["discord", "com.discordapp.Discord", "discord-canary", "discord-ptb", "vesktop", "dev.vencord.Vesktop", "webcord", "io.github.spacingbat3.webcord"],
    "spotify": ["spotify-client", "spotify", "spotify-launcher", "com.spotify.Client"],
    "obsstudio": ["com.obsproject.Studio", "obs", "obs-studio"],
    "vlcmediaplayer": ["vlc", "org.videolan.VLC"],
    "mpv": ["mpv", "io.mpv.Mpv"],
    "kodi": ["kodi", "tv.kodi.Kodi"],
    "plex": ["plexmediaplayer", "plex-desktop", "tv.plex.PlexDesktop", "tv.plex.PlexHTPC"],
    "jellyfin": ["jellyfin-media-player", "com.github.iwalton3.jellyfin-media-player", "org.jellyfin.JellyfinDesktop", "jellyfin"],
    "tidal": ["tidal-hifi", "com.mastermindzh.tidal-hifi"],
    "deezer": ["deezer", "dev.aunetx.deezer"],
    "gimp": ["gimp", "org.gimp.GIMP"],
    "krita": ["krita", "org.kde.krita"],
    "inkscape": ["inkscape", "org.inkscape.Inkscape"],
    "blender": ["blender", "org.blender.Blender"],
    "kdenlive": ["kdenlive", "org.kde.kdenlive"],
    "davinciresolve": ["DaVinciResolve", "davinci-resolve", "resolve", "com.blackmagicdesign.resolve"],
    "audacity": ["audacity", "org.audacityteam.Audacity"],
    "freecad": ["freecad", "org.freecad.FreeCAD", "org.freecadweb.FreeCAD"],
    "openscad": ["openscad", "org.openscad.OpenSCAD"],
    "kicad": ["kicad", "org.kicad.KiCad"],
    "libreofficewriter": ["libreoffice-writer", "org.libreoffice.LibreOffice.writer"],
    "libreofficecalc": ["libreoffice-calc", "org.libreoffice.LibreOffice.calc"],
    "libreofficeimpress": ["libreoffice-impress", "org.libreoffice.LibreOffice.impress"],
    "libreoffice": ["libreoffice-startcenter", "libreoffice-main", "org.libreoffice.LibreOffice"],
    "thunderbird": ["thunderbird", "org.mozilla.Thunderbird", "net.thunderbird.Thunderbird"],
    "telegram": ["telegram", "telegram-desktop", "org.telegram.desktop"],
    "signal": ["signal-desktop", "org.signal.Signal"],
    "element": ["element-desktop", "element", "im.riot.Riot", "io.element.Element"],
    "zoom": ["Zoom", "zoom", "us.zoom.Zoom"],
    "firefox": ["firefox", "org.mozilla.firefox", "firefox-developer-edition"],
    "googlechrome": ["google-chrome", "com.google.Chrome"],
    "brave": ["brave-browser", "brave-desktop", "brave", "com.brave.Browser"],
    "vivaldi": ["vivaldi", "com.vivaldi.Vivaldi"],
    "opera": ["opera", "com.opera.Opera"],
    "lutris": ["lutris", "net.lutris.Lutris"],
    "heroicgameslauncher": ["heroic", "com.heroicgameslauncher.hgl"],
    "retroarch": ["retroarch", "org.libretro.RetroArch"],
    "itchdotio": ["itch", "io.itch.itch"],
    "qbittorrent": ["qbittorrent", "org.qbittorrent.qBittorrent"],
    "transmission": ["transmission", "transmission-qt", "transmission-gtk", "com.transmissionbt.Transmission"],
    "keepassxc": ["keepassxc", "org.keepassxc.KeePassXC"],
    "bitwarden": ["bitwarden", "com.bitwarden.desktop"],
    "1password": ["1password"],
    "obsidian": ["obsidian", "md.obsidian.Obsidian"],
    "notion": ["notion-app", "notion-app-enhanced", "notion"],
    "anki": ["anki", "net.ankiweb.Anki"],
    "zotero": ["zotero", "org.zotero.Zotero"],
    "nextcloud": ["Nextcloud", "nextcloud", "com.nextcloud.desktopclient.nextcloud"],
    "syncthing": ["syncthing", "syncthing-gtk", "me.kozec.syncthingtk", "com.github.zocker_160.SyncThingy"],
    "filezilla": ["filezilla", "org.filezillaproject.Filezilla"],
    "rustdesk": ["rustdesk", "com.rustdesk.RustDesk"],
    "anydesk": ["anydesk", "com.anydesk.Anydesk"],
    "teamviewer": ["TeamViewer", "teamviewer"],
    "virtualbox": ["virtualbox", "VirtualBox", "org.virtualbox.VirtualBox"],
    "qemu": ["qemu"],
    "vscodium": ["vscodium", "codium", "com.vscodium.codium"],
    "sublimetext": ["sublime-text", "com.sublimetext.three"],
    "neovim": ["nvim", "neovim"],
    "vim": ["gvim", "vim"],
    "godotengine": ["godot", "org.godotengine.Godot", "godot4"],
    "github": ["github-desktop", "io.github.shiftey.Desktop"],
    "gitkraken": ["gitkraken", "com.axosoft.GitKraken"],
    "docker": ["docker-desktop"],
    "postman": ["postman", "com.getpostman.Postman"],
    "intellijidea": ["intellij-idea-ultimate-edition", "intellij-idea-community-edition", "idea", "jetbrains-idea", "com.jetbrains.IntelliJ-IDEA-Community", "com.jetbrains.IntelliJ-IDEA-Ultimate"],
    "pycharm": ["pycharm", "pycharm-community", "pycharm-professional", "jetbrains-pycharm", "com.jetbrains.PyCharm-Community", "com.jetbrains.PyCharm-Professional"],
    "rider": ["rider", "jetbrains-rider", "com.jetbrains.Rider"],
    "clion": ["clion", "jetbrains-clion", "com.jetbrains.CLion"],
    "webstorm": ["webstorm", "jetbrains-webstorm", "com.jetbrains.WebStorm"],
    "androidstudio": ["android-studio", "com.google.AndroidStudio"],
    "jetbrains": ["jetbrains-toolbox"],
    "kitty": ["kitty"],
    "alacritty": ["Alacritty", "alacritty", "org.alacritty.Alacritty"],
    "wezterm": ["org.wezfurlong.wezterm", "wezterm"],
    "ghostty": ["com.mitchellh.ghostty", "ghostty"],
}


def main():
    si = pathlib.Path(sys.argv[1])
    data = json.loads((si / "data/simple-icons.json").read_text())
    data = data if isinstance(data, list) else data["icons"]
    ref = subprocess.run(["git", "-C", str(si), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    by_slug = {}
    for entry in data:
        slug = entry.get("slug") or re.sub(r"[^a-z0-9]", "", entry["title"].lower()
                                           .replace("+", "plus").replace(".", "dot").replace("&", "and"))
        by_slug[slug] = entry
    out = {"source": {"repo": "simple-icons/simple-icons", "ref": ref, "license": "CC0-1.0 (marks are their owners' trademarks)"},
           "icons": {}}
    for slug, names in APPS.items():
        svg = (si / "icons" / f"{slug}.svg").read_text()
        path = re.search(r'<path d="([^"]+)"', svg).group(1)
        entry = by_slug[slug]
        out["icons"][slug] = {"title": entry["title"], "hex": "#" + entry["hex"], "path": path, "names": names}
    (HERE / "brand-icons.json").write_text(json.dumps(out, indent=1) + "\n")
    print(f"{len(out['icons'])} marks, {sum(len(v['names']) for v in out['icons'].values())} names")


if __name__ == "__main__":
    main()
