// Chamfered button. primary: white fill with dark text.
import QtQuick
import QtQuick.Controls as QQC2

QQC2.AbstractButton {
    id: root
    property bool primary: false
    implicitHeight: Math.max(Tokens.hit, 32)
    implicitWidth: label.implicitWidth + 32
    hoverEnabled: true

    background: Chamfer {
        cut: Tokens.chamferSm
        fillColor: root.primary ? (root.down ? Qt.darker(Tokens.primary, 1.2) : Tokens.primary)
                                : (root.hovered ? Tokens.line : Tokens.bg_2)
        strokeColor: root.visualFocus ? Tokens.primary : (root.primary ? Tokens.primary : Tokens.line)
        opacity: root.enabled ? 1 : 0.4
    }
    contentItem: Text {
        id: label
        text: root.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.primary ? Tokens.on_accent : Tokens.text_0
        font.family: Tokens.fontDisplay
        font.weight: Font.DemiBold
        font.pixelSize: Tokens.fsSm
        font.letterSpacing: Tokens.fsSm * 0.1
        font.capitalization: Font.AllUppercase
        opacity: root.enabled ? 1 : 0.5
    }
}
