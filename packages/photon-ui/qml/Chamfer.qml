// Nightgrid's chamfered shape: top-left and bottom-right corners cut.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property int cut: Tokens.chamfer
    property color fillColor: Tokens.bg_1
    property color strokeColor: Tokens.line
    property real strokeWidth: 1
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
        fillColor: root.fillColor
        strokeColor: root.strokeWidth > 0 ? root.strokeColor : "transparent"
        strokeWidth: root.strokeWidth
        joinStyle: ShapePath.MiterJoin
        startX: root.cut; startY: 0
        PathLine { x: root.width; y: 0 }
        PathLine { x: root.width; y: root.height - root.cut }
        PathLine { x: root.width - root.cut; y: root.height }
        PathLine { x: 0; y: root.height }
        PathLine { x: 0; y: root.cut }
        PathLine { x: root.cut; y: 0 }
    }
}
