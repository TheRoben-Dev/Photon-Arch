// Registration marks: a "+" on each outer corner of the parent (or of the
// item it fills). Put it inside a frame: anchors.fill: parent.
import QtQuick

Item {
    id: root
    property int size: 15
    property color color: Tokens.text_2
    property bool topLeft: true
    property bool topRight: true
    property bool bottomLeft: true
    property bool bottomRight: true

    component Mark: Item {
        width: root.size; height: root.size
        Rectangle { x: Math.floor(root.size / 2); width: 1; height: root.size; color: root.color }
        Rectangle { y: Math.floor(root.size / 2); height: 1; width: root.size; color: root.color }
    }
    Mark { visible: root.topLeft; x: -width / 2; y: -height / 2 }
    Mark { visible: root.topRight; x: root.width - width / 2; y: -height / 2 }
    Mark { visible: root.bottomLeft; x: -width / 2; y: root.height - height / 2 }
    Mark { visible: root.bottomRight; x: root.width - width / 2; y: root.height - height / 2 }
}
