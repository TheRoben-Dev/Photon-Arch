// Small state mark (dossier style): a square and a mono caps word. Neutrals
// carry state; red only for what needs attention.
// level: ok | info | off | warn | danger
import QtQuick

Item {
    id: root
    property string level: "off"
    property string text: ""
    readonly property bool attention: level === "warn" || level === "danger"
    readonly property color tone: attention ? Tokens.signal : level === "off" ? Tokens.inkFaint : Tokens.ink
    implicitWidth: label.implicitWidth + 30
    implicitHeight: 22

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 1
        border.color: root.attention ? Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.6) : Tokens.hair
    }
    Rectangle {
        width: 6; height: 6
        x: 10; anchors.verticalCenter: parent.verticalCenter
        color: root.level === "off" ? "transparent" : root.tone
        border.width: 1
        border.color: root.tone
    }
    Text {
        id: label
        x: 22; anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.tone
        font.family: Tokens.fontMono
        font.pixelSize: Tokens.fsXs - 1
        font.capitalization: Font.AllUppercase
        font.letterSpacing: (Tokens.fsXs - 1) * Tokens.labelTracking
    }
}
