// Small state badge: a dot and an uppercase word. level: ok | warn | off | danger | info
import QtQuick

Item {
    id: root
    property string level: "off"
    property string text: ""
    readonly property color tone: level === "ok" ? Tokens.ok
                                : level === "warn" ? Tokens.warn
                                : level === "danger" ? Tokens.danger
                                : level === "info" ? Tokens.primary : Tokens.text_1
    implicitWidth: label.implicitWidth + 30
    implicitHeight: 22

    Chamfer {
        anchors.fill: parent
        cut: Tokens.chamferSm
        fillColor: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.10)
        strokeColor: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.45)
    }
    Rectangle {
        id: dot
        width: 6; height: 6; radius: 3
        x: 10; anchors.verticalCenter: parent.verticalCenter
        color: root.tone
    }
    Text {
        id: label
        x: 22; anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.tone
        font.family: Tokens.fontMono
        font.pixelSize: Tokens.fsXs
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1
    }
}
