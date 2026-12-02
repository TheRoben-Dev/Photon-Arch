// A titled panel of label/value rows; rows with no value are left out.
import QtQuick
import QtQuick.Layouts
import org.photon.ui as P

P.Panel {
    id: root
    property var rows: []
    visible: rows.some(r => r[1] && String(r[1]).trim().length > 0)

    Repeater {
        model: root.rows
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 16
            visible: !!modelData[1] && String(modelData[1]).trim().length > 0
            P.SectionLabel {
                text: modelData[0]
                slashes: false
                Layout.preferredWidth: 130
                Layout.alignment: Qt.AlignTop
                topPadding: 2
            }
            Text {
                // first line bright, the rest (details) dim
                readonly property var parts: String(modelData[1]).split("\n")
                text: parts[0] + (parts.length > 1 ? "<br><font color=\"" + P.Tokens.text_1 + "\" size=\"2\">" + parts.slice(1).join("<br>") + "</font>" : "")
                textFormat: Text.StyledText
                color: P.Tokens.text_0
                font.pixelSize: P.Tokens.fsMd + 1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
