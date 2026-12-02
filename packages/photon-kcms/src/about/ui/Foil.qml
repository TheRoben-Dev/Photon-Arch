// The card's foil: a fine pattern that only shows where the light band
// crosses it, plus the band's own soft sheen. White, with a thin red fringe
// on the brighter tiers; never a rainbow (Nightgrid is black, white and red).
//
// pattern: "lines" (holo), "hex" (prism), "grid" (ultra rare)
// pos:     where the band is, 0..1 across the card (follows the pointer)
import QtQuick
import QtQuick.Effects
import org.photon.ui as P

Item {
    id: root
    property string pattern: "lines"
    property real pos: 0.4
    property real strength: 0.5       // how much of the pattern the band lights
    property real sheen: 0.10         // the band's own glow
    property bool fringe: false       // a red edge on the band
    property real angle: 24
    clip: true

    Canvas {
        id: texture
        anchors.fill: parent
        visible: false
        layer.enabled: true
        onPatternChanged: requestPaint()
        property string pattern: root.pattern
        onPaint: {
            const g = getContext("2d")
            g.reset()
            g.strokeStyle = "rgba(255,255,255,0.9)"
            g.fillStyle = "rgba(255,255,255,0.9)"
            g.lineWidth = 1
            if (pattern === "lines") {
                g.beginPath()
                for (let x = -height; x < width; x += 5) { g.moveTo(x, height); g.lineTo(x + height, 0) }
                g.stroke()
            } else if (pattern === "hex") {
                const r = 9, w = r * Math.sqrt(3)
                g.beginPath()
                for (let row = -1, y = 0; y < height + r * 2; row++, y = row * r * 1.5) {
                    for (let x = (row % 2) * w / 2 - w; x < width + w; x += w) {
                        for (let k = 0; k < 6; k++) {
                            const a = Math.PI / 3 * k + Math.PI / 6
                            const px = x + r * Math.cos(a), py = y + r * Math.sin(a)
                            k === 0 ? g.moveTo(px, py) : g.lineTo(px, py)
                        }
                        g.closePath()
                    }
                }
                g.stroke()
            } else {
                // ultra rare: Nightgrid's grid, crossing dots, and scattered glints
                g.globalAlpha = 0.55
                g.beginPath()
                for (let x = 0; x < width; x += 16) { g.moveTo(x + 0.5, 0); g.lineTo(x + 0.5, height) }
                for (let y = 0; y < height; y += 16) { g.moveTo(0, y + 0.5); g.lineTo(width, y + 0.5) }
                g.stroke()
                g.globalAlpha = 1
                for (let x = 0; x < width; x += 16)
                    for (let y = 0; y < height; y += 16) g.fillRect(x - 1, y - 1, 2, 2)
                let seed = 11
                const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
                for (let i = 0; i < width * height / 900; i++) {
                    const x = rnd() * width, y = rnd() * height, s = 1 + rnd() * 3
                    g.fillRect(x - s, y - 0.5, s * 2, 1); g.fillRect(x - 0.5, y - s, 1, s * 2)
                }
            }
        }
    }

    // The light band: wide, soft, at an angle; `pos` slides it across
    Item {
        id: band
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            width: Math.hypot(root.width, root.height) * 2
            height: width
            anchors.centerIn: parent
            rotation: root.angle
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: Math.max(0.01, 0.25 + root.pos * 0.5 - 0.09); color: "transparent" }
                GradientStop { position: 0.25 + root.pos * 0.5; color: "white" }
                GradientStop { position: Math.min(0.99, 0.25 + root.pos * 0.5 + 0.09); color: "transparent" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: texture
        maskEnabled: true
        maskSource: band
        maskThresholdMin: 0.35
        maskSpreadAtMin: 0.35
        opacity: root.strength
    }
    // The band's own glow, and its red fringe on the brighter tiers
    Item {
        anchors.fill: parent
        Rectangle {
            width: Math.hypot(root.width, root.height) * 2
            height: width
            anchors.centerIn: parent
            rotation: root.angle
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: Math.max(0.01, 0.25 + root.pos * 0.5 - 0.06); color: "transparent" }
                GradientStop { position: 0.25 + root.pos * 0.5; color: Qt.rgba(1, 1, 1, root.sheen) }
                GradientStop { position: Math.min(0.98, 0.25 + root.pos * 0.5 + 0.045); color: root.fringe ? Qt.rgba(P.Tokens.secondary.r, P.Tokens.secondary.g, P.Tokens.secondary.b, root.sheen * 1.3) : Qt.rgba(1, 1, 1, root.sheen * 0.4) }
                GradientStop { position: Math.min(0.99, 0.25 + root.pos * 0.5 + 0.07); color: "transparent" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
}
