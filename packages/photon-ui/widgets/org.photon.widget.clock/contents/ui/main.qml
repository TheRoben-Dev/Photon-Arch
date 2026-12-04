/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-3.0-or-later
*/
// Photon Clock: org.photon.desk's ClockFace (figures) or DialFace (dial) on
// the desktop, fed by Plasma's time engine. A second time zone is shown in
// the small print when one is set.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.photon.desk as D

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var cfg: Plasmoid.configuration
    readonly property bool dial: cfg.face === "dial"
    readonly property string zone: cfg.otherZone

    P5Support.DataSource {
        id: time
        engine: "time"
        connectedSources: root.zone ? ["Local", root.zone] : ["Local"]
        interval: 1000
    }
    readonly property var local: time.data["Local"]
    readonly property date now: local && local.DateTime ? local.DateTime : new Date()
    readonly property string city: cfg.place || (local ? (local["Timezone City"] || "").replace(/_/g, " ") : "")
    // The engine's DateTime arrives as local time, so move it by the offset.
    readonly property string otherTime: {
        const o = root.zone ? time.data[root.zone] : null
        if (!o || !local) return ""
        const t = new Date(now.getTime() + (o.Offset - local.Offset) * 1000)
        return Qt.formatTime(t, cfg.twelveHour ? "h:mm AP" : "HH:mm")
    }
    readonly property string otherLabel: cfg.otherLabel || (zone ? zone.split("/").pop().replace(/_/g, " ") : "")

    toolTipMainText: Qt.formatDate(now, Qt.locale().dateFormat(Locale.LongFormat))
    toolTipSubText: otherTime ? otherLabel + " " + otherTime : ""

    D.LookWatch {}

    fullRepresentation: Item {
        Layout.preferredWidth: root.dial ? 300 : 460
        Layout.preferredHeight: root.dial ? 330 : 262
        Layout.minimumWidth: root.dial ? 180 : 260
        Layout.minimumHeight: root.dial ? 198 : 148

        Loader {
            anchors.fill: parent
            sourceComponent: root.dial ? dialFace : figureFace
        }
        Component {
            id: figureFace
            D.ClockFace {
                fill: root.cfg.plate
                now: root.now
                place: root.city
                seconds: root.cfg.seconds
                twelveHour: root.cfg.twelveHour
                otherLabel: root.otherTime ? root.otherLabel : ""
                otherTime: root.otherTime
            }
        }
        Component {
            id: dialFace
            D.DialFace {
                fill: root.cfg.plate
                now: root.now
                place: root.city
                seconds: root.cfg.seconds
                twelveHour: root.cfg.twelveHour
            }
        }
    }
}
