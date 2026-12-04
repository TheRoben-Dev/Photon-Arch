// photon-lockkeys' strip (see main.cpp): "Caps Lock · ON" for 1.5 s.
// Approved design: /mnt/project-files/theme-review/lock-keys (Roben, 2026-12-03).
import QtQuick
import QtQuick.Window
import org.photon.ui

Window {
    id: win
    // The strip plus room for its corner marks, which overhang it by 6 px.
    width: 264 + 16
    height: 52 + 16
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus

    property string key: "caps"
    property bool on: true
    readonly property int hold: typeof holdMs === "number" ? holdMs : 1500

    Connections {
        target: lockKeys
        function onChanged(key, on) {
            win.key = key
            win.on = on
            timer.restart()
            if (!win.visible || leave.running) {
                leave.stop()
                win.visible = true
                enter.restart()
            }
        }
    }

    Timer {
        id: timer
        interval: win.hold
        onTriggered: leave.start()
    }

    // Rises 6 px and fades in over 120 ms; fades out over 200 ms.
    ParallelAnimation {
        id: enter
        NumberAnimation { target: strip; property: "opacity"; from: 0; to: 1; duration: Tokens.durFast; easing.type: Easing.OutCubic }
        NumberAnimation { target: strip; property: "lift"; from: 6; to: 0; duration: Tokens.durFast; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: leave
        NumberAnimation { target: strip; property: "opacity"; to: 0; duration: Tokens.durSlow; easing.type: Easing.InCubic }
        ScriptAction { script: win.visible = false }
    }

    Item {
        id: strip
        property real lift: 0
        x: 8
        y: 8 + lift
        width: 264
        height: 52
        opacity: 0

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Tokens.bg_0.r, Tokens.bg_0.g, Tokens.bg_0.b, 0.94)
            border.width: 1
            border.color: Tokens.rule_2
        }
        Crosshairs {
            anchors.fill: parent
            size: 11
            color: Tokens.text_2
            topRight: false
            bottomLeft: false
        }

        // The key: square, one chamfered corner, the red mark only when on.
        Item {
            id: cap
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            readonly property color ink: win.on ? Tokens.text_0 : Tokens.text_2
            Canvas {
                anchors.fill: parent
                property color ink: cap.ink
                onInkChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"), w = width - 0.5, h = height - 0.5, c = 7
                    g.reset()
                    g.strokeStyle = ink
                    g.lineWidth = 1
                    g.beginPath()
                    g.moveTo(0.5, 0.5); g.lineTo(w, 0.5); g.lineTo(w, h); g.lineTo(c, h); g.lineTo(0.5, h - c + 0.5)
                    g.closePath()
                    g.stroke()
                }
            }
            Text {
                anchors.centerIn: parent
                text: win.key === "num" ? "1" : (win.on ? "A" : "a")
                color: cap.ink
                font.family: Tokens.fontMono
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            Rectangle {
                visible: win.on
                x: parent.width - 7
                y: 3
                width: 4
                height: 4
                color: Tokens.signal
            }
        }

        Column {
            x: cap.x + cap.width + 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Text {
                text: "LOCK KEY"
                color: Tokens.text_2
                font.family: Tokens.fontMono
                font.pixelSize: 9
                font.weight: Font.Medium
                font.letterSpacing: 9 * 0.18
            }
            Text {
                text: win.key === "num" ? "Num Lock" : "Caps Lock"
                color: win.on ? Tokens.text_0 : Tokens.text_1
                font.pixelSize: 14
                font.weight: Font.Medium
            }
        }

        // ON: a filled paper chip; OFF: an outlined one. Chamfer top right.
        Item {
            id: chip
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: label.implicitWidth + 20
            height: 22
            Canvas {
                anchors.fill: parent
                property bool filled: win.on
                property color fillC: Tokens.text_0
                property color lineC: Tokens.rule_2
                onFilledChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"), w = width, h = height, c = 6
                    g.reset()
                    g.beginPath()
                    if (filled) {
                        g.moveTo(0, 0); g.lineTo(w - c, 0); g.lineTo(w, c); g.lineTo(w, h); g.lineTo(0, h)
                        g.closePath()
                        g.fillStyle = fillC
                        g.fill()
                    } else {
                        g.moveTo(0.5, 0.5); g.lineTo(w - c, 0.5); g.lineTo(w - 0.5, c); g.lineTo(w - 0.5, h - 0.5); g.lineTo(0.5, h - 0.5)
                        g.closePath()
                        g.strokeStyle = lineC
                        g.lineWidth = 1
                        g.stroke()
                    }
                }
            }
            Text {
                id: label
                anchors.centerIn: parent
                text: win.on ? "ON" : "OFF"
                color: win.on ? Tokens.on_accent : Tokens.text_2
                font.family: Tokens.fontMono
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 2
            }
        }

        // The timer line along the bottom edge.
        Rectangle {
            id: line
            x: 0
            y: parent.height - 1
            height: 1
            color: Tokens.text_2
            width: 0
        }
        NumberAnimation {
            id: lineAnim
            target: line
            property: "width"
            from: strip.width
            to: 0
            duration: win.hold
        }
        Connections {
            target: timer
            function onRunningChanged() { if (timer.running) lineAnim.restart() }
        }
    }
}
