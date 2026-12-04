// A widget's button: a hairline chip with the dossier's one cut corner and a
// glyph drawn in lines (previous, play, pause, next, open), so it reads the
// same in every font. `primary`: a bone plate with dark ink.
import QtQuick
import QtQuick.Shapes
import org.photon.ui as P

Item {
    id: root
    property string glyph: "play"      // previous | play | pause | next | open
    property bool primary: false
    property real s: 1
    signal clicked()
    implicitWidth: 44 * s
    implicitHeight: 30 * s
    opacity: enabled ? 1 : 0.35

    readonly property color inkColor: primary ? P.Tokens.inkOnBone : P.Tokens.ink

    P.Chamfer {
        anchors.fill: parent
        cut: Math.round(7 * root.s)
        fillColor: root.primary ? (ma.pressed ? Qt.darker(P.Tokens.bone, 1.15) : P.Tokens.bone)
                                : (ma.pressed ? P.Tokens.tint16 : ma.containsMouse ? P.Tokens.tint10 : "transparent")
        strokeColor: root.primary ? P.Tokens.bone : P.Tokens.lineStrong
    }
    Shape {
        anchors.centerIn: parent
        width: 12 * root.s; height: 10 * root.s
        preferredRendererType: Shape.CurveRenderer
        // play: one triangle; pause: two bars; previous/next: bar + triangle
        ShapePath {
            fillColor: root.inkColor; strokeColor: "transparent"
            PathSvg {
                readonly property real w: 12 * root.s
                readonly property real h: 10 * root.s
                path: root.glyph === "play" ? `M ${w*0.2} 0 L ${w*0.95} ${h/2} L ${w*0.2} ${h} Z`
                    : root.glyph === "pause" ? `M ${w*0.18} 0 h ${w*0.22} v ${h} h ${-w*0.22} Z M ${w*0.6} 0 h ${w*0.22} v ${h} h ${-w*0.22} Z`
                    : root.glyph === "next" ? `M 0 0 L ${w*0.72} ${h/2} L 0 ${h} Z M ${w*0.8} 0 h ${w*0.16} v ${h} h ${-w*0.16} Z`
                    : root.glyph === "previous" ? `M ${w} 0 L ${w*0.28} ${h/2} L ${w} ${h} Z M ${w*0.04} 0 h ${w*0.16} v ${h} h ${-w*0.16} Z`
                    : `M ${w*0.1} ${h*0.45} h ${w*0.6} v ${-h*0.25} L ${w} ${h/2} L ${w*0.7} ${h*0.75} v ${-h*0.25} h ${-w*0.6} Z`
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
