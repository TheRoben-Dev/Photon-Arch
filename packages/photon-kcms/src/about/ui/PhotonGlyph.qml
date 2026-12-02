// Photon's mark drawn small: the hexagon with the arrow inside (the same
// path as the icon theme's "photon" glyph).
import QtQuick
import QtQuick.Shapes
import org.photon.ui as P

Shape {
    id: root
    property real size: 20
    property color ring: P.Tokens.text_0
    property color arrow: P.Tokens.secondary
    width: size; height: size
    preferredRendererType: Shape.CurveRenderer
    readonly property real k: size / 64

    ShapePath {
        strokeColor: root.ring; strokeWidth: Math.max(1.2, 4 * root.k); fillColor: "transparent"
        joinStyle: ShapePath.MiterJoin
        startX: 32 * root.k; startY: 8 * root.k
        PathLine { x: 54 * root.k; y: 20 * root.k }
        PathLine { x: 54 * root.k; y: 44 * root.k }
        PathLine { x: 32 * root.k; y: 56 * root.k }
        PathLine { x: 10 * root.k; y: 44 * root.k }
        PathLine { x: 10 * root.k; y: 20 * root.k }
        PathLine { x: 32 * root.k; y: 8 * root.k }
    }
    ShapePath {
        strokeColor: root.arrow; strokeWidth: Math.max(1.2, 4 * root.k); fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        startX: 32 * root.k; startY: 42 * root.k
        PathLine { x: 32 * root.k; y: 22 * root.k }
        PathMove { x: 22 * root.k; y: 27 * root.k }
        PathLine { x: 32 * root.k; y: 22 * root.k }
        PathLine { x: 42 * root.k; y: 27 * root.k }
    }
}
