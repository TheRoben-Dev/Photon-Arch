// One overview tile: a section's state at a glance. Click opens the section.
import QtQuick
import QtQuick.Layouts
import org.photon.ui as P

Item {
    id: tile
    property string title
    property string value
    property string hint
    property string level: "off"   // StatusPill level
    property string pill
    property color accent: P.Tokens.primary
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredHeight: 132
    implicitHeight: 132

    P.Chamfer {
        anchors.fill: parent
        fillColor: mouse.containsMouse ? P.Tokens.bg_2 : P.Tokens.bg_1
        strokeColor: mouse.containsMouse ? tile.accent : P.Tokens.line
        Behavior on strokeColor { ColorAnimation { duration: P.Tokens.dur } }
    }
    Rectangle { x: P.Tokens.chamfer; y: 0; width: 24; height: 2; color: tile.accent }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        anchors.topMargin: 14
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            P.SectionLabel { text: "// " + tile.title; Layout.fillWidth: true }
            P.StatusPill { visible: tile.pill.length > 0; level: tile.level; text: tile.pill }
        }
        Text {
            text: tile.value
            color: P.Tokens.text_0
            font.family: P.Tokens.fontDisplay
            font.weight: Font.DemiBold
            font.pixelSize: P.Tokens.fsXl
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            text: tile.hint
            color: P.Tokens.text_1
            font.pixelSize: P.Tokens.fsSm
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Item { Layout.fillHeight: true }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }
}
