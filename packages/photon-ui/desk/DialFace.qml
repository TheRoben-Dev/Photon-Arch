// 01 TIME, the dial: the same clock as a line circle for a square corner of
// the desktop. The figures sit in the middle in the serif, the day under them.
import QtQuick
import org.photon.ui as P
import "Words.js" as W

Plate {
    id: face
    designWidth: 300
    designHeight: 330
    index: "01"
    title: qsTr("Time")
    tag: place
    live: seconds

    property date now: new Date()
    property string place: ""
    property bool seconds: true
    property bool twelveHour: false

    DialRing {
        id: ring
        x: 30 * face.s; y: 44 * face.s
        width: 240 * face.s; height: width
        s: face.s
        now: face.now
        seconds: face.seconds
    }
    Serif {
        anchors.horizontalCenter: ring.horizontalCenter
        anchors.verticalCenter: ring.verticalCenter
        anchors.verticalCenterOffset: -6 * face.s
        s: face.s; size: 54
        text: face.twelveHour ? Qt.formatTime(face.now, "h:mm") : Qt.formatTime(face.now, "HH:mm")
    }
    Label {
        anchors.horizontalCenter: ring.horizontalCenter
        anchors.verticalCenter: ring.verticalCenter
        anchors.verticalCenterOffset: 28 * face.s
        s: face.s; size: 9
        color: P.Tokens.inkFaint
        text: Qt.formatDate(face.now, "ddd d MMM")
    }
    Serif {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 294 * face.s
        width: parent.width - 40 * face.s
        horizontalAlignment: Text.AlignHCenter
        s: face.s; size: 17; italic: true
        text: W.sentence(face.now)
        elide: Text.ElideRight
    }
}
