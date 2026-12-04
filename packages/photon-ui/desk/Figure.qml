// A reading: the system UI face, tabular figures, set large.
import QtQuick
import org.photon.ui as P

Text {
    property real s: 1
    property real size: 26
    color: P.Tokens.ink
    font.family: P.Tokens.ui
    font.weight: Font.Medium
    font.pixelSize: Math.round(size * s)
    font.features: { "tnum": 1 }
    textFormat: Text.PlainText
}
