// The minute as a ruler: 60 ticks, every fifth taller, lit up to the current
// second; the current second is the red mark. Redrawn once a second.
import QtQuick
import org.photon.ui as P

Canvas {
    id: root
    property int second: 0
    property real s: 1
    onSecondChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const c = P.Tokens.ink
        const step = (width - 1) / 59
        for (let i = 0; i < 60; i++) {
            const x = Math.round(i * step)
            const tall = i % 5 === 0
            const h = Math.round((tall ? 1 : 0.5) * height)
            g.fillStyle = i === root.second ? P.Tokens.signal
                        : i < root.second ? Qt.rgba(c.r, c.g, c.b, tall ? 0.9 : 0.6)
                        : Qt.rgba(c.r, c.g, c.b, tall ? 0.28 : 0.14)
            g.fillRect(x, height - h, i === root.second ? Math.max(2, Math.round(2 * root.s)) : 1, h)
        }
    }
    Connections { target: P.Tokens; function on_LookChanged() { root.requestPaint() } }
}
