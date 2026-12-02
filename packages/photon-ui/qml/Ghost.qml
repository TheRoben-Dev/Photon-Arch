// An oversized outlined word far behind the content, at 5% (dossier style).
import QtQuick

Text {
    color: "transparent"
    style: Text.Outline
    styleColor: Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, Tokens.ghostOpacity)
    font.family: Tokens.fontSerif
    font.pixelSize: 300
    lineHeight: 0.8
    textFormat: Text.PlainText
    enabled: false
}
