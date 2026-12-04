// Display type for the widgets: Instrument Serif, set a hair tight.
// italic: the one-line sentence, muted.
import QtQuick
import org.photon.ui as P

Text {
    property real s: 1
    property real size: 48
    property bool italic: false
    readonly property int px: Math.round(size * s)
    color: italic ? P.Tokens.inkDim : P.Tokens.ink
    font.family: P.Tokens.fontSerif
    font.italic: italic
    font.pixelSize: px
    font.letterSpacing: italic ? 0 : -0.01 * px
    textFormat: Text.PlainText
}
