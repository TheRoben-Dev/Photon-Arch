// A numbered section label: "01  OVERVIEW", a hairline to the right edge and
// a small end tick. `live` puts a blinking red dot in front (live data).
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string index
    property string text
    property bool rule: true
    property bool live: false
    property color color: Tokens.text_2
    spacing: 10

    LiveDot { visible: root.live; Layout.alignment: Qt.AlignVCenter }
    Text {
        visible: root.index.length > 0
        text: root.index
        color: Tokens.text_1
        font.family: Tokens.fontMono
        font.weight: Font.Medium
        font.pixelSize: Tokens.fsXs - 1
        font.letterSpacing: (Tokens.fsXs - 1) * Tokens.labelTracking
    }
    Text {
        text: root.text
        color: root.color
        font.family: Tokens.fontMono
        font.weight: Font.Medium
        font.pixelSize: Tokens.fsXs - 1
        font.letterSpacing: (Tokens.fsXs - 1) * Tokens.labelTracking
        font.capitalization: Font.AllUppercase
        elide: Text.ElideRight
        Layout.maximumWidth: root.width > 0 ? root.width : -1
    }
    Item {
        visible: root.rule
        Layout.fillWidth: true
        implicitHeight: 7
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 4; height: 1; color: Tokens.line }
        Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 7; color: Tokens.text_3 }
    }
}
