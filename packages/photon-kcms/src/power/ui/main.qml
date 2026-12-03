// Power: Idle Node (D-34), Wake-on-LAN and sleep. Backend: photon-idle
// (it asks for rights itself through polkit).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function json(key) {
        const r = kcm.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var st: json("status")
    readonly property bool installed: kcm.have("photon-idle")
    readonly property bool working: kcm.busy.length > 0
    readonly property var ifaces: st && st.wol ? st.wol.interfaces : []

    readonly property var au: json("auto")
    readonly property var why: au && au.state ? au.state : null

    function refresh() { kcm.run("status", ["photon-idle", "status", "--json"]); refreshAuto() }
    function refreshAuto() { kcm.run("auto", ["photon-idle", "auto", "--json"]) }
    function setAuto(k, v) { kcm.run("autoset", ["photon-idle", "auto", "set", k, String(v)]) }
    function onOff(b) { return b ? "on" : "off" }
    // What holds it back, as the user reads it.
    function reason(n) {
        return ({ packages: i18n("a package update"), inhibitor: i18n("a program that asked to stay awake"),
                  audio: i18n("sound playing"), game: i18n("a game running"), network: i18n("a download or upload"),
                  busy: i18n("the processor or a drive is busy"), ssh: i18n("an SSH login") })[n] || n
    }
    function minutes(s) { return Math.max(0, Math.round(s / 60)) }
    readonly property string waitText: {
        if (!au || !au.enabled) return ""
        if (!why) return i18n("Watching.")
        if (why.idle_node) return i18n("Idle Node is on.")
        if (why.in_schedule === false) return i18n("Waiting for the time window.")
        if (why.blocked_by && why.blocked_by.length)
            return i18n("Held back by %1.", why.blocked_by.map(reason).join(", "))
        return i18n("Not used for %1 of %2 minutes.", minutes(why.idle_seconds), minutes(why.needed_seconds))
    }

    Component.onCompleted: if (installed) refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "wol") page.refresh()
            if (key === "autoset" || key === "autoonoff") page.refreshAuto()
        }
    }
    // Reading needs no password, so the line below can stay current.
    Timer { interval: 15000; repeat: true; running: page.installed && !!page.au && page.au.enabled; onTriggered: page.refreshAuto() }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Idle Node")
            subtitle: i18n("Keep this computer reachable while it rests: a low-power standby that wakes on a key press, and waking it from another device over the network.")
            trailing: P.StatusPill {
                visible: !!page.st
                level: "info"
                text: page.st ? i18n("Profile: %1", page.st.profile) : ""
            }
        }

        QQC2.Label {
            visible: !page.installed
            text: i18n("Idle Node is not installed (photon-idle).")
            color: P.Tokens.warn
        }

        P.Panel {
            title: i18n("Wake-on-LAN")
            visible: page.installed
            active: !!page.st && page.st.wol.setting === "on"
            P.SettingRow {
                label: i18n("Wake from the network")
                hint: i18n("Another device (Nightgrid, a phone app, your router) can wake this computer from sleep with a magic packet to the address below.")
                QQC2.Switch {
                    checked: !!page.st && page.st.wol.setting === "on"
                    enabled: !page.working && !!page.st
                    onToggled: kcm.run("wol", ["photon-idle", "wol", checked ? "on" : "off"])
                }
            }
            Repeater {
                model: page.ifaces
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.name + "  ·  " + modelData.mac
                    hint: modelData.wakeup === "enabled" ? i18n("Wakes this computer.") : modelData.wakeup === "disabled" ? i18n("Does not wake this computer yet.") : i18n("Unknown whether this card can wake the computer.")
                    P.StatusPill {
                        level: modelData.wakeup === "enabled" ? "ok" : "off"
                        text: modelData.wakeup
                    }
                    P.PhotonButton {
                        text: i18n("Copy address")
                        onClicked: kcm.copyText(modelData.mac)
                    }
                }
            }
        }

        P.Panel {
            title: i18n("Rest")
            visible: page.installed
            P.SettingRow {
                label: i18n("Enter Idle Node now")
                hint: i18n("Screens off, the session paused, power use down, network still up. Any key or mouse movement brings everything back.")
                P.PhotonButton {
                    primary: true
                    text: i18n("Enter")
                    enabled: !page.working
                    onClicked: kcm.start(["photon-idle", "on"])
                }
            }
            P.SettingRow {
                label: i18n("Sleep now")
                hint: i18n("Full sleep. With Wake-on-LAN on, the network can wake it.")
                P.PhotonButton {
                    text: i18n("Sleep")
                    enabled: !page.working
                    onClicked: kcm.start(["photon-idle", "sleep"])
                }
            }
            QQC2.Label {
                text: i18n("From another computer: \"sudo photon-idle on\" over SSH enters Idle Node, \"sudo photon-idle off\" leaves it.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }


        P.Panel {
            title: i18n("By itself")
            visible: page.installed && !!page.au
            active: !!page.au && page.au.enabled
            P.SettingRow {
                label: i18n("Enter Idle Node by itself")
                hint: page.waitText || i18n("When the computer has not been used for a while and nothing would be interrupted.")
                QQC2.Switch {
                    checked: !!page.au && page.au.enabled
                    enabled: !page.working
                    onToggled: kcm.run("autoonoff", ["photon-idle", "auto", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                visible: !!page.au && page.au.enabled
                label: i18n("After this many minutes unused")
                QQC2.SpinBox {
                    from: 1; to: 1440; editable: true
                    value: page.au ? page.au.minutes : 30
                    enabled: !page.working
                    onValueModified: page.setAuto("minutes", value)
                }
            }
            Repeater {
                model: [
                    { key: "audio", label: i18n("Not while sound is playing"), hint: i18n("Films, music and calls.") },
                    { key: "games", label: i18n("Not while a game is running"), hint: i18n("Started by Steam, or anything under Wine.") },
                    { key: "network", label: i18n("Not during a download or upload"), hint: "" },
                    { key: "busy", label: i18n("Not while the processor or a drive is busy"), hint: i18n("Builds, encodes, file copies.") },
                    { key: "ssh", label: i18n("Not while someone is logged in over SSH"), hint: i18n("Off: SSH logins keep running in Idle Node.") }
                ]
                delegate: P.SettingRow {
                    required property var modelData
                    visible: !!page.au && page.au.enabled
                    label: modelData.label
                    hint: modelData.key === "network" && page.au ? i18n("Above %1 kB/s.", page.au.network_kbps) : modelData.hint
                    QQC2.Switch {
                        checked: !!page.au && !!page.au[modelData.key]
                        enabled: !page.working
                        onToggled: page.setAuto(modelData.key, page.onOff(checked))
                    }
                }
            }
            P.SettingRow {
                visible: !!page.au && page.au.enabled
                label: i18n("Only between certain hours")
                hint: page.au && page.au.schedule ? i18n("From %1 to %2.", page.au.from, page.au.to) : ""
                QQC2.Switch {
                    checked: !!page.au && page.au.schedule
                    enabled: !page.working
                    onToggled: page.setAuto("schedule", page.onOff(checked))
                }
            }
            P.SettingRow {
                visible: !!page.au && page.au.enabled && page.au.schedule
                label: i18n("Hours")
                QQC2.TextField {
                    text: page.au ? page.au.from : ""
                    inputMask: "99:99"
                    implicitWidth: 80
                    onEditingFinished: if (page.au && text !== page.au.from) page.setAuto("from", text)
                }
                QQC2.Label { text: i18n("to"); color: P.Tokens.text_1 }
                QQC2.TextField {
                    text: page.au ? page.au.to : ""
                    inputMask: "99:99"
                    implicitWidth: 80
                    onEditingFinished: if (page.au && text !== page.au.to) page.setAuto("to", text)
                }
            }
        }

        QQC2.Label {
            visible: !!kcm.results.autoset && !kcm.results.autoset.ok && !page.working
            text: kcm.results.autoset ? (kcm.results.autoset.err || i18n("That was not changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        QQC2.Label {
            visible: !!kcm.results.wol && !kcm.results.wol.ok && !page.working
            text: kcm.results.wol ? (kcm.results.wol.err || i18n("That was not changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
