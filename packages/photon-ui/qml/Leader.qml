// A leader line from a label to the thing it describes: a short straight
// run, then a straight line to the target, a square at the start and a ring
// at the end. Coordinates are in the parent's space. `signal` draws it red.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real x1; property real y1
    property real x2; property real y2
    property real elbow: 28
    property bool signal: false
    readonly property real kx: x1 + (x2 > x1 ? elbow : -elbow)
    readonly property color tone: signal ? Tokens.signal : Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.38)
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
        strokeColor: root.tone
        strokeWidth: 1
        fillColor: "transparent"
        startX: root.x1; startY: root.y1
        PathLine { x: root.kx; y: root.y1 }
        PathLine { x: root.x2; y: root.y2 }
    }
    Rectangle { x: root.x1 - 2; y: root.y1 - 2; width: 4; height: 4; color: Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.8) }
    Rectangle {
        x: root.x2 - width / 2; y: root.y2 - height / 2
        width: root.signal ? 8 : 6; height: width; radius: width / 2
        color: root.signal ? Tokens.signal : Tokens.bg_0
        border.width: 1
        border.color: root.signal ? Tokens.signal : Qt.rgba(Tokens.text_0.r, Tokens.text_0.g, Tokens.text_0.b, 0.8)
    }
}
