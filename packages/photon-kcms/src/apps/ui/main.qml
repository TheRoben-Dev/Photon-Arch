// Photon apps (dossier style): Roben's apps as a roster of files. The top row
// is every app at a glance (version, running, one live line); below it the
// selected app's file: what it is doing now, read from its own --json command
// through `photon-apps status --json`, and every way it is built into Photon,
// with this user's switches. Nothing here needs root, so nothing asks for a
// password. App icons keep their own logo and colour (Roben, 2026-12-02).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    // Words for each app. Live data and switches come from photon-apps.
    readonly property var info: ({
        nightgrid: { role: i18n("Homelab"), ghost: "GRID", icon: "dev.nightgrid.Nightgrid",
                     what: i18n("Your homelab over SSH: terminals, files, Docker, monitoring and services.") },
        lightcone: { role: i18n("Media"), ghost: "PLAY", icon: "lightcone",
                     what: i18n("Movies, shows and music from your folders, Jellyfin and Plex, made for a controller.") },
        savefile:  { role: i18n("Clips"), ghost: "CLIP", icon: "savefile",
                     what: i18n("Keeps the last moments of a game so you can save them, then trims and files the clips.") },
        scanline:  { role: i18n("Emulators"), ghost: "ROMS", icon: "scanline",
                     what: i18n("Your emulators and games in one controller-first library.") },
        luma:      { role: i18n("Mods"), ghost: "MODS", icon: "luma-modman",
                     what: i18n("Mods for Steam, Heroic, Lutris and Flatpak games, made for a controller.") },
        screening: { role: i18n("Capture"), ghost: "SHOT", icon: "io.github.theroben.Screening",
                     what: i18n("Screenshots with a floating markup editor, and text capture.") }
    })

    property var status: ({ apps: [] })
    property string selected: "nightgrid"
    readonly property var apps: status.apps || []
    readonly property var app: apps.find(a => a.id === selected) || ({ id: selected, name: "", settings: {}, live: null })
    readonly property int installed: apps.filter(a => a.installed).length

    function refresh() { kcm.run("status", ["photon-apps", "status", "--json"]) }
    function act(argv) { kcm.run("act", ["photon-apps"].concat(argv)) }

    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "status" && ok) {
                try { page.status = JSON.parse(kcm.results.status.out) } catch (e) {}
            } else if (key === "act") {
                page.refresh()
            }
        }
    }
    Component.onCompleted: refresh()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: if (kcm.busy.indexOf("status") < 0) page.refresh() }

    // One short line per app for the roster: what it is doing right now.
    function headline(a) {
        if (!a.installed) return { text: i18n("Not installed"), warn: false }
        const l = a.live
        switch (a.id) {
        case "nightgrid":
            if (!l) return { text: i18n("Saved hosts unknown"), warn: false }
            if (l.alerts.active > 0)
                return { text: i18n("%1/%2 up · %3 alert", l.hosts.up, l.hosts.total, l.alerts.active), warn: true }
            return { text: l.hosts.total ? i18n("%1/%2 hosts up", l.hosts.up, l.hosts.total) : i18n("No hosts yet"), warn: l.hosts.down > 0 }
        case "lightcone":
            return { text: a.settings.player ? i18n("Default player") : i18n("Library app"), warn: false }
        case "savefile":
            if (!l || !l.running) return { text: i18n("Not running"), warn: false }
            if (l.session && l.session.active) return { text: i18n("Recording session"), warn: true }
            return { text: l.clipping ? i18n("Clipping · last %1 s", l.bufferSeconds) : i18n("Clipping off"), warn: false }
        case "scanline":
            return { text: l ? i18n("%1 games", l.games) : i18n("Library"), warn: false }
        case "luma":
            return { text: l ? i18n("%1 games", l.games) : i18n("Mods"), warn: false }
        case "screening":
            return { text: i18n("Print Screen"), warn: false }
        }
        return { text: "", warn: false }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 18

        P.Hero {
            eyebrow: i18n("Apps / made for Photon")
            title: i18n("Built in, not bolted on.")
            subtitle: i18n("Six apps made alongside Photon. They update with the system and reach into the desktop: search, shortcuts, files and your Steam library.")
            trailing: [
                Text {
                    text: i18n("%1 of %2 installed · updates with Photon", page.installed, page.apps.length || 6)
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: P.Tokens.fMicro - 1
                    font.letterSpacing: (P.Tokens.fMicro - 1) * P.Tokens.labelTracking
                    font.capitalization: Font.AllUppercase
                },
                P.PhotonButton {
                    text: i18n("Updates")
                    onClicked: kcm.start(["photon-control-center", "kcm_photon_updates"])
                }
            ]
        }

        // 01 ROSTER ----------------------------------------------------------
        P.Panel {
            index: "01"
            title: i18n("Roster")
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Repeater {
                    model: page.apps
                    delegate: AppCard {
                        required property var modelData
                        required property int index
                        app: modelData
                        number: index + 1
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }

        // 02 FILE -------------------------------------------------------------
        P.Panel {
            index: "02"
            title: i18n("File · %1", page.app.name || "")
            active: true

            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(left.implicitHeight, right.implicitHeight) + 8

                // The ghost word behind the file, as on the System page.
                Text {
                    anchors.right: left.right
                    y: -64
                    text: (page.info[page.selected] || {}).ghost || ""
                    color: P.Tokens.tint5
                    font.family: P.Tokens.display
                    font.pixelSize: 190
                    font.letterSpacing: -4
                }

                ColumnLayout {
                    id: left
                    width: parent.width * 0.52
                    spacing: 14

                    RowLayout {
                        spacing: 16
                        Frame { size: 64; iconName: (page.info[page.selected] || {}).icon || "" }
                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: page.app.name || ""
                                color: P.Tokens.ink
                                font.family: P.Tokens.display
                                font.pixelSize: 48
                                font.letterSpacing: -0.6
                            }
                            Mono {
                                text: page.app.installed
                                      ? [((page.info[page.selected] || {}).role || ""), page.app.version || "", page.app.running ? i18n("Running") : i18n("Not running")].join("  ·  ")
                                      : i18n("Not installed")
                                color: P.Tokens.inkFaint
                            }
                        }
                    }
                    Text {
                        text: (page.info[page.selected] || {}).what || ""
                        color: P.Tokens.inkDim
                        font.family: P.Tokens.display
                        font.italic: true
                        font.pixelSize: P.Tokens.fRow + 3
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        Layout.maximumWidth: 520
                    }

                    P.IndexLabel {
                        Layout.topMargin: 6
                        Layout.fillWidth: true
                        text: i18n("Live")
                        live: page.app.running === true
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: ({ nightgrid: ngLive, savefile: sfLive, scanline: libLive,
                                            luma: libLive, lightcone: lcLive, screening: scLive })[page.selected] || null
                    }
                }

                ColumnLayout {
                    id: right
                    x: parent.width * 0.57
                    width: parent.width * 0.43
                    spacing: 0

                    P.IndexLabel { text: i18n("Built into Photon"); Layout.fillWidth: true; Layout.bottomMargin: 8 }
                    Repeater {
                        model: hooks(page.selected)
                        delegate: HookRow {
                            required property var modelData
                            hook: modelData
                            Layout.fillWidth: true
                        }
                    }
                    RowLayout {
                        Layout.topMargin: 18
                        Layout.fillWidth: true
                        spacing: 12
                        P.Barcode {
                            text: (page.app.name || page.selected).replace(/[^A-Za-z0-9.-]/g, "-").slice(0, 12)
                            barHeight: 26
                            unit: 1
                            color: P.Tokens.inkMuted
                        }
                        Item { Layout.fillWidth: true }
                        P.PhotonButton {
                            primary: true
                            visible: page.app.installed === true
                            text: i18n("Open %1", page.app.name || "")
                            onClicked: kcm.start(["kstart", "--application", page.app.desktop])
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------ hooks per app
    // kind: text (value), keys (shortcut keycaps), switch (setting), action (button)
    function hooks(id) {
        const a = page.app, s = a.settings || {}
        switch (id) {
        case "nightgrid": return [
            { label: i18n("Start at login"), kind: "switch", on: s.autostart === true, key: "nightgrid.autostart",
              hint: i18n("In the tray from login, for alerts and tunnels") },
            { label: i18n("Links"), kind: "text", value: "ssh://  sftp://  nightgrid://" },
            { label: i18n("Search"), kind: "text", value: i18n("a host's name · tunnel NAME") },
            { label: i18n("Shortcut"), kind: "keys", keys: ["Meta", "Alt", "N"] },
            { label: i18n("Alerts"), kind: "text", value: i18n("Plasma notifications") },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        case "lightcone": return [
            { label: i18n("Default player"), kind: "switch", on: s.player === true, key: "lightcone.player",
              hint: i18n("Video and music open in Lightcone. Off: Haruna") },
            { label: i18n("Opens"), kind: "text", value: i18n("Files, folders and web links") },
            { label: i18n("Shortcut"), kind: "keys", keys: ["Meta", "Alt", "L"] },
            { label: i18n("Game Mode"), kind: "action", value: a.steam && a.steam.added ? i18n("In Steam") : i18n("Not yet"),
              button: i18n("Add again"), argv: ["steam-add", "lightcone"] },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        case "savefile": return [
            { label: i18n("Save clip"), kind: "text", value: i18n("Savefile's own key") },
            { label: i18n("Bookmark"), kind: "keys", keys: ["Meta", "Alt", "B"] },
            { label: i18n("Session"), kind: "keys", keys: ["Meta", "Alt", "R"] },
            { label: i18n("Search"), kind: "text", value: i18n("save clip · last clip") },
            { label: i18n("Saved clips"), kind: "text", value: i18n("Open, Trim, Show in folder") },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        case "scanline": return [
            { label: i18n("Game files"), kind: "text", value: i18n("Open in Scanline") },
            { label: i18n("Disc images"), kind: "text", value: i18n("Open in Ark, not here") },
            { label: i18n("Search"), kind: "text", value: i18n("any game's title") },
            { label: i18n("Dolphin"), kind: "text", value: i18n("Add to Scanline library") },
            { label: i18n("Game Mode"), kind: "action", value: a.steam && a.steam.added ? i18n("In Steam") : i18n("Not yet"),
              button: i18n("Add again"), argv: ["steam-add", "scanline"] },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        case "luma": return [
            { label: i18n("Search"), kind: "text", value: i18n("a game: play, or its mods") },
            { label: i18n("Dolphin"), kind: "text", value: i18n("Install mod with Luma") },
            { label: i18n("Nexus links"), kind: "text", value: "nxm://" },
            { label: i18n("Game Mode"), kind: "action", value: a.steam && a.steam.added ? i18n("In Steam") : i18n("Not yet"),
              button: i18n("Add again"), argv: ["steam-add", "luma"] },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        case "screening": return [
            { label: i18n("Screenshot"), kind: "keys", keys: ["Print"] },
            { label: i18n("Replaces"), kind: "text", value: "Spectacle" },
            { label: i18n("Updates"), kind: "text", value: i18n("With Photon") } ]
        }
        return []
    }

    // ------------------------------------------------------------- live blocks
    Component {
        id: ngLive
        ColumnLayout {
            readonly property var l: page.app.live && page.app.live.hosts ? page.app.live : null
            spacing: 10
            Stat {
                value: l ? "%1/%2".arg(l.hosts.up).arg(l.hosts.total) : "–"
                label: i18n("Hosts up")
                meter: l && l.hosts.total ? l.hosts.up / l.hosts.total : 0
            }
            Repeater {
                model: l ? l.hosts.list.slice(0, 6) : []
                delegate: Leaders {
                    required property var modelData
                    label: modelData.name
                    value: modelData.state === "up" ? i18n("Up") : modelData.state === "down" ? i18n("Down") : i18n("Unknown")
                    signal_: modelData.state === "down"
                    Layout.fillWidth: true
                }
            }
            Repeater {
                model: l ? l.alerts.latest.slice(0, 2) : []
                delegate: Leaders {
                    required property var modelData
                    label: i18n("Alert")
                    value: (modelData.host ? modelData.host + " · " : "") + modelData.title
                    signal_: true
                    Layout.fillWidth: true
                }
            }
            Repeater {
                model: l ? l.tunnels : []
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Leaders {
                        label: i18n("Tunnel")
                        value: modelData.label + (modelData.running ? "  ·  " + i18n("on") : "")
                        Layout.fillWidth: true
                    }
                    P.PhotonButton {
                        text: modelData.running ? i18n("Stop") : i18n("Start")
                        enabled: page.app.running === true
                        onClicked: page.act(["tunnel", modelData.running ? "stop" : "start", String(modelData.id)])
                    }
                }
            }
        }
    }
    Component {
        id: sfLive
        ColumnLayout {
            readonly property var l: page.app.live || ({})
            spacing: 10
            Stat {
                value: !l.running ? i18n("Off") : l.clipping ? i18n("Clipping") : i18n("Paused")
                label: l.running ? i18n("Keeping the last %1 s · %2", l.bufferSeconds, l.backend) : i18n("Savefile is not running")
                meter: l.running && l.clipping ? 1 : 0
                live: l.running && l.clipping
            }
            Leaders {
                visible: l.running === true
                label: i18n("Session")
                value: l.session && l.session.active ? i18n("Recording · %1 bookmarks", l.session.bookmarks) : i18n("Not recording")
                signal_: l.session && l.session.active
                Layout.fillWidth: true
            }
            RowLayout {
                visible: !!(l.lastClip && l.lastClip.path)
                Layout.fillWidth: true
                Leaders {
                    label: i18n("Last clip")
                    value: l.lastClip ? l.lastClip.path.split("/").pop() + " · " + l.lastClip.seconds + " s" : ""
                    Layout.fillWidth: true
                }
                P.PhotonButton { text: i18n("Play"); onClicked: kcm.start(["savefile", l.lastClip.path]) }
                P.PhotonButton { text: i18n("Trim"); onClicked: kcm.start(["savefile", "--edit", l.lastClip.path]) }
            }
            RowLayout {
                spacing: 8
                P.PhotonButton {
                    text: l.running ? (l.clipping ? i18n("Clipping off") : i18n("Clipping on")) : i18n("Start Savefile")
                    onClicked: kcm.start(l.running ? ["savefile", "--toggle-clipping"] : ["savefile", "--background"])
                }
                P.PhotonButton { visible: l.running === true; text: i18n("Save clip"); onClicked: kcm.start(["savefile", "--save-clip"]) }
            }
        }
    }
    Component {
        id: libLive
        ColumnLayout {
            readonly property var l: page.app.live && page.app.live.games !== undefined ? page.app.live : null
            readonly property var parts: l ? (l.systems || l.stores || {}) : {}
            readonly property var keys: Object.keys(parts).sort((a, b) => parts[b] - parts[a]).slice(0, 5)
            spacing: 10
            Stat {
                value: l ? String(l.games) : "–"
                label: page.selected === "luma" ? i18n("Games found · %1 can be modded", l ? l.moddable : 0) : i18n("Games in the library")
                meter: l && page.selected === "luma" && l.games ? l.moddable / l.games : (l && l.games ? 1 : 0)
            }
            Repeater {
                model: keys
                delegate: RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: 12
                    Mono { text: modelData; Layout.preferredWidth: 110; color: P.Tokens.inkDim }
                    P.DotMeter { value: parts[modelData] / Math.max(1, l.games); rows: 1; Layout.fillWidth: true }
                    Mono { text: String(parts[modelData]); Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight; color: P.Tokens.ink }
                }
            }
            Leaders {
                visible: !!(l && l.lastPlayed)
                label: i18n("Last played")
                value: l && l.lastPlayed ? l.lastPlayed.title : ""
                Layout.fillWidth: true
            }
        }
    }
    Component {
        id: lcLive
        ColumnLayout {
            spacing: 10
            Stat {
                value: page.app.settings && page.app.settings.player ? i18n("Default") : i18n("Library")
                label: page.app.settings && page.app.settings.player
                       ? i18n("Video and music you open play here, in the running copy if there is one")
                       : i18n("Video and music open in Haruna; Lightcone keeps your library")
                meter: page.app.settings && page.app.settings.player ? 1 : 0
            }
            Leaders { label: i18n("Decoding"); value: i18n("NVDEC on NVIDIA, VA-API on AMD and Intel"); Layout.fillWidth: true }
            Leaders { label: i18n("Controller"); value: i18n("Couch layout in Game Mode"); Layout.fillWidth: true }
        }
    }
    Component {
        id: scLive
        ColumnLayout {
            spacing: 10
            Stat { value: i18n("Print"); label: i18n("Takes the shot, then the markup editor floats over it"); meter: 1 }
        }
    }

    // ------------------------------------------------------------ small parts
    component Mono: Text {
        color: P.Tokens.inkMuted
        font.family: P.Tokens.mono
        font.pixelSize: P.Tokens.fMicro - 1
        font.letterSpacing: (P.Tokens.fMicro - 1) * P.Tokens.labelTracking
        font.capitalization: Font.AllUppercase
        elide: Text.ElideRight
    }

    // The app's own icon, in a hairline square with corner ticks.
    component Frame: Item {
        property int size: 56
        property string iconName
        implicitWidth: size; implicitHeight: size
        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: P.Tokens.lineSoft }
        P.Ticks { arm: 5; color: P.Tokens.lineStrong }
        Kirigami.Icon { anchors.fill: parent; anchors.margins: Math.round(parent.size * 0.16); source: parent.iconName }
    }

    // A big value with a mono caption and a dot meter under it.
    component Stat: ColumnLayout {
        property string value
        property string label
        property real meter: 0
        property bool live: false
        spacing: 4
        Layout.fillWidth: true
        RowLayout {
            spacing: 10
            P.LiveDot { visible: live; Layout.alignment: Qt.AlignVCenter }
            Text {
                text: value
                color: P.Tokens.ink
                font.family: P.Tokens.display
                font.pixelSize: 40
            }
        }
        Mono { text: label; Layout.fillWidth: true }
        P.DotMeter { value: meter; Layout.fillWidth: true; Layout.topMargin: 4; signalHead: live }
    }

    // LABEL ........................ value  (red when it needs attention)
    component Leaders: RowLayout {
        property string label
        property string value
        property bool signal_: false
        spacing: 10
        Mono { text: label; color: signal_ ? P.Tokens.signal : P.Tokens.inkFaint; Layout.maximumWidth: 150 }
        Rectangle { Layout.fillWidth: true; Layout.minimumWidth: 16; height: 1; color: P.Tokens.lineSoft; Layout.alignment: Qt.AlignVCenter }
        Text {
            text: value
            color: signal_ ? P.Tokens.signal : P.Tokens.ink
            font.pixelSize: P.Tokens.fBody
            elide: Text.ElideRight
            Layout.maximumWidth: 330
        }
    }

    // One way the app is built in: a mono label, a leader and its value,
    // keycaps, an on/off pair, or a button.
    component HookRow: ColumnLayout {
        id: hr
        property var hook
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            spacing: 10
            Mono { text: hr.hook.label; color: P.Tokens.inkFaint; Layout.preferredWidth: 118; Layout.minimumWidth: 118 }
            Rectangle { Layout.fillWidth: true; Layout.minimumWidth: 12; height: 1; color: P.Tokens.lineSoft; Layout.alignment: Qt.AlignVCenter }
            Text {
                visible: hr.hook.kind === "text" || hr.hook.kind === "action"
                text: hr.hook.value || ""
                color: P.Tokens.ink
                font.pixelSize: P.Tokens.fBody
                elide: Text.ElideRight
                Layout.maximumWidth: 240
            }
            Repeater {
                model: hr.hook.kind === "keys" ? hr.hook.keys : []
                delegate: Rectangle {
                    required property string modelData
                    implicitWidth: Math.max(26, k.implicitWidth + 14); implicitHeight: 24
                    color: P.Tokens.tint5
                    border.width: 1; border.color: P.Tokens.hair
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: P.Tokens.lineStrong }
                    Text {
                        id: k
                        anchors.centerIn: parent
                        text: modelData
                        color: P.Tokens.ink
                        font.family: P.Tokens.mono
                        font.pixelSize: P.Tokens.fMicro
                    }
                }
            }
            P.PhotonButton {
                visible: hr.hook.kind === "action"
                text: hr.hook.button || ""
                enabled: page.app.installed === true
                onClicked: page.act(hr.hook.argv)
            }
            Row {
                visible: hr.hook.kind === "switch"
                spacing: 6
                P.PhotonButton {
                    text: i18n("On"); primary: hr.hook.on === true
                    enabled: page.app.installed === true
                    onClicked: if (!hr.hook.on) page.act(["set", hr.hook.key, "on"])
                }
                P.PhotonButton {
                    text: i18n("Off"); primary: hr.hook.on === false
                    enabled: page.app.installed === true
                    onClicked: if (hr.hook.on) page.act(["set", hr.hook.key, "off"])
                }
            }
        }
        Text {
            visible: !!hr.hook.hint
            text: hr.hook.hint || ""
            color: P.Tokens.inkFaint
            font.pixelSize: P.Tokens.fSmall - 1
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            wrapMode: Text.WordWrap
        }
    }

    // A roster card. The selected one is a bone plate, as on the Looks page.
    component AppCard: Item {
        id: card
        property var app
        property int number
        readonly property bool sel: page.selected === app.id
        readonly property var head: page.headline(app)
        readonly property color fg: sel ? P.Tokens.inkOnBone : P.Tokens.ink
        readonly property color dim: sel ? P.Tokens.inkOnBoneDim : P.Tokens.inkFaint
        implicitHeight: 196
        opacity: app.installed ? 1 : 0.5

        P.Chamfer {
            anchors.fill: parent
            cut: 8
            fillColor: card.sel ? P.Tokens.bone : (hover.hovered ? P.Tokens.tint5 : "transparent")
            strokeColor: card.sel ? P.Tokens.bone : P.Tokens.hair
        }
        Rectangle { visible: card.sel; width: 3; height: parent.height; color: P.Tokens.signal }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: page.selected = card.app.id }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "A-%1".arg(String(card.number).padStart(2, "0"))
                    color: card.dim
                    font.family: P.Tokens.mono
                    font.pixelSize: P.Tokens.fMicro - 1
                    font.letterSpacing: (P.Tokens.fMicro - 1) * P.Tokens.labelTracking
                }
                Item { Layout.fillWidth: true }
                P.LiveDot { visible: card.app.running === true }
            }
            Kirigami.Icon {
                source: (page.info[card.app.id] || {}).icon || ""
                Layout.preferredWidth: 40; Layout.preferredHeight: 40
                Layout.topMargin: 4
            }
            Item { Layout.fillHeight: true }
            Text {
                text: card.app.name
                color: card.fg
                font.family: P.Tokens.display
                font.pixelSize: 26
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: ((page.info[card.app.id] || {}).role || "") + (card.app.version ? "  ·  " + card.app.version.replace(/\.test(\d+)$/, "-t$1") : "")
                color: card.dim
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fMicro - 2
                font.letterSpacing: (P.Tokens.fMicro - 2) * P.Tokens.labelTracking
                font.capitalization: Font.AllUppercase
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: card.sel ? P.Tokens.lineOnBone : P.Tokens.lineSoft; Layout.topMargin: 4 }
            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                Rectangle {
                    width: 6; height: 6
                    color: card.head.warn ? P.Tokens.signal : "transparent"
                    border.width: 1
                    border.color: card.head.warn ? P.Tokens.signal : card.dim
                }
                Text {
                    text: card.head.text
                    color: card.head.warn ? P.Tokens.signal : card.fg
                    font.family: P.Tokens.mono
                    font.pixelSize: P.Tokens.fMicro - 2
                    font.letterSpacing: (P.Tokens.fMicro - 2) * P.Tokens.labelTracking
                    font.capitalization: Font.AllUppercase
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
}
