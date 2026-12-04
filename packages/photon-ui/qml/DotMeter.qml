// A meter made of dots (dossier style): a row of square-grid dots, lit up to
// `value` (0..1). Used where a number has a size worth seeing at a glance
// (CPU, memory, storage), not as decoration. `rows` stacks the grid; the last
// lit dot is red when `signalHead` is set.
import QtQuick

Canvas {
    id: root
    property real value: 0
    property int rows: 2
    property real pitch: 5
    property real dot: 2.2
    property bool signalHead: false
    property color color: Tokens.ink
    implicitHeight: rows * pitch
    onValueChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const cols = Math.floor(width / pitch)
        const lit = Math.round(Math.max(0, Math.min(1, value)) * cols)
        for (let x = 0; x < cols; x++) {
            for (let y = 0; y < rows; y++) {
                const on = x < lit
                g.fillStyle = on ? (root.signalHead && x === lit - 1 ? Tokens.signal : root.color)
                                 : Qt.rgba(root.color.r, root.color.g, root.color.b, 0.14)
                const r = on ? dot : dot * 0.6
                g.fillRect(x * pitch + (pitch - r) / 2, y * pitch + (pitch - r) / 2, r, r)
            }
        }
    }
    // a new Look (useLook) recolours the drawing
    Connections { target: Tokens; function on_LookChanged() { root.requestPaint() } }
}
