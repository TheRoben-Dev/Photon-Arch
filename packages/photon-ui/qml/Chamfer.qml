// Photon's panel shape (dossier style): square, with one cut corner at the
// bottom right. `both` brings back Nightgrid's second cut at the top left.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property int cut: Tokens.chamfer
    property bool both: false
    property color fillColor: Tokens.bg_1
    property color strokeColor: Tokens.rule_2
    property real strokeWidth: 1
    readonly property int tl: both ? cut : 0
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
        fillColor: root.fillColor
        strokeColor: root.strokeWidth > 0 ? root.strokeColor : "transparent"
        strokeWidth: root.strokeWidth
        joinStyle: ShapePath.MiterJoin
        startX: root.tl; startY: 0.5
        PathLine { x: root.width - 0.5; y: 0.5 }
        PathLine { x: root.width - 0.5; y: root.height - root.cut }
        PathLine { x: root.width - root.cut; y: root.height - 0.5 }
        PathLine { x: 0.5; y: root.height - 0.5 }
        PathLine { x: 0.5; y: root.tl }
        PathLine { x: root.tl; y: 0.5 }
    }
}
