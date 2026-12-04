// A live trace: one 1 px line over a tick baseline, newest sample on the
// right as a red square. `values` are 0..1, oldest first; `push(v)` appends
// one and drops the oldest when there are more than `samples`.
import QtQuick

Canvas {
    id: root
    property var values: []
    property int samples: 100
    property color lineColor: Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.85)
    property bool ticks: true
    implicitWidth: 300
    implicitHeight: 44

    function push(v) {
        const a = root.values.slice(-(root.samples - 1))
        a.push(Math.max(0, Math.min(1, v)))
        root.values = a
    }
    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        const g = getContext("2d")
        g.reset()
        if (root.ticks) {
            g.fillStyle = Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.12)
            for (let x = 0; x < width; x += 8) g.fillRect(x, height - 1, 1, x % 64 ? -2 : -6)
        }
        const n = root.values.length
        if (n < 2) return
        const dx = width / (root.samples - 1)
        const x0 = width - (n - 1) * dx
        g.strokeStyle = root.lineColor
        g.lineWidth = 1
        g.beginPath()
        let lx = 0, ly = 0
        for (let i = 0; i < n; i++) {
            lx = x0 + i * dx
            ly = height - 4 - root.values[i] * (height - 10)
            if (i === 0) g.moveTo(lx, ly); else g.lineTo(lx, ly)
        }
        g.stroke()
        g.fillStyle = Tokens.signal
        g.fillRect(lx - 3, ly - 2.5, 5, 5)
    }
    // a new Look (useLook) recolours the drawing
    Connections { target: Tokens; function on_LookChanged() { root.requestPaint() } }
}
