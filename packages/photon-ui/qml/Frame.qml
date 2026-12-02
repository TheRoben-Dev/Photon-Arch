// A hairline frame with crosshairs on its corners: the dossier's basic box.
import QtQuick

Item {
    id: root
    property color color: Tokens.rule_2
    property color fill: "transparent"
    property bool marks: true
    default property alias content: inner.data

    Rectangle {
        anchors.fill: parent
        color: root.fill
        border.width: 1
        border.color: root.color
    }
    Crosshairs { anchors.fill: parent; visible: root.marks; anchors.margins: -0.5 }
    Item { id: inner; anchors.fill: parent }
}
