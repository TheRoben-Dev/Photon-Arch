// Page header (dossier style): a mono eyebrow, the title in the serif, a
// muted subtitle and a hairline rule with an end tick.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title
    property string subtitle
    property string eyebrow: ""
    property alias trailing: side.data
    spacing: 8
    Layout.fillWidth: true

    IndexLabel {
        visible: root.eyebrow.length > 0
        text: root.eyebrow
        rule: false
    }
    RowLayout {
        Layout.fillWidth: true
        Text {
            text: root.title
            color: Tokens.ink
            font.family: Tokens.display
            font.pixelSize: 44
            font.letterSpacing: -0.4
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        RowLayout { id: side; spacing: 8 }
    }
    Text {
        text: root.subtitle
        visible: text.length > 0
        color: Tokens.inkDim
        font.family: Tokens.display
        font.italic: true
        font.pixelSize: Tokens.fRow + 2
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    Item {
        Layout.fillWidth: true
        Layout.topMargin: 6
        implicitHeight: 7
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Tokens.lineSoft }
        Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 7; color: Tokens.lineStrong }
    }
}
