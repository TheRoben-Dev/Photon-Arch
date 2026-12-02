// Photon's mark in text, printed the way fastfetch prints a distro logo,
// with the system lines beside it. It decodes in on open, then a photon
// (one red cell with a white trail) circles the hexagon while the arrow
// breathes. Grey and white with that one red point, nothing more.
//
// `time` (seconds) drives everything, so a still frame is just a time.
import QtQuick
import org.photon.ui as P

Item {
    id: root

    property var info: []            // [[key, value], ...] beside the logo
    property string header: ""       // "user@host"
    property real fontSize: 10
    property bool showInfo: true
    property bool showLogo: true
    property bool running: true      // false: hold the frame at `time`
    property real time: 0
    property color dim: P.Tokens.text_1
    property color lit: P.Tokens.text_0
    property color accent: P.Tokens.secondary
    // Every motion repeats in exactly `cycle` seconds (once the logo has
    // decoded), so a GIF of one cycle loops without a seam.
    readonly property real cycle: 8
    readonly property real w: 2 * Math.PI / cycle

    readonly property var art: [
        "            .-+#@@@@#+-.",
        "         :=*%@@@@@@@@@@%*=:",
        "     .=*#@@@@@#*-..-+#@@@@@%*=:",
        " .-+#@@@@@%*=:        :=*%@@@@@#+-.",
        "#%@@@@%*=:                :=*%@@@@%#",
        "@@@%+-.        :+##+:        .-+%@@@",
        "@@@+       .-*%@@@@@@%*-.       +@@@",
        "@@@*     .#@@@@##@@%#@@@@#.     +@@@",
        "@@@*      =%*-. *@@# .-*%=      +@@@",
        "@@@*            *@@#            +@@@",
        "@@@*            *@@#            +@@@",
        "@@@*            *@@#            +@@@",
        "@@@+            #@@#            +@@@",
        "@@@%+-.         =++=          :+#@@@",
        "#%@@@@%*=:                :=*%@@@@%#",
        " .-+#@@@@@%*=:        .=*#@@@@@#*-.",
        "     :=*%@@@@@#+-..-+#@@@@@%*=:",
        "         :=*%@@@@%%@@@@%*=:",
        "            .-+#@@@@#+-."
    ]
    readonly property int cols: 36
    readonly property string glyphs: ".:-=+*#%@"

    // Per cell: its final character, when it decodes, and whether it is on
    // the ring (with its angle) or the arrow. Worked out once.
    readonly property var cells: {
        const out = []
        let seed = 7
        const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
        const cx = (cols - 1) / 2, cy = (art.length - 1) / 2
        for (let r = 0; r < art.length; r++) {
            const row = []
            for (let c = 0; c < cols; c++) {
                const ch = art[r][c] || " "
                const dx = (c - cx) / cx, dy = (r - cy) / cy
                const inner = r >= 5 && r <= 13 && c >= 8 && c <= 28       // the arrow's box
                const ring = ch !== " " && !inner
                row.push({ ch: ch, at: 0.1 + r * 0.045 + rnd() * 0.35, ring: ring,
                           angle: Math.atan2(dy, dx), arrow: ch !== " " && !ring })
            }
            out.push(row)
        }
        return out
    }

    function mix(a, b, k) {
        k = Math.max(0, Math.min(1, k))
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1)
    }
    function hex(c) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2)
        return "#" + h(c.r) + h(c.g) + h(c.b)
    }

    // One row as styled text, runs of one colour grouped.
    function rowText(r, t) {
        const head = (t * 2 * w) % (Math.PI * 2) - Math.PI           // two laps a cycle
        const breath = 0.35 + 0.35 * Math.sin(t * 2 * w)
        let html = "", run = "", runColor = ""
        const flush = () => { if (run) html += "<font color=\"" + runColor + "\">" + run + "</font>"; run = "" }
        for (let c = 0; c < cols; c++) {
            const cell = cells[r][c]
            let ch = cell.ch, color = "#000000"
            if (ch === " " || t < cell.at) {
                ch = "&nbsp;"
            } else if (t < cell.at + 0.22) {
                ch = glyphs[Math.floor((t * 40 + r * 3 + c * 7) % glyphs.length)]   // still decoding
                color = hex(mix(dim, lit, 0.4))
            } else if (cell.ring && t > 1.6) {
                let d = head - cell.angle
                d = ((d % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2)             // how far behind the photon
                color = d < 0.16 ? String(accent) : hex(mix(dim, lit, d < 1.3 ? 1 - d / 1.3 : 0))
            } else if (cell.arrow && t > 1.6) {
                color = hex(mix(dim, lit, breath + 0.25))
            } else {
                color = hex(cell.arrow ? mix(dim, lit, 0.6) : dim)
            }
            if (color !== runColor) { flush(); runColor = color }
            run += ch
        }
        flush()
        return html
    }

    implicitWidth: (showLogo ? logo.width : 0) + (showInfo ? infoCol.x + infoCol.implicitWidth : 0)
    implicitHeight: Math.max(showLogo ? logo.height : 0, showInfo ? infoCol.implicitHeight : 0)

    Timer {
        // ~30 frames a second, only while the page is on screen
        interval: 33
        repeat: true
        running: root.running && root.visible
        property double started: 0
        onTriggered: {
            if (!started) started = Date.now() - root.time * 1000
            root.time = (Date.now() - started) / 1000
        }
        onRunningChanged: started = 0
    }

    Column {
        id: logo
        visible: root.showLogo
        Repeater {
            model: root.art.length
            Text {
                required property int index
                text: root.rowText(index, root.time)
                textFormat: Text.StyledText
                font.family: P.Tokens.fontMono
                font.pixelSize: root.fontSize
                lineHeight: 0.98
            }
        }
    }

    Column {
        id: infoCol
        visible: root.showInfo
        x: root.showLogo ? logo.width + 18 : 0
        y: root.showLogo ? (logo.height - height) / 2 : 0
        spacing: 1

        readonly property real shown: root.time - 1.2   // the lines print after the logo

        Text {
            visible: infoCol.shown > 0
            text: root.header.replace("@", "<font color=\"" + root.accent + "\">@</font>")
            textFormat: Text.StyledText
            color: root.lit
            font.family: P.Tokens.fontMono
            font.pixelSize: root.fontSize + 1
            font.bold: true
        }
        Text {
            visible: infoCol.shown > 0.04
            text: "-".repeat(Math.max(8, root.header.length))
            color: root.dim
            font.family: P.Tokens.fontMono
            font.pixelSize: root.fontSize
        }
        Repeater {
            model: root.info
            Text {
                required property var modelData
                required property int index
                visible: infoCol.shown > 0.08 + index * 0.05
                text: "<font color=\"" + root.lit + "\">" + modelData[0] + "</font>"
                      + "<font color=\"" + root.dim + "\">: " + modelData[1] + "</font>"
                textFormat: Text.StyledText
                font.family: P.Tokens.fontMono
                font.pixelSize: root.fontSize
                elide: Text.ElideRight
                width: root.width > infoCol.x ? Math.min(implicitWidth, root.width - infoCol.x) : implicitWidth
            }
        }
        Item { width: 1; height: root.fontSize * 0.6 }
        Row {
            // The palette blocks fastfetch ends with, in Nightgrid's colours
            visible: infoCol.shown > 0.12 + root.info.length * 0.05
            spacing: 0
            Repeater {
                model: [P.Tokens.bg_0, P.Tokens.bg_2, P.Tokens.line, P.Tokens.text_1, P.Tokens.text_0, P.Tokens.secondary]
                Rectangle {
                    required property color modelData
                    width: root.fontSize * 1.8; height: root.fontSize * 1.1
                    color: modelData
                    border.width: modelData === P.Tokens.bg_0 ? 1 : 0
                    border.color: P.Tokens.line
                }
            }
            Rectangle {
                // the cursor
                width: root.fontSize * 0.7; height: root.fontSize * 1.1
                color: root.lit
                visible: Math.floor(root.time * 12 / root.cycle) % 2 === 0   // six blinks a cycle
                x: 4
            }
        }
    }
}
