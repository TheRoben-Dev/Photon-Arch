// Remote access (D-23): OpenSSH, off until switched on, home network only.
// Backend: photon-ssh (on/off/passwords need root: run through pkexec).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    // photon-ssh status prints "key:   value" lines.
    readonly property var st: {
        const r = kcm.results.status
        const o = {}
        if (!r || !r.ok) return o
        for (const line of r.out.split("\n")) {
            const m = line.match(/^([a-z ]+):\s+(.*)$/)
            if (m) o[m[1].trim()] = m[2].trim()
        }
        return o
    }
    readonly property bool serverOn: (st.server || "").startsWith("active")
    readonly property bool passwordsOn: st.passwords === "on"
    readonly property string keysLine: st.keys || ""
    readonly property bool working: kcm.busy.length > 0
    readonly property var addresses: {
        const r = kcm.results.addr
        if (!r || !r.ok) return []
        return r.out.split(/\s+/).filter(a => a.length && a.indexOf(":") < 0)
    }

    function refresh() {
        kcm.run("status", ["photon-ssh", "status"])
        kcm.run("addr", ["hostname", "-I"])
        kcm.run("host", ["hostname"])
        kcm.run("me", ["id", "-un"])
    }
    Component.onCompleted: refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "toggle" || key === "passwords" || key === "addkey") page.refresh()
        }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Remote access")
            subtitle: i18n("Log in to this computer from your laptop or phone with SSH. Only devices on your home network can reach it, and nobody can log in as root.")
            trailing: P.StatusPill {
                level: page.serverOn ? "info" : "off"
                text: page.serverOn ? i18n("On") : i18n("Off")
            }
        }

        P.Panel {
            title: i18n("SSH server")
            active: page.serverOn
            P.SettingRow {
                label: i18n("Allow remote login")
                hint: page.serverOn ? i18n("Reachable from the home network only. Turning it off disconnects everyone.")
                                    : i18n("Off: nothing listens for SSH on this computer.")
                QQC2.Switch {
                    checked: page.serverOn
                    enabled: !page.working
                    onToggled: kcm.run("toggle", ["pkexec", "photon-ssh", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                label: i18n("Allow passwords")
                hint: page.passwordsOn ? i18n("Your account password works over SSH. Keys are safer: add one below, then turn this off.")
                                       : i18n("Keys only: a device needs a key added below.")
                QQC2.Switch {
                    checked: page.passwordsOn
                    enabled: !page.working
                    onToggled: kcm.run("passwords", ["pkexec", "photon-ssh", "passwords", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                visible: page.serverOn
                label: i18n("Connect with")
                hint: page.addresses.length ? page.addresses.map(a => "ssh " + ((kcm.results.me && kcm.results.me.out.trim()) || "you") + "@" + a).join("\n") : i18n("No network address yet.")
                P.PhotonButton {
                    visible: page.addresses.length > 0
                    text: i18n("Copy")
                    onClicked: kcm.copyText("ssh " + kcm.results.me.out.trim() + "@" + page.addresses[0])
                }
            }
            QQC2.Label {
                visible: !!kcm.results.toggle && !kcm.results.toggle.ok && !page.working
                text: kcm.results.toggle ? (kcm.results.toggle.err || i18n("Nothing was changed.")) : ""
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Keys")
            P.SettingRow {
                label: i18n("Keys for your account")
                hint: page.keysLine.length ? page.keysLine : i18n("None yet.")
            }
            QQC2.Label {
                text: i18n("Paste a public key (it starts with ssh-ed25519 or ssh-rsa), or type github:NAME to add the keys of a GitHub account.")
                color: P.Tokens.text_1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                QQC2.TextField {
                    id: keyField
                    Layout.fillWidth: true
                    placeholderText: "ssh-ed25519 AAAA…   or   github:octocat"
                    font.family: P.Tokens.fontMono
                }
                P.PhotonButton {
                    primary: true
                    text: i18n("Add key")
                    enabled: keyField.text.trim().length > 0 && !page.working
                    onClicked: kcm.run("addkey", ["photon-ssh", "add-key", keyField.text.trim()])
                }
            }
            QQC2.Label {
                visible: !!kcm.results.addkey
                text: kcm.results.addkey ? (kcm.results.addkey.ok ? kcm.results.addkey.out.trim() : (kcm.results.addkey.err || i18n("That key was not added."))) : ""
                color: kcm.results.addkey && kcm.results.addkey.ok ? P.Tokens.ok : P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
