// 03 NOW PLAYING: the track on record. The cover through the 1-bit dither so
// it reads as part of the print, the title in the serif, artist and album in
// small print, the track as a signal rule with the playhead as the red mark,
// and three chamfered buttons. Nothing playing: the cover space is hatched
// (the dossier's sign for empty) and the sentence says so.
import QtQuick
import org.photon.ui as P
import "Words.js" as W

Plate {
    id: face
    designWidth: 540
    designHeight: 228
    index: "03"
    title: qsTr("Now playing")
    tag: player
    live: playing && !empty

    property string player: ""         // "SPOTIFY"
    property string track: ""
    property string artist: ""
    property string album: ""
    property url art: ""
    property real position: 0          // ms
    property real length: 0            // ms
    property bool playing: false
    property bool canPrevious: true
    property bool canNext: true
    property bool canPlayPause: true
    property bool canSeek: false
    readonly property bool empty: track.length === 0

    signal previous()
    signal playPause()
    signal next()
    signal seek(real ms)
    signal raise()

    // cover
    Item {
        id: cover
        x: 20 * face.s; y: 48 * face.s
        width: 160 * face.s; height: width
        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: P.Tokens.hair }
        P.Hatch {
            anchors.fill: parent; anchors.margins: 1
            visible: face.empty || face.art.toString() === "" || dither.status === Image.Error
            pitch: Math.max(4, Math.round(6 * face.s))
            color: P.Tokens.line
        }
        P.DitherImage {
            id: dither
            anchors.fill: parent; anchors.margins: 6 * face.s
            visible: !face.empty
            source: face.art
            dotScale: Math.max(1, face.s)
            // on a light Look, ink the dark tones, so a photo stays a positive
            invert: (P.Tokens.paper.r + P.Tokens.paper.g + P.Tokens.paper.b) / 3 > 0.5
        }
        P.Ticks { anchors.margins: -4 * face.s; arm: Math.round(7 * face.s); color: P.Tokens.lineStrong }
    }

    Item {
        id: info
        x: 204 * face.s; y: 44 * face.s
        width: face.designWidth * face.s - x - 20 * face.s
        height: 164 * face.s

        Serif {
            id: title
            width: parent.width
            s: face.s; size: 38
            text: face.empty ? qsTr("Nothing playing.") : face.track
            italic: face.empty
            elide: Text.ElideRight
            MouseArea { anchors.fill: parent; enabled: !face.empty; cursorShape: Qt.PointingHandCursor; onClicked: face.raise() }
        }
        Label {
            y: 52 * face.s; width: parent.width
            s: face.s; size: 10
            color: P.Tokens.inkDim
            text: face.empty ? qsTr("Start a player and it shows here") : [face.artist, face.album].filter(x => x).join("  ·  ")
        }
        SeekLine {
            y: 80 * face.s; width: parent.width; height: 16 * face.s
            visible: !face.empty
            s: face.s
            progress: face.length > 0 ? face.position / face.length : 0
            seekable: face.canSeek && face.length > 0
            onSeek: f => face.seek(f * face.length)
        }
        Label {
            y: 104 * face.s
            visible: !face.empty
            s: face.s; size: 9; color: P.Tokens.inkFaint
            text: W.clock(face.position)
        }
        Label {
            anchors.right: parent.right; y: 104 * face.s
            visible: !face.empty
            s: face.s; size: 9; color: P.Tokens.inkFaint
            text: face.length > 0 ? W.clock(face.length) : "LIVE"
        }
        Row {
            anchors.bottom: parent.bottom
            spacing: 6 * face.s
            DeskButton { s: face.s; glyph: "previous"; enabled: !face.empty && face.canPrevious; onClicked: face.previous() }
            DeskButton { s: face.s; glyph: face.playing && !face.empty ? "pause" : "play"; primary: !face.empty; width: 56 * face.s
                         enabled: !face.empty && face.canPlayPause; onClicked: face.playPause() }
            DeskButton { s: face.s; glyph: "next"; enabled: !face.empty && face.canNext; onClicked: face.next() }
        }
        P.Barcode {
            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 2 * face.s
            visible: !face.empty && face.length > 0
            text: W.clock(face.length).replace(/:/g, "")
            barHeight: Math.round(14 * face.s)
            unit: face.s >= 1.5 ? 2 : 1
            caption: false
            color: P.Tokens.inkDim
        }
    }
}
