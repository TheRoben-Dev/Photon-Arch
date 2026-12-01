// Uppercase display label with Nightgrid's tracking, e.g. "// RECEIVE AUDIO".
import QtQuick

Text {
    property bool slashes: true
    color: Tokens.text_1
    font.family: Tokens.fontDisplay
    font.weight: Font.DemiBold
    font.pixelSize: Tokens.fsSm
    font.letterSpacing: Tokens.fsSm * Tokens.tracking
    font.capitalization: Font.AllUppercase
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
