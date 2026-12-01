// Remote access (D-23): SSH off by default; on, it is reachable from the
// home network only and nobody can log in as root. Backend: photon-ssh.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    property int rev: 0   // bumped after an install, to look again
    readonly property bool haveTool: rev >= 0 && runner.have("photon-ssh")
    readonly property var st: {
        const r = runner.results.ssh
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
    readonly property bool working: runner.busy.length > 0
    readonly property string me: runner.results.me && runner.results.me.ok ? runner.results.me.out.trim() : ""
    readonly property var addresses: {
        const r = runner.results.addr
        if (!r || !r.ok) return []
        return r.out.split(/\s+/).filter(a => a.length && a.indexOf(":") < 0)
    }
    property var pending: []
    function refresh() {
        runner.run("ssh", ["photon-ssh", "status"])
        runner.run("addr", ["hostname", "-I"])
        runner.run("me", ["id", "-un"])
    }
    function act(key, argv) { pending = pending.concat([key]); runner.run(key, argv) }
    onShownChanged: if (shown && haveTool) refresh()
    Connections {
        target: runner
        function onResultsChanged() {
            const left = step.pending.filter(k => runner.busy.indexOf(k) >= 0)
            if (left.length !== step.pending.length) { step.pending = left; step.refresh() }
        }
    }

    title: qsTr("Remote access")
    subtitle: qsTr("Log in to this computer from your laptop or phone with SSH, for example from Nightgrid. Off unless you switch it on; when on, only devices on your home network can reach it, and nobody can log in as root.")
    laterText: serverOn ? "" : qsTr("Keep it off")
    trailing: P.StatusPill { level: step.serverOn ? "info" : "off"; text: step.serverOn ? qsTr("On") : qsTr("Off") }

    Missing {
        visible: !step.haveTool
        pkg: "photon-settings"
        what: qsTr("Remote access settings (photon-ssh)")
        onInstalled: { step.rev++; if (step.haveTool) step.refresh() }
    }

    P.Panel {
        title: qsTr("SSH")
        visible: step.haveTool
        active: step.serverOn
        Layout.fillWidth: true
        P.SettingRow {
            label: qsTr("Allow remote login")
            hint: qsTr("Asks for your password to change it.")
            QQC2.Switch {
                checked: step.serverOn
                enabled: !step.working
                onToggled: step.act("sshtoggle", ["pkexec", "photon-ssh", checked ? "on" : "off"])
            }
        }
        P.SettingRow {
            visible: step.serverOn
            label: qsTr("Allow passwords")
            hint: step.passwordsOn ? qsTr("Your account password works over SSH. A key is safer: add one below, then turn this off.")
                                   : qsTr("Keys only: a device needs its key added below.")
            QQC2.Switch {
                checked: step.passwordsOn
                enabled: !step.working
                onToggled: step.act("sshpw", ["pkexec", "photon-ssh", "passwords", checked ? "on" : "off"])
            }
        }
        P.SettingRow {
            visible: step.serverOn && step.addresses.length > 0
            label: qsTr("Connect with")
            hint: step.addresses.map(a => "ssh " + (step.me || "you") + "@" + a).join("\n")
            P.PhotonButton {
                text: qsTr("Copy")
                onClicked: runner.copyText("ssh " + step.me + "@" + step.addresses[0])
            }
        }
        QQC2.Label {
            visible: !!runner.results.sshtoggle && !runner.results.sshtoggle.ok && !step.working
            text: runner.results.sshtoggle ? (runner.results.sshtoggle.err || qsTr("Nothing was changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    P.Panel {
        title: qsTr("Add a key")
        visible: step.haveTool && step.serverOn
        Layout.fillWidth: true
        QQC2.Label {
            text: qsTr("Paste a public key (it starts with ssh-ed25519 or ssh-rsa), or type github:NAME to add the keys of a GitHub account. Current: %1").arg(step.st.keys || qsTr("none"))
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
                text: qsTr("Add key")
                enabled: keyField.text.trim().length > 0 && !step.working
                onClicked: step.act("addkey", ["photon-ssh", "add-key", keyField.text.trim()])
            }
        }
        QQC2.Label {
            visible: !!runner.results.addkey
            text: runner.results.addkey ? (runner.results.addkey.ok ? runner.results.addkey.out.trim() : (runner.results.addkey.err || qsTr("That key was not added."))) : ""
            color: runner.results.addkey && runner.results.addkey.ok ? P.Tokens.ok : P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
