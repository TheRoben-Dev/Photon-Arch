// The track as a signal rule: a sine line drawn full where it has played and
// low and faint ahead, ticks along the base, and the playhead as a red square.
// Click or drag to seek, when the player allows it.
import QtQuick
import org.photon.ui as P

Canvas {
    id: root
    property real progress: 0          // 0..1
    property real s: 1
    property bool seekable: false
    signal seek(real fraction)
    onProgressChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const c = P.Tokens.ink, mid = height / 2 - 2 * s
        const head = Math.round(Math.max(0, Math.min(1, progress)) * width)
        const per = 3.2 * s
        g.lineWidth = 1
        g.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.85)
        g.beginPath()
        for (let x = 0; x <= head; x++) {
            const y = mid + Math.sin(x / per) * 0.35 * height
            if (x === 0) g.moveTo(x, y); else g.lineTo(x, y)
        }
        g.stroke()
        g.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.25)
        g.beginPath()
        for (let x = head; x <= width; x++) {
            const y = mid + Math.sin(x / per) * 0.12 * height
            if (x === head) g.moveTo(x, y); else g.lineTo(x, y)
        }
        g.stroke()
        g.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.14)
        for (let x = 0; x < width; x += 8 * s) g.fillRect(Math.round(x), height - 1, 1, -Math.round(2 * s))
        const q = Math.round(5 * s)
        g.fillStyle = P.Tokens.signal
        g.fillRect(head - q / 2, mid - q / 2, q, q)
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.seekable
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onReleased: mouse => root.seek(Math.max(0, Math.min(1, mouse.x / root.width)))
    }
    Connections { target: P.Tokens; function on_LookChanged() { root.requestPaint() } }
}
