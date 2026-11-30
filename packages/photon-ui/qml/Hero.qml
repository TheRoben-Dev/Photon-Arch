// Page header: big display title, a subtitle and a cyan-to-magenta rule.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title
    property string subtitle
    property alias trailing: side.data
    spacing: 6
    Layout.fillWidth: true

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: root.title
            color: Tokens.text_0
            font.family: Tokens.fontDisplay
            font.weight: Font.Bold
            font.pixelSize: 30
            font.letterSpacing: 30 * 0.08
            font.capitalization: Font.AllUppercase
            Layout.fillWidth: true
        }
        RowLayout { id: side; spacing: 8 }
    }
    Text {
        text: root.subtitle
        visible: text.length > 0
        color: Tokens.text_1
        font.pixelSize: Tokens.fsMd
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 6
        height: 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Tokens.primary }
            GradientStop { position: 0.55; color: Qt.rgba(Tokens.secondary.r, Tokens.secondary.g, Tokens.secondary.b, 0.6) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
