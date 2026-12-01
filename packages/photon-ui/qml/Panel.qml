// A chamfered card with a section label and a short cyan bar after its cut corner.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string title
    property color accent: Tokens.primary
    property bool active: false
    default property alias content: body.data
    implicitWidth: body.implicitWidth + 32
    implicitHeight: head.height + body.implicitHeight + 40
    Layout.fillWidth: true

    Chamfer {
        anchors.fill: parent
        fillColor: Tokens.bg_1
        strokeColor: root.active ? root.accent : Tokens.line
        Behavior on strokeColor { ColorAnimation { duration: Tokens.dur } }
    }
    // Accent bar where the top edge starts after the cut corner
    Rectangle {
        x: Tokens.chamfer; y: 0
        width: 24; height: 2
        color: root.accent
    }
    SectionLabel {
        id: head
        x: 16 + Tokens.chamfer; y: 14
        width: root.width - x - 16
        text: "// " + root.title
        visible: root.title.length > 0
    }
    ColumnLayout {
        id: body
        x: 16; y: head.y + head.height + 12
        width: root.width - 32
        spacing: 10
    }
}
