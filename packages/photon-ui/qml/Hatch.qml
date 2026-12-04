// Diagonal hatching: empty space, free storage, disabled or reserved areas.
import QtQuick

Canvas {
    id: root
    property color color: Tokens.line
    property int pitch: 6
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        g.strokeStyle = root.color
        g.lineWidth = 1
        g.beginPath()
        for (let x = -height; x < width; x += root.pitch) {
            g.moveTo(x, height); g.lineTo(x + height, 0)
        }
        g.stroke()
    }
    // a new Look (useLook) recolours the drawing
    Connections { target: Tokens; function on_LookChanged() { root.requestPaint() } }
}
