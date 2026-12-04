// One chapter as a dossier sheet: a ghost word behind the header, the
// eyebrow and file number, the title in the serif, the summary in its
// italic, then the chapter's blocks in one reading column. On a wide window
// the sections run down the right edge with the open one marked; the sheet
// ends on a plate for the next chapter.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Item {
    id: sheet
    clip: true

    property var chapter: null
    property int count: 0
    property bool canBack: false
    property var next: null
    signal link(string url)
    signal back()

    readonly property bool wide: width >= 980
    readonly property int margin: wide ? 64 : 40
    readonly property int tocWidth: wide ? 220 : 0
    readonly property int column: Math.min(720, width - margin * 2 - (wide ? tocWidth + 56 : 0))

    // h2 items by id, filled as the blocks are made; reset per chapter.
    property var marks: ({})
    property int section: -1
    property string pending: ""

    function show(anchor) {
        pending = anchor
        flick.contentY = 0
        Qt.callLater(jump)
    }
    function jump() {
        const m = marks[pending]
        pending = ""
        if (!m) return
        const y = m.mapToItem(body, 0, 0).y - 28
        flick.contentY = Math.max(0, Math.min(y, flick.contentHeight - flick.height))
    }
    function track() {
        let n = -1
        for (const id in marks) {
            const m = marks[id]
            if (m && m.mapToItem(body, 0, 0).y <= flick.contentY + 140) n = Math.max(n, m.n)
        }
        section = n
    }
    onChapterChanged: { marks = ({}); section = -1 }

    // Inline code takes the Look's colours; Qt's rich text has no stylesheet.
    function rich(h) {
        return (h || "").replace(/<code>/g, "<span style=\"font-family:'" + P.Tokens.mono + "'; color:"
                                  + P.Tokens.ink + "; background-color:" + P.Tokens.bg_2 + ";\">&#8202;")
                        .replace(/<\/code>/g, "&#8202;</span>")
                        .replace(/<a href="([^"]*)">/g, "<a href=\"$1\" style=\"color:" + P.Tokens.ink + ";\">")
    }
    readonly property color linkColor: P.Tokens.ink

    // A ghost word far behind the header, as on Control Center's sheets.
    Text {
        x: sheet.margin - 24
        y: -70 - flick.contentY * 0.35
        text: sheet.chapter ? sheet.chapter.eyebrow.split(" ")[0].toUpperCase() : ""
        color: Qt.rgba(P.Tokens.ink.r, P.Tokens.ink.g, P.Tokens.ink.b, 0.055)
        font.family: P.Tokens.fontSerif
        font.pixelSize: 250
        textFormat: Text.PlainText
    }

    Flickable {
        id: flick
        objectName: "sheetFlick"
        anchors.fill: parent
        contentWidth: width
        contentHeight: body.height + 120
        boundsBehavior: Flickable.StopAtBounds
        onContentYChanged: sheet.track()
        QQC2.ScrollBar.vertical: QQC2.ScrollBar { }

        ColumnLayout {
            id: body
            x: sheet.margin
            y: 40
            width: sheet.column
            spacing: 0

            // Top line: back, the file number, the Control Center page
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 54
                spacing: 10
                P.PhotonButton {
                    visible: sheet.canBack
                    text: "← " + qsTr("Back")
                    onClicked: sheet.back()
                }
                Rectangle { width: 7; height: 7; color: P.Tokens.ink; Layout.alignment: Qt.AlignVCenter }
                Text {
                    text: sheet.chapter ? ("·  " + qsTr("Field guide") + "  ·  " + sheet.chapter.eyebrow + "  ·  "
                                           + sheet.chapter.id.slice(0, 2) + " / " + String(sheet.count).padStart(2, "0")).toUpperCase() : ""
                    color: P.Tokens.inkMuted
                    font.family: P.Tokens.mono
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
                Item { Layout.fillWidth: true }
            }

            Serif {
                text: sheet.chapter ? sheet.chapter.title : ""
                font.pixelSize: sheet.width > 1100 ? 76 : 60
                lineHeight: 0.92
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Serif {
                italic: true
                text: sheet.chapter ? sheet.chapter.summary : ""
                font.pixelSize: 21
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.topMargin: 18
            }
            // Rule with the chapter's barcode and the page it belongs to
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 30
                Layout.bottomMargin: 34
                spacing: 16
                P.Barcode {
                    text: sheet.chapter ? sheet.chapter.code : ""
                    barHeight: 22
                    unit: 1
                }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 7
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 8
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: P.Tokens.lineSoft }
                    Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 7; color: P.Tokens.lineStrong }
                }
                P.PhotonButton {
                    visible: sheet.chapter && sheet.chapter.page.length > 0
                    Layout.alignment: Qt.AlignTop
                    text: qsTr("Open in Control Center") + "  ↗"
                    onClicked: app.openPage(sheet.chapter.page)
                }
            }

            Repeater {
                model: sheet.chapter ? sheet.chapter.blocks : []
                delegate: Loader {
                    required property var modelData
                    required property int index
                    readonly property var blk: modelData
                    readonly property var prev: index > 0 ? sheet.chapter.blocks[index - 1] : null
                    Layout.fillWidth: true
                    Layout.topMargin: blk.t === "h2" ? (index === 0 ? 8 : 46)
                                    : blk.t === "h3" ? 26
                                    : blk.t === "lede" ? 0
                                    : (prev && (prev.t === "h2" || prev.t === "h3")) ? 14 : 18
                    sourceComponent: ({ h2: h2C, h3: h3C, p: pC, lede: pC, ul: listC, ol: listC,
                                        code: codeC, table: tableC, callout: calloutC })[blk.t] || pC
                }
            }

            // End of the chapter: the next one as a plate
            Item {
                Layout.fillWidth: true
                Layout.topMargin: 72
                implicitHeight: 118
                visible: sheet.next !== null
                P.Chamfer {
                    anchors.fill: parent
                    cut: P.Tokens.chamfer
                    fillColor: nextMouse.containsMouse ? P.Tokens.tint5 : "transparent"
                    strokeColor: nextMouse.containsMouse ? P.Tokens.lineStrong : P.Tokens.hair
                }
                P.Ticks { arm: 7; color: P.Tokens.lineStrong }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 8
                    P.IndexLabel {
                        Layout.fillWidth: true
                        index: sheet.next ? sheet.next.id.slice(0, 2) : ""
                        text: qsTr("Next") + "  ·  " + (sheet.next ? sheet.next.eyebrow : "")
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Serif {
                            text: sheet.next ? sheet.next.title : ""
                            font.pixelSize: 34
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "→"
                            color: P.Tokens.ink
                            font.pixelSize: 26
                        }
                    }
                }
                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sheet.link("guide:" + sheet.next.id)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 28
                Text {
                    text: (qsTr("End of chapter") + "  ·  " + (sheet.chapter ? sheet.chapter.code : "")).toUpperCase()
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: 9
                    font.letterSpacing: 1.8
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "PHOTON ORCHESTRATOR"
                    color: P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: 9
                    font.letterSpacing: 1.8
                }
            }
        }
    }

    // Sections down the right edge
    ColumnLayout {
        visible: sheet.wide
        x: sheet.width - sheet.tocWidth - 40
        y: 40
        width: sheet.tocWidth
        spacing: 0
        P.IndexLabel {
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            index: sheet.chapter ? sheet.chapter.id.slice(0, 2) : ""
            text: qsTr("On this page")
        }
        Repeater {
            model: sheet.chapter ? sheet.chapter.blocks.filter(b => b.t === "h2") : []
            delegate: Item {
                id: row
                required property var modelData
                readonly property bool here: sheet.section === modelData.n
                Layout.fillWidth: true
                implicitHeight: 30
                RowLayout {
                    anchors.fill: parent
                    spacing: 10
                    Rectangle {
                        width: 5; height: 5
                        color: row.here ? P.Tokens.signal : "transparent"
                        border.width: row.here ? 0 : 1
                        border.color: P.Tokens.hair
                    }
                    Text {
                        text: String(row.modelData.n).padStart(2, "0")
                        color: row.here ? P.Tokens.ink : P.Tokens.inkFaint
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.2
                    }
                    Text {
                        text: row.modelData.text
                        color: row.here || tocMouse.containsMouse ? P.Tokens.ink : P.Tokens.inkMuted
                        font.pixelSize: P.Tokens.fSmall
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: P.Tokens.lineSoft }
                MouseArea {
                    id: tocMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { sheet.pending = row.modelData.id; sheet.jump() }
                }
            }
        }
        // a dot meter for how far through the chapter you are
        P.SectionLabel {
            Layout.topMargin: 26
            text: qsTr("Read") + "  " + Math.round(100 * Math.min(1, flick.contentY / Math.max(1, flick.contentHeight - flick.height))) + "%"
        }
        Row {
            Layout.topMargin: 8
            spacing: 3
            Repeater {
                model: 24
                Rectangle {
                    required property int index
                    width: 4; height: 4; radius: 2
                    color: index < Math.round(24 * Math.min(1, flick.contentY / Math.max(1, flick.contentHeight - flick.height)))
                           ? P.Tokens.ink : P.Tokens.lineSoft
                }
            }
        }
    }

    // Edge text, as on the Control Center's System sheet
    Text {
        visible: sheet.wide
        text: ("Photon Orchestrator  ·  " + qsTr("Field guide") + "  ·  " + (sheet.chapter ? sheet.chapter.code : "")).toUpperCase()
        color: P.Tokens.inkFaint
        font.family: P.Tokens.mono
        font.pixelSize: 9
        font.letterSpacing: 2
        rotation: -90
        transformOrigin: Item.TopLeft
        x: sheet.width - 22
        y: sheet.height - 40
    }

    // The serif, as P.DisplayText, with its tracking fixed per size (a
    // tracking bound to font.pixelSize loops when the size is bound too).
    component Serif: Text {
        property bool italic: false
        color: italic ? P.Tokens.text_1 : P.Tokens.text_0
        font.family: P.Tokens.fontSerif
        font.italic: italic
        textFormat: Text.PlainText
    }

    // ---- blocks ----

    // Body text with links; a pointing hand over a link.
    component Body: Text {
        color: P.Tokens.ink
        font.pixelSize: P.Tokens.fBody + 1
        lineHeight: 1.42
        wrapMode: Text.Wrap
        textFormat: Text.RichText
        linkColor: sheet.linkColor
        onLinkActivated: (url) => sheet.link(url)
        HoverHandler { cursorShape: parent.hoveredLink.length ? Qt.PointingHandCursor : Qt.IBeamCursor }
    }

    Component {
        id: h2C
        Item {
            id: h
            readonly property var b: parent ? parent.blk : ({})
            readonly property int n: b.n || 0
            width: parent ? parent.width : 0
            implicitHeight: col.implicitHeight
            Component.onCompleted: { const m = sheet.marks; m[b.id] = h; sheet.marks = m }
            ColumnLayout {
                id: col
                width: parent.width
                spacing: 10
                P.IndexLabel {
                    Layout.fillWidth: true
                    index: sheet.chapter ? sheet.chapter.id.slice(0, 2) + "." + h.n : ""
                    text: qsTr("Section")
                }
                Serif {
                    text: h.b.text || ""
                    font.pixelSize: 34
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }
    }

    Component {
        id: h3C
        Text {
            readonly property var b: parent ? parent.blk : ({})
            width: parent ? parent.width : 0
            text: (b.text || "").toUpperCase()
            color: P.Tokens.ink
            font.family: P.Tokens.fontDisplay
            font.weight: Font.DemiBold
            font.pixelSize: P.Tokens.fRow + 2
            font.letterSpacing: 1.6
            wrapMode: Text.WordWrap
        }
    }

    Component {
        id: pC
        Body {
            readonly property var b: parent ? parent.blk : ({})
            width: parent ? parent.width : 0
            text: sheet.rich(b.html)
            font.pixelSize: b.t === "lede" ? P.Tokens.fBody + 3 : P.Tokens.fBody + 1
            color: b.t === "lede" ? P.Tokens.ink : Qt.tint(P.Tokens.inkDim, Qt.rgba(P.Tokens.ink.r, P.Tokens.ink.g, P.Tokens.ink.b, 0.55))
        }
    }

    Component {
        id: listC
        Column {
            id: list
            readonly property var b: parent ? parent.blk : ({})
            width: parent ? parent.width : 0
            spacing: b.t === "ol" ? 14 : 8
            Repeater {
                model: list.b.items || []
                delegate: Item {
                    required property var modelData
                    required property int index
                    width: list.width
                    implicitHeight: Math.max(txt.implicitHeight, 24)
                    // ordered: a framed step number; unordered: a short dash
                    Item {
                        width: 28; height: 22
                        visible: list.b.t === "ol"
                        P.Chamfer { anchors.fill: parent; cut: 5; fillColor: "transparent"; strokeColor: P.Tokens.lineStrong }
                        Text {
                            anchors.centerIn: parent
                            text: String((list.b.start || 1) + index).padStart(2, "0")
                            color: P.Tokens.ink
                            font.family: P.Tokens.mono
                            font.pixelSize: 10
                        }
                    }
                    Rectangle {
                        visible: list.b.t === "ul"
                        x: 2; y: 11
                        width: 10; height: 1
                        color: P.Tokens.inkDim
                    }
                    Body {
                        id: txt
                        x: list.b.t === "ol" ? 44 : 26
                        y: list.b.t === "ol" ? 1 : 0
                        width: list.width - x
                        text: sheet.rich(modelData)
                        color: Qt.tint(P.Tokens.inkDim, Qt.rgba(P.Tokens.ink.r, P.Tokens.ink.g, P.Tokens.ink.b, 0.55))
                    }
                }
            }
        }
    }

    Component {
        id: codeC
        Item {
            id: code
            readonly property var b: parent ? parent.blk : ({})
            readonly property var lines: (b.text || "").split("\n")
            // What Copy puts on the clipboard: the commands, without the comments.
            readonly property string commands: lines.map(l => l.replace(/\s{2,}#.*$/, "")).filter(l => l.trim().length && !l.trim().startsWith("#")).join("\n")
            width: parent ? parent.width : 0
            implicitHeight: codeCol.implicitHeight + 2
            P.Chamfer {
                anchors.fill: parent
                cut: P.Tokens.chamferSm
                fillColor: P.Tokens.paperLift
                strokeColor: P.Tokens.hair
            }
            Column {
                id: codeCol
                width: parent.width
                Item {
                    width: parent.width
                    height: 32
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "// " + (code.b.lang === "sh" ? qsTr("Terminal") : code.b.lang).toUpperCase()
                        color: P.Tokens.inkFaint
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.8
                    }
                    Text {
                        id: copyLabel
                        property bool done: false
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: done ? qsTr("Copied") : qsTr("Copy")
                        color: copyMouse.containsMouse || done ? P.Tokens.ink : P.Tokens.inkMuted
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.8
                        font.capitalization: Font.AllUppercase
                        Timer { id: copyReset; interval: 1600; onTriggered: copyLabel.done = false }
                        MouseArea {
                            id: copyMouse
                            anchors.fill: parent
                            anchors.margins: -8
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { app.copy(code.commands); copyLabel.done = true; copyReset.restart() }
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: P.Tokens.lineSoft }
                }
                Item { width: 1; height: 12 }
                Repeater {
                    model: code.lines
                    delegate: Item {
                        required property string modelData
                        readonly property int cut: modelData.trim().startsWith("#") ? 0 : modelData.search(/\s{2,}#/)
                        readonly property bool cmd: modelData.trim().length > 0 && cut !== 0
                        width: codeCol.width
                        implicitHeight: line.implicitHeight
                        Text {
                            x: 16
                            text: code.b.lang === "sh" && parent.cmd ? "$" : ""
                            color: P.Tokens.inkFaint
                            font.family: P.Tokens.mono
                            font.pixelSize: P.Tokens.fSmall
                            lineHeight: 1.5
                        }
                        Text {
                            id: line
                            x: 36
                            width: parent.width - x - 16
                            wrapMode: Text.Wrap
                            textFormat: Text.StyledText
                            // runs of spaces keep their width but still let the line wrap
                            function esc(t) {
                                return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
                                        .replace(/^ +/, m => "&nbsp;".repeat(m.length))
                                        .replace(/ {2,}/g, m => "&nbsp;".repeat(m.length - 1) + " ")
                            }
                            text: parent.cut < 0 ? esc(modelData)
                                : esc(modelData.slice(0, parent.cut)) + "<font color=\"" + P.Tokens.inkFaint + "\">" + esc(modelData.slice(parent.cut)) + "</font>"
                            color: P.Tokens.ink
                            font.family: P.Tokens.mono
                            font.pixelSize: P.Tokens.fSmall
                            lineHeight: 1.5
                        }
                    }
                }
                Item { width: 1; height: 12 }
            }
        }
    }

    Component {
        id: tableC
        Column {
            id: table
            readonly property var b: parent ? parent.blk : ({})
            readonly property int cols: (b.head || []).length
            // the first column holds names: narrower when there are only two
            function colWidth(i) {
                const first = cols === 2 ? 0.34 : cols === 3 ? 0.26 : 1 / cols
                return i === 0 ? width * first : width * (1 - first) / (cols - 1)
            }
            width: parent ? parent.width : 0
            Rectangle { width: table.width; height: 1; color: P.Tokens.lineStrong }
            Row {
                Repeater {
                    model: table.b.head || []
                    delegate: Text {
                        required property string modelData
                        required property int index
                        width: table.colWidth(index)
                        topPadding: 10; bottomPadding: 10; rightPadding: 14
                        text: modelData.replace(/<[^>]+>/g, "").toUpperCase()
                        color: P.Tokens.inkFaint
                        font.family: P.Tokens.mono
                        font.pixelSize: 9
                        font.letterSpacing: 1.8
                    }
                }
            }
            Rectangle { width: table.width; height: 1; color: P.Tokens.hair }
            Repeater {
                model: table.b.rows || []
                delegate: Column {
                    required property var modelData
                    Row {
                        Repeater {
                            model: modelData
                            delegate: Body {
                                required property string modelData
                                required property int index
                                width: table.colWidth(index)
                                topPadding: 9; bottomPadding: 9; rightPadding: 14
                                text: sheet.rich(modelData)
                                font.pixelSize: P.Tokens.fBody
                                font.weight: index === 0 ? Font.Medium : Font.Normal
                                color: index === 0 ? P.Tokens.ink : P.Tokens.inkDim
                            }
                        }
                    }
                    Rectangle { width: table.width; height: 1; color: P.Tokens.lineSoft }
                }
            }
        }
    }

    Component {
        id: calloutC
        Item {
            id: call
            readonly property var b: parent ? parent.blk : ({})
            readonly property bool alarm: b.kind === "warning" || b.kind === "caution"
            readonly property color tone: alarm ? P.Tokens.signal : P.Tokens.ink
            width: parent ? parent.width : 0
            implicitHeight: callCol.implicitHeight + 36
            Rectangle { anchors.fill: parent; color: call.alarm ? Qt.rgba(P.Tokens.signal.r, P.Tokens.signal.g, P.Tokens.signal.b, 0.06) : P.Tokens.tint5 }
            P.Hatch {
                visible: call.alarm
                width: 12; height: parent.height
                color: Qt.rgba(P.Tokens.signal.r, P.Tokens.signal.g, P.Tokens.signal.b, 0.5)
                pitch: 5
            }
            Rectangle { width: 2; height: parent.height; color: call.tone; visible: !call.alarm }
            P.Ticks { arm: 6; color: P.Tokens.hair }
            ColumnLayout {
                id: callCol
                x: 34; y: 18
                width: parent.width - 34 - 22
                spacing: 8
                Text {
                    text: "// " + ({ note: qsTr("Note"), tip: qsTr("Tip"), important: qsTr("Important"),
                                     warning: qsTr("Warning"), caution: qsTr("Caution") })[call.b.kind].toUpperCase()
                    color: call.alarm ? P.Tokens.signal : P.Tokens.inkMuted
                    font.family: P.Tokens.mono
                    font.weight: Font.Medium
                    font.pixelSize: 9
                    font.letterSpacing: 2
                }
                Body {
                    Layout.fillWidth: true
                    text: sheet.rich(call.b.html)
                    font.pixelSize: P.Tokens.fBody
                }
            }
        }
    }
}
