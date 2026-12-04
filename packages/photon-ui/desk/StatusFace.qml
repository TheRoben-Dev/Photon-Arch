// 04 SYSTEM: the Control Center's status index, on the desktop. One italic
// sentence for how things stand, then a line per subject with a leader rule
// to its state; a click opens that page. At the foot, the channel stamp and
// the machine's barcode. Red only when something needs the user (a restart).
import QtQuick
import org.photon.ui as P

Plate {
    id: face
    designWidth: 380
    designHeight: 318
    index: "04"
    title: qsTr("System")
    tag: host

    property string host: ""
    property string sentence: ""
    property string channel: ""        // "STABLE"
    property string version: ""        // "2026.12"
    property string code: ""           // barcode text: keep it short (the host), a barcode must never clip
    property var rows: []              // [{k, v, page, hot}]
    signal open(string page)

    Serif {
        x: 20 * face.s; y: 44 * face.s
        width: face.designWidth * face.s - 40 * face.s
        s: face.s; size: 21; italic: true
        text: face.sentence
        elide: Text.ElideRight
    }
    Column {
        x: 20 * face.s; y: 84 * face.s
        width: face.designWidth * face.s - 40 * face.s
        Repeater {
            model: face.rows
            Item {
                id: row
                required property var modelData
                width: parent.width
                height: 30 * face.s
                Rectangle { anchors.fill: parent; anchors.leftMargin: -6 * face.s; anchors.rightMargin: -6 * face.s
                            color: ma.containsMouse ? P.Tokens.tint5 : "transparent" }
                Label { id: k; anchors.verticalCenter: parent.verticalCenter; s: face.s; size: 9; text: row.modelData.k }
                Text {
                    id: v
                    anchors.right: chev.left; anchors.rightMargin: 8 * face.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width * 0.62)
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: row.modelData.v
                    color: row.modelData.hot ? P.Tokens.signal : P.Tokens.ink
                    font.family: P.Tokens.ui
                    font.pixelSize: Math.round(13 * face.s)
                }
                Text {
                    id: chev
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "›"
                    color: ma.containsMouse ? P.Tokens.ink : P.Tokens.inkFaint
                    font.family: P.Tokens.mono
                    font.pixelSize: Math.round(13 * face.s)
                }
                Rectangle {
                    anchors.left: k.right; anchors.right: v.left
                    anchors.leftMargin: 10 * face.s; anchors.rightMargin: 10 * face.s
                    anchors.verticalCenter: parent.verticalCenter
                    height: 1
                    color: P.Tokens.lineSoft
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: P.Tokens.lineSoft; opacity: 0.5 }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: face.open(row.modelData.page) }
            }
        }
    }
    // the stamp: CHANNEL // VERSION in a hairline box, the barcode beside it
    Item {
        x: 20 * face.s; y: 252 * face.s
        width: face.designWidth * face.s - 40 * face.s
        height: 46 * face.s
        Rectangle {
            id: stamp
            visible: face.channel.length > 0
            y: 4 * face.s
            width: stampText.implicitWidth + 18 * face.s; height: 20 * face.s
            color: "transparent"; border.width: 1; border.color: P.Tokens.lineStrong
            Label { id: stampText; anchors.centerIn: parent; s: face.s; size: 9; color: P.Tokens.ink
                    text: face.channel + (face.version ? "  //  " + face.version : "") }
        }
        P.Barcode {
            anchors.right: parent.right
            text: face.code
            barHeight: Math.round(22 * face.s)
            unit: face.s >= 1.5 ? 2 : 1
            caption: true
        }
    }
}
