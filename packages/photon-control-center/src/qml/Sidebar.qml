// Control Center rail, after Ryoku's Hub rail (photon-meridian,
// ryoku/hub/quickshell/Hub.qml, GPL-3.0-or-later): a framed masthead, the
// search field, numbered section groups with a hairline and an end tick, and
// pages as rows. The open page is a bone plate led by "//"; every row carries
// a short mono code on the right where Ryoku has its kanji. The foot holds
// the release channel, the build as a barcode and the version.
// `cc` is the window (catalog, current, open()).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.paper

    property string query: search.text.trim().toLowerCase()

    function matches(page) {
        if (query.length === 0) return true
        return (page.name + " " + page.description + " " + page.keywords).toLowerCase().indexOf(query) >= 0
    }
    // Sections with the pages that match the search; empty sections hidden while searching.
    readonly property var shown: {
        const out = []
        for (const s of cc.catalog) {
            if (s.id === "overview") continue
            const pages = s.pages.filter(matches)
            if (pages.length > 0) out.push({ id: s.id, title: s.title, icon: s.icon, pages: pages })
        }
        return out
    }
    // A page's short code: its first letter and the next two consonants ("Displays" -> DSP).
    function code(name) {
        const w = name.toUpperCase().replace(/[^A-Z]/g, "")
        if (w.length <= 3) return w
        let out = w[0]
        for (let i = 1; i < w.length && out.length < 3; i++)
            if ("AEIOU".indexOf(w[i]) < 0 && w[i] !== out[out.length - 1]) out += w[i]
        for (let i = 1; out.length < 3 && i < w.length; i++) out += w[i]
        return out
    }
    readonly property var osRelease: {
        const out = {}
        for (const line of runner.readFile("/etc/os-release").split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) out[m[1]] = m[3]
        }
        return out
    }
    readonly property string channel: (runner.readFile("/etc/photon/channel").trim() || "stable")
    readonly property string version: root.osRelease.VERSION_ID || root.osRelease.BUILD_ID || ""

    Rectangle { // right edge
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: P.Tokens.hair
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: 1
        spacing: 0

        // Masthead: a framed plate with Photon's mark and a /// tag
        Item {
            Layout.fillWidth: true
            Layout.margins: P.Tokens.s5
            Layout.bottomMargin: P.Tokens.s4
            implicitHeight: 64
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: P.Tokens.hair
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: P.Tokens.s4
                anchors.rightMargin: P.Tokens.s3
                spacing: P.Tokens.s3
                Item { // the mark: a square with one cut corner and a red core
                    implicitWidth: 30; implicitHeight: 30
                    P.Chamfer {
                        anchors.fill: parent
                        cut: 8
                        fillColor: "transparent"
                        strokeColor: P.Tokens.ink
                    }
                    Rectangle { anchors.centerIn: parent; width: 7; height: 7; color: P.Tokens.signal }
                }
                ColumnLayout {
                    spacing: 3
                    Text {
                        text: "PHOTON"
                        color: P.Tokens.ink
                        font.family: P.Tokens.fontDisplay
                        font.weight: Font.Bold
                        font.pixelSize: 17
                        font.letterSpacing: 17 * 0.24
                    }
                    Text {
                        text: "// " + qsTr("CONTROL CENTER") + "_"
                        color: P.Tokens.inkMuted
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.4
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 6
                    text: "///"
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: 9
                }
            }
        }

        // Search
        Item {
            Layout.fillWidth: true
            Layout.leftMargin: P.Tokens.s5
            Layout.rightMargin: P.Tokens.s5
            Layout.bottomMargin: P.Tokens.s3
            implicitHeight: 38
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: search.activeFocus ? P.Tokens.ink : P.Tokens.lineStrong
            }
            TextInput {
                id: search
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: P.Tokens.ink
                selectionColor: P.Tokens.bone
                selectedTextColor: P.Tokens.inkOnBone
                font.pixelSize: P.Tokens.fBody
                clip: true
                Keys.onReturnPressed: if (root.shown.length > 0) cc.open(root.shown[0].pages[0].id)
                Keys.onEscapePressed: text = ""
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text.length === 0
                    text: qsTr("Search settings…")
                    color: P.Tokens.inkFaint
                    font.pixelSize: P.Tokens.fBody
                }
            }
        }

        QQC2.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: P.Tokens.s5 - 8
            Layout.rightMargin: P.Tokens.s4 - 8
            clip: true
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            ColumnLayout {
                width: root.width - 1 - (P.Tokens.s5 - 8) - (P.Tokens.s4 - 8)
                spacing: 0

                Group {
                    visible: root.query.length === 0
                    number: 1
                    title: qsTr("Overview")
                    active: cc.current === "overview"
                }
                NavItem {
                    visible: root.query.length === 0
                    text: qsTr("System")
                    code: "SYS"
                    selected: cc.current === "overview"
                    onClicked: cc.open("overview")
                }

                Repeater {
                    model: root.shown
                    delegate: ColumnLayout {
                        id: sectionCol
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Group {
                            number: sectionCol.index + 2
                            title: sectionCol.modelData.title
                            active: cc.currentSection === sectionCol.modelData.id
                        }
                        Repeater {
                            model: sectionCol.modelData.pages
                            delegate: NavItem {
                                required property var modelData
                                text: modelData.name
                                code: root.code(modelData.name)
                                selected: cc.current === modelData.id
                                onClicked: cc.open(modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: root.query.length > 0 && root.shown.length === 0
                    Layout.margins: 10
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("Nothing matches \"%1\".").arg(search.text)
                    color: P.Tokens.inkMuted
                    font.pixelSize: P.Tokens.fSmall
                }
                Item { Layout.preferredHeight: 12 }
            }
        }

        // Foot: channel, build barcode, version
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: P.Tokens.s5
            Layout.topMargin: P.Tokens.s3
            spacing: 8
            Rectangle { Layout.fillWidth: true; height: 1; color: P.Tokens.lineSoft }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Rectangle {
                    implicitWidth: chan.implicitWidth + 18
                    implicitHeight: 20
                    color: "transparent"
                    border.width: 1
                    border.color: P.Tokens.lineStrong
                    Text {
                        id: chan
                        anchors.centerIn: parent
                        text: (root.channel + (root.version.length ? "  //  " + root.version : "")).toUpperCase()
                        color: P.Tokens.inkMuted
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.4
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: runner.readFile("/proc/sys/kernel/osrelease").trim().split("-")[0]
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: 9
                    font.letterSpacing: 1.2
                }
            }
            P.Barcode {
                Layout.fillWidth: true
                text: "PHOTON-" + root.channel.toUpperCase()
                barHeight: 18
                unit: 1
                caption: true
            }
        }
    }

    // A numbered group header: "02  DEVICES ———— |"
    component Group: Item {
        id: grp
        property int number
        property string title
        property bool active: false
        Layout.fillWidth: true
        implicitHeight: 34
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 3
            spacing: 8
            Text {
                text: (grp.number < 10 ? "0" : "") + grp.number
                color: grp.active ? P.Tokens.inkDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.pixelSize: 9
            }
            Text {
                text: grp.title.toUpperCase()
                color: grp.active ? P.Tokens.inkDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.weight: Font.Medium
                font.pixelSize: 9
                font.letterSpacing: 2
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: P.Tokens.lineSoft }
            Rectangle {
                width: 1; height: 5
                Layout.alignment: Qt.AlignVCenter
                color: grp.active ? P.Tokens.lineStrong : P.Tokens.hair
            }
        }
    }

    component NavItem: Item {
        id: item
        property string text
        property string code
        property bool selected: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 36

        P.Chamfer { // the bone plate for the open page, one cut corner
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            cut: 7
            strokeWidth: 0
            fillColor: item.selected ? P.Tokens.bone : (mouse.containsMouse ? P.Tokens.tint10 : "transparent")
        }
        Rectangle { // the one red mark: the open page's edge
            visible: item.selected
            width: 3; height: parent.height - 2; y: 1
            color: P.Tokens.signal
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            spacing: 8
            Text {
                visible: item.selected
                text: "//"
                color: P.Tokens.inkOnBoneDim
                font.family: P.Tokens.mono
                font.pixelSize: 11
            }
            Text {
                text: item.text
                Layout.fillWidth: true
                elide: Text.ElideRight
                // one tone for every page, Photon's or KDE's (apps thread, PR #7)
                color: item.selected ? P.Tokens.inkOnBone : P.Tokens.ink
                font.pixelSize: P.Tokens.fRow - 1
                font.weight: item.selected ? Font.Medium : Font.Normal
            }
            Text {
                text: item.code
                color: item.selected ? P.Tokens.inkOnBoneDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.pixelSize: 9
                font.letterSpacing: 1.4
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: item.clicked()
        }
    }
}
