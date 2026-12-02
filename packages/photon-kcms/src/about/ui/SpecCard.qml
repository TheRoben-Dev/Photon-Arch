// This computer as a collectible card: its name and power rating, the logo
// in the art window, four "moves" (processor, graphics, memory, storage),
// a stat line, a line of flavour text and the card number.
//
// Rarity follows how high-end the hardware is (photon-specs rates it):
//   common  plain card
//   holo    foil lines in the art window
//   prism   hex foil over the whole card, silver frame, red fringe
//   ultra   full-art: the logo fills the card, grid foil with glints,
//           a black-chrome frame with a light running round its edge
import QtQuick
import QtQuick.Effects
import org.photon.ui as P

Item {
    id: card
    width: 460
    height: 644

    property var specs: ({})
    property string tier: specs.rarity ? specs.rarity.tier : "common"
    property var moves: []           // [[tag, name, detail, value, unit], ...] x4
    property var stats: []           // [[label, value], ...] x3
    property string flavour: ""
    property string strip: ""
    property string form: "Computer"
    property string name: "photon"
    property int power: 0
    property string cardNo: "0000"
    property string footer: ""
    property var info: []
    property string header: ""
    property real time: 0            // drives the logo, the foil drift and the edge light
    property bool running: true
    property real pointer: -1        // 0..1 across the card while hovered, else -1

    readonly property bool holo: tier !== "common"
    readonly property bool prism: tier === "prism" || tier === "ultra"
    readonly property bool ultra: tier === "ultra"
    // Like the logo, every motion here repeats in exactly `cycle` seconds,
    // which is what makes the exported GIF loop seamlessly.
    readonly property real cycle: 8
    readonly property real w: 2 * Math.PI / cycle
    readonly property real light: pointer >= 0 ? pointer : 0.5 + 0.42 * Math.sin(time * w)
    readonly property string mark: ({ common: "●", holo: "◆", prism: "★", ultra: "★★" })[tier] || "●"
    readonly property string rarityName: ({ common: i18n("Common"), holo: i18n("Holo"), prism: i18n("Prism holo"), ultra: i18n("Ultra rare") })[tier] || ""

    // Clip everything to the card's chamfered outline
    P.Chamfer {
        id: outline
        anchors.fill: parent
        cut: 18
        fillColor: "white"
        strokeWidth: 0
        visible: false
        layer.enabled: true
    }

    Item {
        id: face
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: outline
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        // --- frame -----------------------------------------------------
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                // common and holo: graphite; prism: brushed silver; ultra: black chrome
                GradientStop { position: 0.0; color: card.ultra ? "#2A2E36" : card.prism ? "#D9DEE5" : card.holo ? "#2B313C" : "#1A1F28" }
                GradientStop { position: 0.35; color: card.ultra ? "#07080B" : card.prism ? "#6E7784" : card.holo ? "#161A22" : "#151921" }
                GradientStop { position: 0.6; color: card.ultra ? "#15181E" : card.prism ? "#C4CAD3" : card.holo ? "#232933" : "#171B23" }
                GradientStop { position: 1.0; color: card.ultra ? "#030304" : card.prism ? "#525A66" : card.holo ? "#12151B" : "#13171E" }
            }
        }
        Foil {
            // the frame catches the light too on prism and ultra
            anchors.fill: parent
            visible: card.prism
            pattern: "lines"
            pos: card.light
            strength: card.ultra ? 0.25 : 0.5
            sheen: 0.35
            fringe: true
        }

        // --- the card's face, inside the frame ---------------------------
        P.Chamfer {
            id: inner
            x: 9; y: 9
            width: parent.width - 18; height: parent.height - 18
            cut: 12
            fillColor: card.ultra ? P.Tokens.bg_0 : P.Tokens.bg_1
            strokeColor: card.prism ? Qt.rgba(1, 1, 1, 0.25) : card.holo ? Qt.rgba(1, 1, 1, 0.16) : P.Tokens.line
        }

        // Ultra rare: full art, the mark fills the whole face behind everything
        Item {
            anchors.fill: inner
            visible: card.ultra
            clip: true
            AsciiLogo {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -60
                showInfo: false
                fontSize: 22
                running: false
                time: card.time
                opacity: 0.16
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.1) }
                    GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.35) }
                    GradientStop { position: 0.62; color: Qt.rgba(0.027, 0.031, 0.043, 0.9) }
                    GradientStop { position: 1.0; color: Qt.rgba(0.027, 0.031, 0.043, 0.97) }
                }
            }
        }

        // --- header: form, name, power rating ---------------------------
        Text {
            id: formTag
            x: 26; y: 20
            text: card.form.toUpperCase()
            color: P.Tokens.text_1
            font.family: P.Tokens.fontMono
            font.pixelSize: 9
            font.letterSpacing: 1.5
        }
        Text {
            id: title
            x: 24; y: 30
            width: parent.width - 150
            text: card.name.toUpperCase()
            color: P.Tokens.text_0
            font.family: P.Tokens.fontDisplay
            font.weight: Font.Bold
            font.pixelSize: 30
            font.letterSpacing: 2
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 18
            elide: Text.ElideRight
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 26
            y: 26
            spacing: 6
            Text {
                anchors.baseline: pwr.baseline
                text: "PWR"
                color: P.Tokens.text_1
                font.family: P.Tokens.fontMono
                font.pixelSize: 10
                font.letterSpacing: 1
            }
            Text {
                id: pwr
                text: card.power
                color: P.Tokens.text_0
                font.family: P.Tokens.fontDisplay
                font.weight: Font.Bold
                font.pixelSize: 34
            }
            PhotonGlyph {
                anchors.verticalCenter: pwr.verticalCenter
                size: 22
                ring: card.prism ? "#E6EDF3" : P.Tokens.text_1
            }
        }

        // --- art window ---------------------------------------------------
        Item {
            id: art
            x: 22; y: 72
            width: parent.width - 44; height: 214
            Rectangle {
                anchors.fill: parent
                color: card.ultra ? Qt.rgba(0.027, 0.031, 0.043, 0.6) : P.Tokens.bg_0
                border.width: 1
                border.color: card.prism ? Qt.rgba(1, 1, 1, 0.3) : P.Tokens.line
            }
            Canvas {
                // Nightgrid's grid behind the logo
                anchors.fill: parent
                anchors.margins: 1
                visible: !card.ultra
                opacity: 0.45
                onPaint: {
                    const g = getContext("2d")
                    g.strokeStyle = String(P.Tokens.line)
                    g.lineWidth = 1
                    g.beginPath()
                    for (let x = 12; x < width; x += 24) { g.moveTo(x + 0.5, 0); g.lineTo(x + 0.5, height) }
                    for (let y = 12; y < height; y += 24) { g.moveTo(0, y + 0.5); g.lineTo(width, y + 0.5) }
                    g.stroke()
                }
            }
            AsciiLogo {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                fontSize: 8.6
                running: false
                time: card.time
                info: card.info
                header: card.header
            }
            Foil {
                anchors.fill: parent
                anchors.margins: 1
                visible: card.holo && !card.prism
                pattern: "lines"
                pos: card.light
                strength: 0.4
                sheen: 0.12
            }
            // corner ticks
            Rectangle { x: 0; y: 0; width: 14; height: 2; color: P.Tokens.secondary }
            Rectangle { x: 0; y: 0; width: 2; height: 14; color: P.Tokens.secondary }
        }

        // --- the strip under the art -------------------------------------
        Text {
            id: stripText
            anchors.horizontalCenter: parent.horizontalCenter
            y: art.y + art.height + 7
            width: art.width
            horizontalAlignment: Text.AlignHCenter
            text: card.strip
            color: P.Tokens.text_1
            font.family: P.Tokens.fontMono
            font.pixelSize: 10
            font.italic: true
            elide: Text.ElideRight
        }

        // --- moves -------------------------------------------------------
        Column {
            id: movesCol
            x: 22
            y: stripText.y + 24
            width: parent.width - 44
            Repeater {
                model: card.moves
                Item {
                    required property var modelData
                    required property int index
                    width: movesCol.width
                    height: 46
                    Rectangle {
                        width: parent.width; height: 1
                        color: card.prism ? Qt.rgba(1, 1, 1, 0.12) : P.Tokens.line
                        visible: index > 0
                    }
                    P.Chamfer {
                        id: tagBox
                        x: 0; anchors.verticalCenter: parent.verticalCenter
                        width: 34; height: 30
                        cut: 6
                        fillColor: P.Tokens.bg_2
                        strokeColor: card.prism ? Qt.rgba(1, 1, 1, 0.35) : P.Tokens.line
                        Text {
                            anchors.centerIn: parent
                            text: modelData[0] || ""
                            color: P.Tokens.text_0
                            font.family: P.Tokens.fontMono
                            font.pixelSize: 9
                            font.bold: true
                        }
                    }
                    Column {
                        x: 46
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 46 - valueText.width - 12
                        spacing: 1
                        Text {
                            width: parent.width
                            text: modelData[1]
                            color: P.Tokens.text_0
                            font.family: P.Tokens.fontDisplay
                            font.weight: Font.DemiBold
                            font.pixelSize: 17
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: modelData[2]
                            color: P.Tokens.text_1
                            font.family: P.Tokens.fontMono
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        id: valueText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[3] + "<font size=\"2\" color=\"" + P.Tokens.text_1 + "\"> " + modelData[4] + "</font>"
                        textFormat: Text.StyledText
                        color: P.Tokens.text_0
                        font.family: P.Tokens.fontDisplay
                        font.weight: Font.Bold
                        font.pixelSize: 26
                    }
                }
            }
        }

        // --- stat line (display, network, uptime) ------------------------
        Row {
            id: statRow
            x: 22
            y: movesCol.y + movesCol.height + 4
            width: parent.width - 44
            Repeater {
                model: card.stats
                Item {
                    required property var modelData
                    required property int index
                    width: statRow.width / 3
                    height: 36
                    Rectangle { width: parent.width - 6; height: 1; color: card.prism ? Qt.rgba(1, 1, 1, 0.2) : P.Tokens.line }
                    Text {
                        y: 7
                        text: modelData[0] || ""
                        color: P.Tokens.text_1
                        font.family: P.Tokens.fontMono
                        font.pixelSize: 9
                        font.letterSpacing: 1.2
                    }
                    Text {
                        y: 19
                        width: parent.width - 8
                        text: modelData[1]
                        color: P.Tokens.text_0
                        font.family: P.Tokens.fontMono
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // --- flavour text ---------------------------------------------------
        Text {
            x: 26
            y: statRow.y + 44
            width: parent.width - 52
            text: card.flavour
            color: P.Tokens.text_1
            font.family: P.Tokens.fontDisplay
            font.pixelSize: 13
            font.italic: true
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
        }

        // --- footer: set line, card number, rarity mark -------------------
        Text {
            x: 26
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            text: card.footer
            color: P.Tokens.text_1
            font.family: P.Tokens.fontMono
            font.pixelSize: 9
            font.letterSpacing: 1
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 26
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 19
            spacing: 8
            Text {
                text: "No. " + card.cardNo
                color: P.Tokens.text_1
                font.family: P.Tokens.fontMono
                font.pixelSize: 9
                font.letterSpacing: 1
            }
            Text {
                text: card.mark
                color: card.ultra || card.prism ? P.Tokens.secondary : P.Tokens.text_0
                font.pixelSize: 9
            }
        }

        // --- foil over the whole face (prism, ultra) -------------------------
        Foil {
            anchors.fill: inner
            visible: card.prism
            pattern: card.ultra ? "grid" : "hex"
            pos: card.light
            strength: card.ultra ? 0.4 : 0.2
            sheen: card.ultra ? 0.12 : 0.08
            fringe: true
        }

        // Ultra rare: glints that twinkle on their own
        Repeater {
            model: card.ultra ? 12 : 0
            Item {
                required property int index
                readonly property real phase: index * 2.39
                x: 30 + ((index * 137) % 400)
                y: 30 + ((index * 241) % 580)
                opacity: Math.max(0, Math.sin(card.time * 2 * card.w + phase)) ** 6
                Rectangle { x: -5; y: -0.5; width: 10; height: 1; color: "white" }
                Rectangle { x: -0.5; y: -5; width: 1; height: 10; color: "white" }
                Rectangle { x: -1; y: -1; width: 2; height: 2; color: "white" }
            }
        }
    }

    // Ultra rare: a light running round the card's edge, red head, white tail
    Canvas {
        id: edge
        anchors.fill: parent
        visible: card.ultra
        property real progress: (card.time / card.cycle) % 1
        onProgressChanged: if (visible) requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            const c = 18, w = width - 1, h = height - 1
            const pts = [[c, 0.5], [w, 0.5], [w, h - c], [w - c, h], [0.5, h], [0.5, c], [c, 0.5]]
            let len = 0
            const segs = []
            for (let i = 1; i < pts.length; i++) {
                const l = Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])
                segs.push([pts[i - 1], pts[i], len, l]); len += l
            }
            const at = d => {
                d = ((d % len) + len) % len
                for (const s of segs) if (d <= s[2] + s[3]) {
                    const k = (d - s[2]) / s[3]
                    return [s[0][0] + (s[1][0] - s[0][0]) * k, s[0][1] + (s[1][1] - s[0][1]) * k]
                }
                return pts[0]
            }
            const head = progress * len, tail = 220
            g.lineWidth = 2
            for (let i = 0; i < 44; i++) {
                const a = at(head - tail * i / 44), b = at(head - tail * (i + 1) / 44)
                const k = 1 - i / 44
                g.strokeStyle = i < 3 ? "rgba(255,42,109,1)" : "rgba(230,237,243," + (k * k * 0.9) + ")"
                g.beginPath(); g.moveTo(a[0], a[1]); g.lineTo(b[0], b[1]); g.stroke()
            }
        }
    }
    // The outline itself, and the red tick where the top edge starts
    P.Chamfer {
        anchors.fill: parent
        cut: 18
        fillColor: "transparent"
        strokeColor: card.prism ? Qt.rgba(1, 1, 1, 0.5) : P.Tokens.line
    }
    Rectangle { x: 18; y: 0; width: 30; height: 2; color: P.Tokens.secondary }
}
