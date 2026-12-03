// Small mono caps label with wide tracking (dossier style), e.g. "// RECEIVE AUDIO".
import QtQuick

Text {
    property bool slashes: true
    color: Tokens.text_2
    font.family: Tokens.fontMono
    font.weight: Font.Medium
    font.pixelSize: Tokens.fsXs - 1
    font.letterSpacing: (Tokens.fsXs - 1) * Tokens.labelTracking
    font.capitalization: Font.AllUppercase
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
