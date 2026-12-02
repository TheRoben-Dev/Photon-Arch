// Button (dossier style): a hairline chip with one cut corner and a tracked
// mono caps label. primary: a bone plate with dark ink.
import QtQuick
import QtQuick.Controls as QQC2

QQC2.AbstractButton {
    id: root
    property bool primary: false
    implicitHeight: Math.max(Tokens.hit, 30)
    implicitWidth: label.implicitWidth + 28
    hoverEnabled: true

    background: Chamfer {
        cut: 7
        fillColor: root.primary ? (root.down ? Qt.darker(Tokens.bone, 1.15) : Tokens.bone)
                                : (root.down ? Tokens.tint16 : root.hovered ? Tokens.tint10 : "transparent")
        strokeColor: root.visualFocus || root.primary ? Tokens.bone : Tokens.lineStrong
        opacity: root.enabled ? 1 : 0.4
    }
    contentItem: Text {
        id: label
        text: root.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.primary ? Tokens.inkOnBone : Tokens.ink
        font.family: Tokens.mono
        font.weight: Font.Medium
        font.pixelSize: Tokens.fMicro - 1
        font.letterSpacing: (Tokens.fMicro - 1) * Tokens.labelTracking
        font.capitalization: Font.AllUppercase
        opacity: root.enabled ? 1 : 0.5
    }
}
