// The red "live" dot. Blinks in two steps (no fading) while visible.
import QtQuick

Rectangle {
    id: root
    property bool blinking: true
    implicitWidth: 6; implicitHeight: 6
    width: implicitWidth; height: implicitHeight
    radius: width / 2
    color: Tokens.signal
    Timer {
        interval: Tokens.blinkPeriod / 2
        repeat: true
        running: root.blinking && root.visible
        onTriggered: root.opacity = root.opacity > 0.5 ? 0.25 : 1
        onRunningChanged: if (!running) root.opacity = 1
    }
}
