// 01 TIME: the clock as a printed figure. Serif hours and minutes, the date
// as a sentence in italics, the minute as a ruler of 60 ticks (the second is
// the red mark), the date in mono with its barcode. Red: the live dot and the
// current second, no more.
import QtQuick
import org.photon.ui as P
import "Words.js" as W

Plate {
    id: face
    designWidth: 460
    designHeight: 262
    index: "01"
    title: qsTr("Time") + (place ? " · " + place : "")
    tag: W.utcOffset(now)
    live: seconds

    property date now: new Date()
    property string place: ""          // a city, from the time zone
    property bool seconds: true
    property bool twelveHour: false
    property string otherLabel: ""     // a second time zone, "TOKYO"
    property string otherTime: ""      // "04:46"

    readonly property string hm: twelveHour ? Qt.formatTime(now, "h:mm") : Qt.formatTime(now, "HH:mm")

    Serif {
        id: big
        x: 15 * face.s; y: 30 * face.s
        s: face.s; size: 128
        text: face.hm
    }
    Label {
        visible: face.twelveHour
        anchors.left: big.right; anchors.leftMargin: 8 * face.s
        anchors.baseline: big.baseline
        s: face.s; size: 11
        text: Qt.formatTime(face.now, "AP")
    }
    Serif {
        x: 21 * face.s; y: 160 * face.s
        width: face.designWidth * face.s - 42 * face.s
        s: face.s; size: 22; italic: true
        text: W.sentence(face.now)
        elide: Text.ElideRight
    }
    SecondTicks {
        visible: face.seconds
        x: 21 * face.s; y: 198 * face.s
        width: face.designWidth * face.s - 42 * face.s
        height: Math.round(9 * face.s)
        s: face.s
        second: face.now.getSeconds()
    }
    Label {
        x: 21 * face.s; y: (face.seconds ? 224 : 214) * face.s
        s: face.s; size: 10
        color: P.Tokens.inkFaint
        text: [W.isoDate(face.now), "WK " + W.week(face.now),
               face.otherLabel ? face.otherLabel + " " + face.otherTime : "DAY " + W.dayOfYear(face.now)].join("  ·  ")
    }
    P.Barcode {
        anchors.right: parent.right; anchors.rightMargin: 21 * face.s
        y: (face.seconds ? 220 : 210) * face.s
        text: Qt.formatDate(face.now, "yyMMdd")
        barHeight: Math.round(16 * face.s)
        unit: face.s >= 1.5 ? 2 : 1
        caption: false
    }
}
