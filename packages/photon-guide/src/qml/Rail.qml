// The chapter rail, built like Control Center's (after Ryoku's Hub rail,
// photon-meridian, GPL-3.0-or-later): a framed masthead, search, numbered
// groups with a hairline and an end tick, chapters as rows with a short mono
// code, the open one a bone plate with the one red edge. While searching,
// the rows are the sections that match, under their chapter.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.paper

    property var chapters: []
    property int current: 0
    signal open(string ref)

    function focusSearch() { search.forceActiveFocus(); search.selectAll() }

    readonly property string query: search.text.trim().toLowerCase()

    // Chapters grouped by their eyebrow, in order.
    readonly property var groups: {
        const out = []
        for (let i = 0; i < chapters.length; i++) {
            const c = chapters[i]
            if (out.length === 0 || out[out.length - 1].title !== c.eyebrow)
                out.push({ title: c.eyebrow, items: [] })
            out[out.length - 1].items.push({ index: i, chapter: c })
        }
        return out
    }
    // Every word of the query must appear in the section (or its chapter's title).
    readonly property var results: {
        if (query.length === 0) return []
        const words = query.split(/\s+/)
        const out = []
        for (const c of chapters) {
            const hits = []
            for (const s of c.sections) {
                const hay = ((s.id === "" ? c.title + " " : "") + s.title + " " + s.text).toLowerCase()
                if (words.every(w => hay.indexOf(w) >= 0)) hits.push(s)
            }
            if (hits.length) out.push({ chapter: c, sections: hits })
        }
        return out
    }
    // A short snippet around the first word of the query.
    function snippet(text) {
        const w = query.split(/\s+/)[0]
        const i = text.toLowerCase().indexOf(w)
        if (i < 0) return ""
        const a = Math.max(0, i - 28)
        return (a > 0 ? "…" : "") + text.slice(a, i + w.length + 46).trim() + "…"
    }
    // "Updates and rollback" -> UPD, as Control Center codes its pages.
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
        for (const line of (app ? app.readFile("/etc/os-release") : "").split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) out[m[1]] = m[3]
        }
        return out
    }
    readonly property string version: osRelease.VERSION_ID || ""

    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: P.Tokens.hair
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: 1
        spacing: 0

        // Masthead
        Item {
            Layout.fillWidth: true
            Layout.margins: P.Tokens.s5
            Layout.bottomMargin: P.Tokens.s4
            implicitHeight: 64
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: P.Tokens.hair }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: P.Tokens.s4
                anchors.rightMargin: P.Tokens.s3
                spacing: P.Tokens.s3
                Item {
                    implicitWidth: 30; implicitHeight: 30
                    P.Chamfer { anchors.fill: parent; cut: 8; fillColor: "transparent"; strokeColor: P.Tokens.ink }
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
                        text: "// " + qsTr("FIELD GUIDE") + "_"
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
                objectName: "guideSearch"
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 40
                verticalAlignment: TextInput.AlignVCenter
                color: P.Tokens.ink
                selectionColor: P.Tokens.bone
                selectedTextColor: P.Tokens.inkOnBone
                font.pixelSize: P.Tokens.fBody
                clip: true
                Keys.onReturnPressed: if (root.results.length > 0)
                    root.open(root.results[0].chapter.id + "#" + root.results[0].sections[0].id)
                Keys.onEscapePressed: text = ""
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text.length === 0
                    text: qsTr("Search the guide…")
                    color: P.Tokens.inkFaint
                    font.pixelSize: P.Tokens.fBody
                }
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: root.query.length ? String(root.results.reduce((n, r) => n + r.sections.length, 0)).padStart(2, "0") : "/"
                color: P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.pixelSize: 10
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

                // Contents
                Repeater {
                    model: root.query.length === 0 ? root.groups : []
                    delegate: ColumnLayout {
                        id: grp
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0
                        Group {
                            number: grp.index + 1
                            title: grp.modelData.title
                            active: grp.modelData.items.some(x => x.index === root.current)
                        }
                        Repeater {
                            model: grp.modelData.items
                            delegate: NavItem {
                                required property var modelData
                                lead: modelData.chapter.id.slice(0, 2)
                                text: modelData.chapter.title
                                code: root.code(modelData.chapter.title)
                                selected: modelData.index === root.current
                                onClicked: root.open(modelData.chapter.id)
                            }
                        }
                    }
                }

                // Search results
                Repeater {
                    model: root.results
                    delegate: ColumnLayout {
                        id: res
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        Group {
                            number: parseInt(res.modelData.chapter.id.slice(0, 2), 10)
                            title: res.modelData.chapter.title
                            active: true
                        }
                        Repeater {
                            model: res.modelData.sections
                            delegate: NavItem {
                                required property var modelData
                                text: modelData.title
                                detail: root.snippet(modelData.text)
                                code: res.modelData.chapter.code.slice(-2)
                                onClicked: root.open(res.modelData.chapter.id + "#" + modelData.id)
                            }
                        }
                    }
                }
                Text {
                    visible: root.query.length > 0 && root.results.length === 0
                    Layout.margins: 10
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("Nothing in the guide matches \"%1\".").arg(search.text)
                    color: P.Tokens.inkMuted
                    font.pixelSize: P.Tokens.fSmall
                }
                Item { Layout.preferredHeight: 12 }
            }
        }

        // Foot: edition, chapter count, the guide's barcode. Opaque, so a
        // row scrolled under it never shows through.
        ColumnLayout {
            z: 1
            Layout.fillWidth: true
            Layout.margins: P.Tokens.s5
            Layout.topMargin: P.Tokens.s3
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: P.Tokens.lineSoft
                Rectangle { // the foot's ground, from this rule down
                    z: -1
                    x: -P.Tokens.s5; y: -P.Tokens.s3
                    width: root.width - 1; height: 200
                    color: P.Tokens.paper
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Rectangle {
                    implicitWidth: ed.implicitWidth + 18
                    implicitHeight: 20
                    color: "transparent"
                    border.width: 1
                    border.color: P.Tokens.lineStrong
                    Text {
                        id: ed
                        anchors.centerIn: parent
                        text: (qsTr("Field guide") + (root.version.length ? "  //  " + root.version : "")).toUpperCase()
                        color: P.Tokens.inkMuted
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.4
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: qsTr("%1 CH").arg(String(root.chapters.length).padStart(2, "0"))
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: 9
                    font.letterSpacing: 1.2
                }
            }
            P.Barcode {
                Layout.fillWidth: true
                text: "PHOTON-GUIDE"
                barHeight: 18
                unit: 1
                caption: true
            }
        }
    }

    component Group: Item {
        id: g
        property int number
        property string title
        property bool active: false
        Layout.fillWidth: true
        implicitHeight: 30
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 3
            spacing: 8
            Text {
                text: String(g.number).padStart(2, "0")
                color: g.active ? P.Tokens.inkDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.pixelSize: 9
            }
            Text {
                text: g.title.toUpperCase()
                color: g.active ? P.Tokens.inkDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.weight: Font.Medium
                font.pixelSize: 9
                font.letterSpacing: 2
                elide: Text.ElideRight
                Layout.maximumWidth: 200
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: P.Tokens.lineSoft }
            Rectangle { width: 1; height: 5; Layout.alignment: Qt.AlignVCenter; color: g.active ? P.Tokens.lineStrong : P.Tokens.hair }
        }
    }

    component NavItem: Item {
        id: item
        property string lead
        property string text
        property string detail
        property string code
        property bool selected: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: detail.length ? 50 : 34

        P.Chamfer {
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            cut: 7
            strokeWidth: 0
            fillColor: item.selected ? P.Tokens.bone : (mouse.containsMouse ? P.Tokens.tint10 : "transparent")
        }
        Rectangle {
            visible: item.selected
            width: 3; height: parent.height - 2; y: 1
            color: P.Tokens.signal
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            spacing: 10
            Text {
                visible: item.lead.length > 0
                text: item.selected ? "//" : item.lead
                color: item.selected ? P.Tokens.inkOnBoneDim : P.Tokens.inkFaint
                font.family: P.Tokens.mono
                font.pixelSize: item.selected ? 11 : 9
                Layout.preferredWidth: 14
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: item.text
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: item.selected ? P.Tokens.inkOnBone : P.Tokens.ink
                    font.pixelSize: P.Tokens.fRow - 1
                    font.weight: item.selected ? Font.Medium : Font.Normal
                }
                Text {
                    visible: item.detail.length > 0
                    text: item.detail
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: P.Tokens.inkFaint
                    font.pixelSize: P.Tokens.fMicro
                }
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
