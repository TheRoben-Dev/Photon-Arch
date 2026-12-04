// A signal rule: a thin sine line, full height on the left part, then lower.
import QtQuick

Canvas {
    id: root
    property real period: 3.2
    property real solid: 0.22
    property color color: Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.5)
    implicitHeight: 14
    onWidthChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        g.strokeStyle = root.color
        g.lineWidth = 1
        g.beginPath()
        for (let x = 0; x <= width; x++) {
            const a = 0.35 * height * (x < width * root.solid ? 1 : 0.55)
            const y = height / 2 + Math.sin(x / root.period) * a
            if (x === 0) g.moveTo(x, y); else g.lineTo(x, y)
        }
        g.stroke()
    }
    // a new Look (useLook) recolours the drawing
    Connections { target: Tokens; function on_LookChanged() { root.requestPaint() } }
}
