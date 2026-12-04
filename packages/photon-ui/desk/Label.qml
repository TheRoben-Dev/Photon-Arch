// The dossier's small print: JetBrains Mono, caps, tracked at .2 em.
import QtQuick
import org.photon.ui as P

Text {
    property real s: 1
    property real size: 10
    color: P.Tokens.inkMuted
    font.family: P.Tokens.mono
    font.weight: Font.Medium
    readonly property int px: Math.max(6, Math.round(size * s))
    font.pixelSize: px
    font.letterSpacing: px * P.Tokens.labelTracking
    font.capitalization: Font.AllUppercase
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
