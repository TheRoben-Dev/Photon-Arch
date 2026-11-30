// One setting: a label, an optional hint below it, and a control on the right.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string label
    property string hint
    default property alias control: slot.data
    Layout.fillWidth: true
    spacing: 16

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text {
            text: root.label
            color: Tokens.text_0
            font.pixelSize: Tokens.fsMd + 1
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
        Text {
            text: root.hint
            visible: text.length > 0
            color: Tokens.text_1
            font.pixelSize: Tokens.fsSm
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
    }
    RowLayout { id: slot; spacing: 8 }
}
