// An icon re-drawn as a dot matrix: the source (an icon name from the theme
// or an image URL) is sampled on a grid and each cell becomes a dot sized by
// its brightness. For page emblems and empty states, where a picture should
// read as part of the printed sheet rather than a pasted icon.
import QtQuick

Item {
    id: root
    property string icon: ""
    property url source: icon.length > 0 ? "image://icon/" + icon : ""
    property real pitch: 4
    property color color: Tokens.ink
    implicitWidth: 64
    implicitHeight: 64

    Image {
        id: src
        anchors.fill: parent
        source: root.source
        sourceSize.width: Math.max(8, Math.round(root.width / root.pitch))
        sourceSize.height: Math.max(8, Math.round(root.height / root.pitch))
        visible: false
        smooth: true
        onStatusChanged: if (status === Image.Ready) probe.requestPaint()
    }
    Canvas {
        id: probe
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            if (src.status !== Image.Ready) return
            const cols = src.sourceSize.width, rows = src.sourceSize.height
            g.drawImage(src, 0, 0, cols, rows)
            const data = g.getImageData(0, 0, cols, rows).data
            g.reset()
            const px = width / cols, py = height / rows
            for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
                const i = (y * cols + x) * 4
                const a = data[i + 3] / 255
                const l = (0.299 * data[i] + 0.587 * data[i + 1] + 0.114 * data[i + 2]) / 255
                const v = a * (0.35 + 0.65 * l)
                if (v < 0.08) continue
                const r = Math.min(px, py) * 0.5 * Math.sqrt(v)
                g.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, Math.min(1, 0.4 + v))
                g.beginPath(); g.arc(x * px + px / 2, y * py + py / 2, r, 0, Math.PI * 2); g.fill()
            }
        }
    }
}
