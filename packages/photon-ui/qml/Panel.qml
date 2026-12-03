// A settings block (dossier style): a hairline frame with registration ticks
// on its corners, a numbered mono label and the content under it.
// `index` ("01") is optional; `active` lifts the frame to full ink.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string title
    property string index
    property color accent: Tokens.primary
    property bool active: false
    default property alias content: body.data
    implicitWidth: body.implicitWidth + 40
    implicitHeight: head.height + body.implicitHeight + 46
    Layout.fillWidth: true

    Chamfer {
        anchors.fill: parent
        cut: Tokens.chamferSm
        fillColor: Tokens.bg_0
        strokeColor: root.active ? root.accent : Tokens.hair
        Behavior on strokeColor { ColorAnimation { duration: Tokens.dur } }
    }
    Ticks { arm: 7; color: Tokens.lineStrong }
    IndexLabel {
        id: head
        x: 20; y: 16
        width: root.width - 40
        index: root.index
        text: root.title.replace(/^\/\/\s*/, "")
        visible: root.title.length > 0
    }
    ColumnLayout {
        id: body
        x: 20; y: head.visible ? head.y + head.height + 14 : 20
        width: root.width - 40
        spacing: 10
    }
}
