// The sheet every Photon desktop widget is printed on: a hairline frame with
// registration crosses on its outer corners, an indexed header ("02
// TELEMETRY", a rule to the edge, a tag at the end) and a paper fill under it
// so the figures stay legible over any wallpaper. Everything is drawn at
// `designWidth` x `designHeight` and scaled by `s` to the space Plasma gives,
// so a resized widget stays the same print, larger or smaller.
import QtQuick
import org.photon.ui as P

Item {
    id: plate

    property real designWidth: 460
    property real designHeight: 250
    // 0: no fill (bare lines on the wallpaper), 1: veil (paper at 86%), 2: solid
    property int fill: 1
    property string index: "01"
    property string title: ""
    property string tag: ""
    property bool live: false
    default property alias content: body.data

    readonly property real s: Math.max(0.4, Math.min(width / designWidth, height / designHeight))
    implicitWidth: designWidth
    implicitHeight: designHeight

    Item {
        id: sheet
        width: Math.round(plate.designWidth * plate.s)
        height: Math.round(plate.designHeight * plate.s)
        anchors.centerIn: parent

        Rectangle {
            anchors.fill: parent
            color: plate.fill === 0 ? "transparent" : Qt.rgba(P.Tokens.paper.r, P.Tokens.paper.g, P.Tokens.paper.b, plate.fill === 2 ? 1 : 0.86)
            border.width: 1
            border.color: P.Tokens.rule_2
        }
        P.Crosshairs { anchors.fill: parent; anchors.margins: -0.5; size: Math.round(13 * Math.min(1.4, plate.s)) | 1 }

        // header: ● 02  TELEMETRY ───────────── OBSIDIAN ╷
        Item {
            id: head
            x: 20 * plate.s; y: 18 * plate.s
            width: parent.width - 40 * plate.s
            height: 12 * plate.s
            Row {
                id: headLeft
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10 * plate.s
                P.LiveDot {
                    visible: plate.live
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Math.round(6 * plate.s); implicitHeight: implicitWidth
                }
                Label { s: plate.s; text: plate.index; color: P.Tokens.text_1; anchors.verticalCenter: parent.verticalCenter }
                Label { s: plate.s; text: plate.title; anchors.verticalCenter: parent.verticalCenter }
            }
            Label {
                id: headTag
                s: plate.s
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: plate.tag
                color: P.Tokens.text_1
                width: Math.min(implicitWidth, head.width * 0.45)
                elide: Text.ElideLeft
            }
            Rectangle {
                anchors.left: headLeft.right; anchors.leftMargin: 12 * plate.s
                anchors.right: headTag.left; anchors.rightMargin: (plate.tag ? 12 : 0) * plate.s
                anchors.verticalCenter: parent.verticalCenter
                height: 1
                color: P.Tokens.line
            }
        }

        Item { id: body; anchors.fill: parent }
    }
}
