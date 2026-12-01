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

    function refresh() { kcm.run("status", ["photon-idle", "status", "--json"]) }
    Component.onCompleted: if (installed) refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) { if (key === "wol") page.refresh() }
    }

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

        QQC2.Label {
            visible: !!kcm.results.wol && !kcm.results.wol.ok && !page.working
            text: kcm.results.wol ? (kcm.results.wol.err || i18n("That was not changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
