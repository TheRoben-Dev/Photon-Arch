// Photon's lock plate, in the dossier style adapted from Ryoku (photon-meridian,
// GPL-3.0-or-later): the time set huge in serif, the date written out, the
// photon field on the right with one red leader to where the light lands,
// registration marks, a marginalia spine and the machine's barcode.
// Plain QML on org.photon.ui, so the preview harness can load it on its own.
import QtQuick
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.paper

    property string userName: ""
    property string login: ""
    property string host: ""

    readonly property date lockedAt: new Date()
    property date now: new Date()
    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // a scale that keeps the plate's proportions from 1280 px to 4K
    readonly property real u: Math.max(0.6, Math.min(width / 1920, height / 1080))
    readonly property real m: 156 * u

    readonly property var ordinals: ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth",
        "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth", "eighteenth", "nineteenth",
        "twentieth", "twenty-first", "twenty-second", "twenty-third", "twenty-fourth", "twenty-fifth", "twenty-sixth",
        "twenty-seventh", "twenty-eighth", "twenty-ninth", "thirtieth", "thirty-first"]
    function longDate(d) {
        if (Qt.locale().name.indexOf("en") !== 0 && Qt.locale().name !== "C") return Qt.formatDate(d, "dddd d MMMM")
        return Qt.formatDate(d, "dddd") + ", the " + ordinals[d.getDate() - 1] + " of " + Qt.formatDate(d, "MMMM")
    }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
        return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7)
    }
    function pad(n) { return (n < 10 ? "0" : "") + n }
    readonly property int lockedFor: Math.max(0, Math.floor((now - lockedAt) / 1000))

    // ── the field ───────────────────────────────────────────────────────────
    P.PhotonField {
        id: field
        anchors.fill: parent
        radius: root.height * 0.25
        cx: root.width * 0.785
        cy: root.height * 0.47
        dotStep: Math.max(5, Math.round(7 * root.u))
        running: root.visible
    }
    // where the light lands, and the one red leader to it
    readonly property point hit: Qt.point(field.cx - Math.cos(field.beam) * field.radius,
                                          field.cy - Math.sin(field.beam) * field.radius)
    P.Leader {
        x1: callout.x + callout.width + 12 * root.u
        y1: callout.y + 7 * root.u
        x2: root.hit.x
        y2: root.hit.y
        elbow: 30 * root.u
        signal: true
    }
    Column {
        id: callout
        x: root.hit.x - 330 * root.u
        y: root.hit.y - 108 * root.u
        spacing: 6 * root.u
        Text {
            anchors.right: parent.right
            text: qsTr("ORBIT %1 S").arg(Math.round(P.Tokens.planetLoop / 1000))
            color: P.Tokens.inkFaint
            font.family: P.Tokens.mono
            font.pixelSize: 10 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
        Text {
            anchors.right: parent.right
            text: qsTr("LIGHT SOURCE %1°").arg(Math.round(field.beam * 180 / Math.PI))
            color: P.Tokens.inkDim
            font.family: P.Tokens.mono
            font.pixelSize: 10 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
    }

    // ── registration marks and the spine ────────────────────────────────────
    P.Crosshairs {
        anchors.fill: parent
        anchors.margins: 64 * root.u
        size: 15 * root.u
        color: P.Tokens.inkFaint
    }
    Text {
        x: 96 * root.u - width / 2
        y: root.height * 0.42 - height / 2
        rotation: -90
        text: ("SESSION LOCKED · PHOTON ORCHESTRATOR · " + root.host).toUpperCase()
        color: P.Tokens.inkFaint
        font.family: P.Tokens.mono
        font.pixelSize: 9 * root.u
        font.letterSpacing: 4 * root.u
    }

    // ── the time ────────────────────────────────────────────────────────────
    Row {
        x: root.m
        y: 128 * root.u
        spacing: 14 * root.u
        P.LiveDot { anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: "00"
            color: P.Tokens.inkDim
            font.family: P.Tokens.mono
            font.pixelSize: 11 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
        Text {
            text: qsTr("LOCKED · %1").arg(Qt.formatTime(root.lockedAt, "HH:mm"))
            color: P.Tokens.inkMuted
            font.family: P.Tokens.mono
            font.pixelSize: 11 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
    }
    Text {
        id: clock
        x: root.m - 8 * root.u
        y: 160 * root.u
        text: Qt.formatTime(root.now, "HH:mm")
        color: P.Tokens.ink
        font.family: P.Tokens.display
        font.pixelSize: 300 * root.u
        font.features: ({ "lnum": 1 })
    }
    Text {
        id: dateLine
        x: root.m
        y: clock.y + clock.height - 30 * root.u
        text: root.longDate(root.now)
        color: P.Tokens.ink
        font.family: P.Tokens.display
        font.italic: true
        font.pixelSize: 42 * root.u
    }
    Text {
        x: root.m
        y: dateLine.y + dateLine.height + 16 * root.u
        text: (Qt.formatDate(root.now, "yyyy-MM-dd") + " · WK " + root.isoWeek(root.now)
               + (root.userName ? " · " + root.userName : "")).toUpperCase()
        color: P.Tokens.inkFaint
        font.family: P.Tokens.mono
        font.pixelSize: 11 * root.u
        font.letterSpacing: P.Tokens.trackMark
    }

    // ── top right: who is here ──────────────────────────────────────────────
    Text {
        anchors.right: parent.right
        anchors.rightMargin: root.m
        y: 124 * root.u
        text: (root.login + (root.host ? "@" + root.host : "")).toUpperCase()
        color: P.Tokens.inkMuted
        font.family: P.Tokens.mono
        font.pixelSize: 10 * root.u
        font.letterSpacing: P.Tokens.trackMark
    }

    // ── the foot: the machine's mark, the time held ─────────────────────────
    Column {
        x: root.m
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72 * root.u
        spacing: 6 * root.u
        P.Barcode {
            text: (root.host || "PHOTON").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 10) + "-LOCK"
            barHeight: Math.round(30 * root.u)
            unit: root.u > 1.4 ? 2 : 1
            caption: false
        }
        Text {
            text: ((root.host || "photon") + " · lock-0x" + (root.lockedAt.getTime() / 60000 % 65536 | 0).toString(16)).toUpperCase()
            color: P.Tokens.inkFaint
            font.family: P.Tokens.mono
            font.pixelSize: 10 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
    }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: root.m
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72 * root.u
        spacing: 8 * root.u
        Text {
            anchors.right: parent.right
            text: qsTr("HELD FOR %1:%2:%3").arg(root.pad(Math.floor(root.lockedFor / 3600)))
                      .arg(root.pad(Math.floor(root.lockedFor % 3600 / 60))).arg(root.pad(root.lockedFor % 60))
            color: P.Tokens.inkMuted
            font.family: P.Tokens.mono
            font.pixelSize: 10 * root.u
            font.letterSpacing: P.Tokens.trackMark
        }
        P.Wave {
            anchors.right: parent.right
            width: 170 * root.u
            height: 12 * root.u
        }
    }
}
