// Photon apps: Roben's apps that ship with Photon, their versions, and the
// ways each one is built into the desktop (photon-integrations). Updates come
// with Photon's own (the Updates page), not from the apps themselves.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    readonly property var apps: [
        { pkg: "nightgrid-bin", name: "Nightgrid", desktop: "dev.nightgrid.Nightgrid",
          what: i18n("Your homelab over SSH: terminals, files, Docker, monitoring and services."),
          built: i18n("In the tray from login; Meta+Alt+N opens it. ssh://, sftp:// and nightgrid:// links open in it. A saved host's name in KRunner (or \"ng NAME\") opens its terminal.") },
        { pkg: "lightcone-bin", name: "Lightcone", desktop: "lightcone",
          what: i18n("Media hub for local files, Jellyfin and Plex, made for a controller."),
          built: i18n("Meta+Alt+L opens it. Added to your Steam library, so it opens in Game Mode too.") },
        { pkg: "savefile-bin", name: "Savefile", desktop: "savefile",
          what: i18n("Video library and background game clipper."),
          built: i18n("Meta+Alt+B adds a bookmark and Meta+Alt+R starts a session. In KRunner: save a clip, clipping on or off, play the last clip.") },
        { pkg: "scanline-bin", name: "Scanline", desktop: "scanline",
          what: i18n("Emulator front end, made for a controller."),
          built: i18n("Its library in KRunner. \"Add to Scanline library\" on folders in Dolphin. Added to your Steam library.") },
        { pkg: "luma-modman-bin", name: "Luma Modman", desktop: "luma-modman",
          what: i18n("Mod manager for Steam, Heroic, Lutris and Flatpak games, made for a controller."),
          built: i18n("Your games in KRunner. \"Install mod with Luma\" on archives in Dolphin. Nexus Mods download links open in it. Added to your Steam library.") },
        { pkg: "screening", name: "Screening", desktop: "screening",
          what: i18n("Screenshots with a floating markup editor, and text capture."),
          built: i18n("Photon's screenshot tool, in place of Spectacle (whose shortcuts are switched off).") }
    ]
    readonly property var versions: {
        const o = {}
        const r = kcm.results.versions
        if (r) for (const line of r.out.split("\n")) {
            const p = line.trim().split(/\s+/)
            if (p.length === 2) o[p[0]] = p[1]
        }
        return o
    }

    Component.onCompleted: kcm.run("versions", ["pacman", "-Q"].concat(apps.map(a => a.pkg)))

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Photon apps")
            subtitle: i18n("Apps made alongside Photon and built into it. They update with Photon, on the Updates page.")
        }

        Repeater {
            model: page.apps
            delegate: P.Panel {
                required property var modelData
                readonly property string version: page.versions[modelData.pkg] || ""
                title: modelData.name
                active: version.length > 0
                Layout.fillWidth: true
                P.SettingRow {
                    label: modelData.what
                    hint: modelData.built
                    P.StatusPill {
                        level: version ? "ok" : "off"
                        text: version ? version.replace(/-\d+$/, "") : i18n("Not installed")
                    }
                    P.PhotonButton {
                        visible: version.length > 0
                        text: i18n("Open")
                        onClicked: kcm.start(["kstart", "--application", modelData.desktop])
                    }
                }
            }
        }
    }
}
