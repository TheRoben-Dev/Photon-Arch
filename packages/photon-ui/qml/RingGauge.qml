// A line-circle gauge: a hairline ring, a dotted inner ring, 60 ticks lit up
// to `value` (0..1), a 2 px arc and a red square at its end.
import QtQuick

Canvas {
    id: root
    property real value: 0
    property color color: Tokens.text_0
    implicitWidth: 200
    implicitHeight: 200
    onValueChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const cx = width / 2, cy = height / 2, R = Math.min(width, height) / 2 - 14
        const c = root.color, a0 = -Math.PI / 2, v = Math.max(0, Math.min(1, root.value))
        const rgba = (o) => Qt.rgba(c.r, c.g, c.b, o)
        g.lineWidth = 1
        g.strokeStyle = rgba(0.16)
        g.beginPath(); g.arc(cx, cy, R, 0, Math.PI * 2); g.stroke()
        g.setLineDash && g.setLineDash([2, 4])
        g.beginPath(); g.arc(cx, cy, R - 16, 0, Math.PI * 2); g.stroke()
        g.setLineDash && g.setLineDash([])
        for (let i = 0; i < 60; i++) {
            const t = a0 + i / 60 * Math.PI * 2, r1 = R + 6, r2 = R + 6 + (i % 5 ? 4 : 8)
            g.strokeStyle = i / 60 < v ? rgba(0.95) : rgba(0.2)
            g.beginPath(); g.moveTo(cx + Math.cos(t) * r1, cy + Math.sin(t) * r1)
            g.lineTo(cx + Math.cos(t) * r2, cy + Math.sin(t) * r2); g.stroke()
        }
        if (v > 0) {
            g.strokeStyle = rgba(1); g.lineWidth = 2
            g.beginPath(); g.arc(cx, cy, R, a0, a0 + v * Math.PI * 2); g.stroke()
            const te = a0 + v * Math.PI * 2
            g.fillStyle = Tokens.signal
            g.fillRect(cx + Math.cos(te) * R - 3, cy + Math.sin(te) * R - 3, 6, 6)
        }
    }
    // a new Look (useLook) recolours the drawing
    Connections { target: Tokens; function on_LookChanged() { root.requestPaint() } }
}
