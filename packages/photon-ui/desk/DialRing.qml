// The clock as a line circle: an outer ring of 60 minute ticks lit up to the
// current minute, a dotted inner ring with the twelve hours (the current hour
// filled), and the second as a red square riding the outer ring.
import QtQuick
import org.photon.ui as P

Canvas {
    id: root
    property date now: new Date()
    property bool seconds: true
    property real s: 1
    onNowChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const c = P.Tokens.ink, rgba = o => Qt.rgba(c.r, c.g, c.b, o)
        const cx = width / 2, cy = height / 2, R = Math.min(width, height) / 2 - 12 * s
        const a0 = -Math.PI / 2, m = now.getMinutes(), h = now.getHours() % 12
        g.lineWidth = 1
        // minute ticks
        for (let i = 0; i < 60; i++) {
            const t = a0 + i / 60 * Math.PI * 2, r1 = R + 3 * s, r2 = R + (i % 5 ? 7 : 11) * s
            g.strokeStyle = i <= m ? rgba(i % 5 ? 0.75 : 0.95) : rgba(i % 5 ? 0.16 : 0.3)
            g.beginPath(); g.moveTo(cx + Math.cos(t) * r1, cy + Math.sin(t) * r1)
            g.lineTo(cx + Math.cos(t) * r2, cy + Math.sin(t) * r2); g.stroke()
        }
        // the hairline ring, and the hour's arc drawn 2 px
        g.strokeStyle = rgba(0.2)
        g.beginPath(); g.arc(cx, cy, R, 0, Math.PI * 2); g.stroke()
        g.strokeStyle = rgba(0.95); g.lineWidth = 2
        g.beginPath(); g.arc(cx, cy, R, a0, a0 + (m + now.getSeconds() / 60) / 60 * Math.PI * 2); g.stroke()
        g.lineWidth = 1
        // dotted inner ring with the hours
        const Ri = R - 18 * s
        g.fillStyle = rgba(0.22)
        for (let i = 0; i < 120; i++) {
            const t = a0 + i / 120 * Math.PI * 2
            g.fillRect(cx + Math.cos(t) * Ri - 0.5, cy + Math.sin(t) * Ri - 0.5, 1, 1)
        }
        for (let i = 0; i < 12; i++) {
            const t = a0 + i / 12 * Math.PI * 2, d = (i === h ? 5 : 3) * s
            const x = cx + Math.cos(t) * Ri, y = cy + Math.sin(t) * Ri
            g.fillStyle = i === h ? rgba(1) : P.Tokens.paper
            g.strokeStyle = rgba(i === h ? 1 : 0.5)
            g.beginPath(); g.arc(x, y, d / 2 + 0.5, 0, Math.PI * 2); g.fill(); g.stroke()
        }
        // the second
        if (seconds) {
            const t = a0 + now.getSeconds() / 60 * Math.PI * 2, q = Math.round(6 * s)
            g.fillStyle = P.Tokens.signal
            g.fillRect(cx + Math.cos(t) * R - q / 2, cy + Math.sin(t) * R - q / 2, q, q)
        }
    }
    Connections { target: P.Tokens; function on_LookChanged() { root.requestPaint() } }
}
