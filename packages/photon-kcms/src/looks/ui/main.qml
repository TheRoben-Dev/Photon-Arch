// Looks (D-46): one switch for the colours, window frames, icons, terminal and
// wallpaper, after Ryoku's theme picker (GPL-3.0, see NOTICE), with the panel
// style, folder style and motion beside it. Backend: photon-look. Everything
// here is the user's own setting, so nothing asks for a password, except the
// boot menu button, which changes a file the whole computer shares.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function json(key) {
        const r = kcm.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property bool installed: kcm.have("photon-look")
    readonly property var looks: json("list") || []
    readonly property var now: json("get")
    readonly property bool working: kcm.busy.length > 0
    readonly property var current: looks.find(l => l.active) || null
    property string lastError: ""

    function refresh() {
        kcm.run("list", ["photon-look", "list", "--json"])
        kcm.run("get", ["photon-look", "get", "--json"])
    }
    function change(argv) {
        if (page.working) return
        page.lastError = ""
        kcm.run("change", ["photon-look"].concat(argv))
    }
    Component.onCompleted: if (installed) refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "change" || key === "boot") {
                const r = kcm.results[key]
                if (!ok && r) page.lastError = (r.err || "").trim() || i18n("That was not changed.")
                page.refresh()
            }
        }
    }
    Shortcut {
        sequences: [StandardKey.Undo]
        enabled: !!page.now && page.now.canUndo && !page.working
        onActivated: page.change(["undo"])
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            eyebrow: i18n("Appearance / Looks")
            title: i18n("Make it yours.")
            subtitle: i18n("One switch changes the colours, window frames, icons, terminal and wallpaper together.")
            trailing: [
                P.SectionLabel { text: i18n("Applied live · no log-out"); slashes: false },
                P.PhotonButton {
                    text: i18n("Undo")
                    enabled: !!page.now && page.now.canUndo && !page.working
                    onClicked: page.change(["undo"])
                }
            ]
        }

        QQC2.Label {
            visible: !page.installed
            text: i18n("Looks come with the Photon theme (photon-theme), which is not installed.")
            color: P.Tokens.warn
        }
        QQC2.Label {
            visible: page.lastError.length > 0
            text: page.lastError
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        // 01 Look -------------------------------------------------------------
        P.Panel {
            index: "01"
            title: i18n("Look")
            visible: page.installed

            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(1, Math.min(page.looks.length, Math.floor(width / 190)))
                columnSpacing: 14
                rowSpacing: 14

                Repeater {
                    model: page.looks
                    delegate: LookCard {
                        required property var modelData
                        look: modelData
                        Layout.fillWidth: true
                        onPicked: if (!modelData.active) page.change(["set", modelData.id])
                    }
                }
            }
            P.SectionLabel {
                text: i18n("Photon's own apps take the new colours when they next open.")
                slashes: false
            }
        }

        // 02 Panel and folders ------------------------------------------------
        P.Panel {
            index: "02"
            title: i18n("Panel and folders")
            visible: page.installed

            GridLayout {
                Layout.fillWidth: true
                columns: width > 560 ? 4 : 2
                columnSpacing: 12
                rowSpacing: 12
                Repeater {
                    model: [
                        { id: "top", label: i18n("Top bar") },
                        { id: "rail", label: i18n("Rail") },
                        { id: "island", label: i18n("Island") },
                        { id: "classic", label: i18n("Classic") },
                    ]
                    delegate: PanelCard {
                        required property var modelData
                        style: modelData.id
                        label: modelData.label
                        on: !!page.now && page.now.panel === modelData.id
                        Layout.fillWidth: true
                        onPicked: if (!on) page.change(["panel", modelData.id])
                    }
                }
            }
            P.SettingRow {
                label: i18n("Folder style")
                hint: i18n("How folders look in Dolphin, file dialogs and on the desktop.")
                Repeater {
                    model: [
                        { id: "graphite", label: i18n("Graphite") },
                        { id: "red-tab", label: i18n("Red tab") },
                        { id: "outline", label: i18n("Outline") },
                        { id: "light", label: i18n("Light") },
                    ]
                    delegate: P.PhotonButton {
                        required property var modelData
                        text: modelData.label
                        primary: !!page.now && page.now.folders === modelData.id
                        enabled: !page.working
                        onClicked: if (!primary) page.change(["folders", modelData.id])
                    }
                }
            }
            P.SettingRow {
                label: i18n("Motion")
                hint: i18n("Window and menu animations. Reduced halves them; Off turns them off.")
                Repeater {
                    model: [
                        { id: "full", label: i18n("Full") },
                        { id: "reduced", label: i18n("Reduced") },
                        { id: "off", label: i18n("Off") },
                    ]
                    delegate: P.PhotonButton {
                        required property var modelData
                        text: modelData.label
                        primary: !!page.now && page.now.motion === modelData.id
                        enabled: !page.working
                        onClicked: if (!primary) page.change(["motion", modelData.id])
                    }
                }
            }
        }

        // 03 Boot menu ----------------------------------------------------------
        P.Panel {
            index: "03"
            title: i18n("Boot menu")
            visible: page.installed && !!page.now

            P.SettingRow {
                readonly property var bootLook: page.now ? page.looks.find(l => l.id === page.now.boot) : null
                label: i18n("Boot menu colours")
                hint: (bootLook ? i18n("Now: %1.", bootLook.label) + " " : "")
                      + i18n("The boot menu is shared by everyone on this computer, so changing it asks for an administrator's password.")
                P.PhotonButton {
                    text: page.current ? i18n("Use %1", page.current.label) : i18n("Use this Look")
                    enabled: !!page.now && !!page.current && page.now.boot !== page.current.id && !page.working
                    onClicked: {
                        page.lastError = ""
                        kcm.run("boot", ["photon-look", "boot", page.current.id])
                    }
                }
            }
        }
    }

    // A Look: a small desktop drawn in its colours, its name and caption.
    // The active one is a bone plate with the red edge, as in the mockup.
    component LookCard: Item {
        id: card
        property var look
        signal picked()
        readonly property var sw: look.swatch
        readonly property bool on: look.active
        implicitHeight: col.implicitHeight + 20
        implicitWidth: 170

        P.Chamfer {
            anchors.fill: parent
            cut: P.Tokens.chamferSm
            fillColor: card.on ? P.Tokens.bone : (area.containsMouse ? P.Tokens.tint5 : "transparent")
            strokeColor: card.on ? P.Tokens.bone : (area.containsMouse ? P.Tokens.lineStrong : P.Tokens.hair)
        }
        Rectangle { visible: card.on; width: 3; height: parent.height; color: P.Tokens.signal }

        ColumnLayout {
            id: col
            x: 10; y: 10
            width: parent.width - 20
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 104
                color: card.sw.bg
                border.color: Qt.rgba(0.5, 0.5, 0.5, 0.25)
                clip: true
                // Grid.
                Repeater {
                    model: Math.ceil(parent.width / 16)
                    Rectangle { x: index * 16; width: 1; height: parent.height; color: card.sw.text; opacity: 0.06 }
                }
                Repeater {
                    model: 7
                    Rectangle { y: index * 16; height: 1; width: parent.width; color: card.sw.text; opacity: 0.06 }
                }
                // Top bar with the red mark.
                Rectangle { width: parent.width; height: 11; color: card.sw.bg
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: card.sw.mid } }
                Rectangle { x: (parent.width - 18) / 2; y: 4; width: 18; height: 3; color: card.sw.signal }
                // A window.
                Rectangle {
                    x: 12; y: 22; width: parent.width * 0.58; height: 64
                    color: card.sw.surface; border.color: card.sw.mid
                    Rectangle { x: 8; y: 10; width: parent.width * 0.6; height: 3; color: card.sw.text }
                    Rectangle { x: 8; y: 20; width: parent.width * 0.42; height: 3; color: card.sw.mid }
                    Rectangle { x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; width: 24; height: 3; color: card.sw.signal }
                }
                // A ring gauge.
                Rectangle {
                    width: 46; height: 46; radius: 23
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 32
                    color: "transparent"; border.color: card.sw.mid
                    Rectangle { width: 6; height: 6; radius: 3; anchors.centerIn: parent; color: card.sw.signal }
                }
            }
            Text {
                text: card.look.label
                color: card.on ? P.Tokens.inkOnBone : P.Tokens.ink
                font.family: P.Tokens.display
                font.pixelSize: 24
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            P.SectionLabel {
                text: card.look.caption
                color: card.on ? P.Tokens.inkOnBoneDim : P.Tokens.text_2
                slashes: false
                Layout.fillWidth: true
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !page.working
            onClicked: card.picked()
        }
        Accessible.role: Accessible.RadioButton
        Accessible.name: look.label
        Accessible.checked: on
    }

    // A panel style: a small sketch of the screen with the panel on it.
    component PanelCard: Item {
        id: pc
        property string style
        property string label
        property bool on
        signal picked()
        implicitHeight: 70 + 36
        implicitWidth: 120

        P.Chamfer {
            anchors.fill: parent
            cut: P.Tokens.chamferSm
            fillColor: pc.on ? P.Tokens.bone : (pa.containsMouse ? P.Tokens.tint5 : "transparent")
            strokeColor: pc.on ? P.Tokens.bone : (pa.containsMouse ? P.Tokens.lineStrong : P.Tokens.hair)
        }
        Rectangle {
            id: sketch
            x: 10; y: 10
            width: parent.width - 20; height: 62
            color: pc.on ? P.Tokens.lineOnBone : P.Tokens.bg_1
            opacity: pc.on ? 0.35 : 1
            border.color: P.Tokens.hair
        }
        Rectangle {
            readonly property color ink: pc.on ? P.Tokens.inkOnBone : P.Tokens.text_2
            color: ink
            x: sketch.x + (pc.style === "island" ? sketch.width * 0.34 : 0)
            y: sketch.y + (pc.style === "top" || pc.style === "rail" ? 0 : pc.style === "island" ? sketch.height - 13 : sketch.height - 8)
            width: pc.style === "rail" ? 8 : pc.style === "island" ? sketch.width * 0.32 : sketch.width
            height: pc.style === "rail" ? sketch.height : 8
        }
        Rectangle {
            visible: pc.style === "top"
            x: sketch.x + sketch.width * 0.44; y: sketch.y + 2
            width: sketch.width * 0.12; height: 3
            color: P.Tokens.signal
        }
        P.SectionLabel {
            x: 10; y: sketch.y + sketch.height + 10
            text: pc.label
            color: pc.on ? P.Tokens.inkOnBone : P.Tokens.text_2
            slashes: false
        }
        MouseArea {
            id: pa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !page.working
            onClicked: pc.picked()
        }
        Accessible.role: Accessible.RadioButton
        Accessible.name: label
        Accessible.checked: on
    }
}
