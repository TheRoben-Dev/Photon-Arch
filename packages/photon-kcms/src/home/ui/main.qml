// Home network (D-08): which network this computer is on counts as home.
// Only on a home network are AirPlay and remote login (SSH) reachable.
// Backend: photon-airplay home on|off (firewalld zone of the connection).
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
    readonly property var nets: st ? st.networks : []
    readonly property bool allHome: nets.length > 0 && nets.every(n => n.home)
    readonly property bool installed: kcm.have("photon-airplay")
    readonly property bool working: kcm.busy.length > 0
    readonly property bool sshOn: !!kcm.results.ssh && kcm.results.ssh.ok && /server:\s+active/.test(kcm.results.ssh.out)

    function refresh() {
        kcm.run("status", ["photon-airplay", "status", "--json"])
        kcm.run("ssh", ["photon-ssh", "status"])
    }
    Component.onCompleted: if (installed) refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) { if (key === "home") page.refresh() }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Home network")
            subtitle: i18n("On your home network, your phone and other computers can reach this one: AirPlay, and remote login when it is on. On any other network, such as a café or a hotel, both stay closed.")
            trailing: P.StatusPill {
                visible: !!page.st
                level: page.allHome ? "ok" : "off"
                text: page.nets.length === 0 ? i18n("Not connected") : page.allHome ? i18n("At home") : i18n("Away")
            }
        }

        QQC2.Label {
            visible: !page.installed
            text: i18n("The home network setting comes with AirPlay (photon-airplay), which is not installed.")
            color: P.Tokens.warn
        }

        P.Panel {
            title: i18n("Connected now")
            visible: page.installed
            active: page.allHome
            QQC2.Label {
                visible: !!page.st && page.nets.length === 0
                text: i18n("Not connected to a network.")
                color: P.Tokens.text_1
            }
            Repeater {
                model: page.nets
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: modelData.home ? i18n("Home: AirPlay is open here%1.", page.sshOn ? i18n(", and so is remote login") : "")
                                         : i18n("Not home: AirPlay and remote login are closed here.")
                    P.StatusPill { level: modelData.home ? "ok" : "off"; text: modelData.home ? i18n("Home") : i18n("Other") }
                }
            }
            P.SettingRow {
                visible: page.nets.length > 0
                label: i18n("This is my home network")
                hint: i18n("Applies to the networks connected now, and is remembered for each of them.")
                QQC2.Switch {
                    checked: page.allHome
                    enabled: !page.working
                    onToggled: kcm.run("home", ["photon-airplay", "home", checked ? "on" : "off"])
                }
            }
            QQC2.Label {
                visible: !!kcm.results.home && !kcm.results.home.ok && !page.working
                text: kcm.results.home ? (kcm.results.home.err || i18n("That was not changed.")) : ""
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Connections")
            P.SettingRow {
                label: i18n("Wi-Fi and wired connections")
                hint: i18n("Join a network, passwords, VPN and addresses.")
                P.PhotonButton {
                    text: i18n("Open")
                    onClicked: kcm.start(["photon-control-center", "kcm_networkmanagement"])
                }
            }
            P.SettingRow {
                label: i18n("Tailscale")
                hint: i18n("Reach this computer from your own devices anywhere, over your private network.")
                P.PhotonButton {
                    text: i18n("Open")
                    onClicked: kcm.start(["photon-control-center", "kcm_photon_tailscale"])
                }
            }
            P.SettingRow {
                label: i18n("Remote access")
                hint: page.sshOn ? i18n("Remote login is on.") : i18n("Remote login is off.")
                P.PhotonButton {
                    text: i18n("Open")
                    onClicked: kcm.start(["photon-control-center", "kcm_photon_remote"])
                }
            }
        }
    }
}
