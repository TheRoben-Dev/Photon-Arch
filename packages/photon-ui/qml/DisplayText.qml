// Display type (dossier style): names, clocks and headlines in the serif.
// italic: the one-line status sentence in the serif's italic, muted.
import QtQuick

Text {
    property bool italic: false
    color: italic ? Tokens.text_1 : Tokens.text_0
    font.family: Tokens.fontSerif
    font.italic: italic
    font.pixelSize: 48
    font.letterSpacing: -0.01 * font.pixelSize
    textFormat: Text.PlainText
}
