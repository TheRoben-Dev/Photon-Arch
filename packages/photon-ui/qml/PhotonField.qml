// The photon field: Photon's hero art in the dossier style. A dot-matrix
// planet lit from the upper left turns slowly; a beam of dots strikes it and
// leaves as four hairline rays, one of them red; a small moon circles on a
// tilted orbit; hairline rings with degree ticks frame it.
//
// Light on resources: the dots are one fragment shader (photonfield.frag), the
// CPU only advances `phase` at `fps` (30) while the field is visible and
// `running`, and everything stops when it is hidden. `still: true` draws one
// frame and never animates.
//
// ringPoint(angle, k) gives a point on ring k (a multiple of the radius) in
// the field's coordinates, for leader lines.
import QtQuick

Item {
    id: root
    property real radius: Math.min(width, height) * 0.3
    property real cx: width * 0.55
    property real cy: height * 0.5
    property real dotStep: 6
    property real beam: 0.72
    property int signalRay: 2
    property real rayLength: 2.6          // in radii; the rays fade out by then
    property var rings: [1.16, 1.4, 1.86]
    property bool running: true
    property bool still: false
    property int fps: 30
    property real phase: 0              // 0..1 over Tokens.planetLoop
    property color color: Tokens.ink

    readonly property real pulse3: (phase * 3) % 1          // a photon every third of the loop
    readonly property real pulse: pulse3 < 0.35 ? pulse3 / 0.35 : -1
    readonly property real flare: pulse3 > 0.35 && pulse3 < 0.6 ? Math.sin((pulse3 - 0.35) / 0.25 * Math.PI) : 0

    function ringPoint(angle, k) {
        return Qt.point(cx + Math.cos(angle) * radius * k, cy + Math.sin(angle) * radius * k)
    }

    Timer {
        interval: Math.round(1000 / root.fps)
        repeat: true
        running: root.running && !root.still && root.visible && root.width > 0
        onTriggered: root.phase = (root.phase + interval / Tokens.planetLoop) % 1
    }

    // hairline rings, drawn once
    Canvas {
        id: ringCanvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            g.lineWidth = 1
            for (let i = 0; i < root.rings.length; i++) {
                g.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, 0.2 - i * 0.05)
                if (g.setLineDash) g.setLineDash(i === 1 ? [2, 5] : [])
                g.beginPath()
                g.arc(root.cx, root.cy, root.radius * root.rings[i], 0, Math.PI * 2)
                g.stroke()
            }
        }
    }
    // degree ticks on the outer ring; they turn 90 degrees per loop (one layer, GPU transform)
    Canvas {
        id: ticks
        readonly property real ro: root.radius * root.rings[root.rings.length - 1]
        x: root.cx - ro - 12; y: root.cy - ro - 12
        width: (ro + 12) * 2; height: width
        rotation: root.phase * 90
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            const c = width / 2
            for (let a = 0; a < 360; a += 5) {
                const t = a * Math.PI / 180, big = a % 30 === 0
                g.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, big ? 0.32 : 0.13)
                g.beginPath()
                g.moveTo(c + Math.cos(t) * ro, c + Math.sin(t) * ro)
                g.lineTo(c + Math.cos(t) * (ro + (big ? 10 : 4)), c + Math.sin(t) * (ro + (big ? 10 : 4)))
                g.stroke()
            }
        }
    }

    ShaderEffect {
        anchors.fill: parent
        property vector2d size: Qt.vector2d(width, height)
        property vector2d center: Qt.vector2d(root.cx, root.cy)
        property real radius: root.radius
        property real dotStep: root.dotStep
        property real beam: root.beam
        property real spin: root.phase * Math.PI * 2
        property real pulse: root.pulse
        property real moonAngle: root.phase * Math.PI * 4 + 1.2
        property color paper: root.color
        fragmentShader: Qt.resolvedUrl("shaders/photonfield.frag.qsb")
    }

    // the rays leave the far side of the planet; the signal one drifts and flares
    Repeater {
        model: [-0.16, -0.05, 0.06, 0.17]
        Rectangle {
            required property real modelData
            required property int index
            readonly property bool sig: index === root.signalRay
            x: root.cx + Math.cos(root.beam) * root.radius
            y: root.cy + Math.sin(root.beam) * root.radius - height / 2
            readonly property color tone: sig ? Qt.rgba(Tokens.signal.r, Tokens.signal.g, Tokens.signal.b, 0.75 + 0.25 * root.flare)
                                              : Qt.rgba(root.color.r, root.color.g, root.color.b, 0.5 - index * 0.08)
            // the rays run out into the dark instead of off the page
            width: root.radius * root.rayLength * (sig ? 1.25 : 1 - index * 0.06)
            height: sig ? 1.2 + root.flare * 1.3 : 1
            transformOrigin: Item.Left
            rotation: (root.beam + modelData + (sig ? Math.sin(root.phase * Math.PI * 6) * 0.025 : 0)) * 180 / Math.PI
            antialiasing: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: tone }
                GradientStop { position: 0.55; color: tone }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }
}
