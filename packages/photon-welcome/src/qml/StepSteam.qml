// Steam sign-in (D-27): in Steam's own window, pointing to its QR code.
// Photon never sees the password or a Steam Guard code; it only reads which
// account Steam marks as signed in (loginusers.vdf) to show a tick.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    readonly property bool haveSteam: runner.have("steam")
    property string account: ""
    property bool opened: false

    // The account Steam marks as most recent, or the first one listed.
    function readAccount() {
        const text = runner.readFile(runner.home + "/.local/share/Steam/config/loginusers.vdf")
        const users = []
        const re = /"(\d+)"\s*\{([^}]*)\}/g
        let m
        while ((m = re.exec(text)) !== null) {
            const body = m[2]
            const name = (body.match(/"PersonaName"\s+"([^"]*)"/) || body.match(/"AccountName"\s+"([^"]*)"/) || [])[1] || ""
            const recent = /"MostRecent"\s+"1"/.test(body)
            if (name) users.push({ name: name, recent: recent })
        }
        const pick = users.find(u => u.recent) || users[0]
        account = pick ? pick.name : ""
    }
    Component.onCompleted: readAccount()
    Timer { interval: 2000; repeat: true; running: step.shown && step.opened && !step.account; onTriggered: step.readAccount() }

    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var gm: json("gm")
    onShownChanged: if (shown && runner.have("photon-gamemode")) runner.run("gm", ["photon-gamemode", "status", "--json"])
    Connections {
        target: runner
        function onResultsChanged() {
            if (runner.results.gmset && runner.busy.indexOf("gmset") < 0 && runner.busy.indexOf("gm") < 0 && step.pendingRefresh) {
                step.pendingRefresh = false
                runner.run("gm", ["photon-gamemode", "status", "--json"])
            }
        }
    }
    property bool pendingRefresh: false

    title: qsTr("Sign in to Steam")
    subtitle: qsTr("Game Mode is Steam's full-screen mode, and it needs a signed-in Steam. Signing in now means the first time you start Game Mode it goes straight to your library.")
    laterText: account ? "" : qsTr("Log in later in Steam")
    trailing: P.StatusPill {
        level: step.account ? "ok" : "off"
        text: step.account ? qsTr("Signed in") : qsTr("Not signed in")
    }

    P.Panel {
        title: qsTr("Steam")
        active: !!step.account
        Layout.fillWidth: true
        P.SettingRow {
            visible: !step.account
            label: qsTr("Open Steam's sign-in")
            hint: !step.haveSteam ? qsTr("Steam is not installed.")
                  : qsTr("The quickest way: in the Steam app on your phone, tap the shield, then scan the QR code in Steam's window. You can also type your account name and password there; that goes to Valve, not to Photon.")
            P.PhotonButton {
                primary: true
                enabled: step.haveSteam
                text: step.opened ? qsTr("Open again") : qsTr("Open Steam")
                onClicked: { runner.start(["steam"]); step.opened = true }
            }
        }
        QQC2.Label {
            visible: step.opened && !step.account
            text: qsTr("Waiting for Steam… The first start downloads Steam's own update and can take a few minutes. This page notices when you are signed in.")
            color: P.Tokens.text_1
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        P.SettingRow {
            visible: !!step.account
            label: qsTr("Signed in as %1").arg(step.account)
            hint: qsTr("Steam remembers you; Game Mode will start signed in.")
            Text { text: "✓"; color: P.Tokens.ok; font.pixelSize: P.Tokens.fsXl }
        }
    }

    P.Panel {
        title: qsTr("Game Mode")
        visible: !!step.gm
        Layout.fillWidth: true
        P.SettingRow {
            label: qsTr("Start in Game Mode")
            hint: qsTr("Every time this computer starts, go straight to Steam's full-screen mode, like a console.")
            QQC2.Switch {
                checked: !!step.gm && step.gm.boot === "game"
                enabled: !!step.gm && step.gm.steam && runner.busy.length === 0
                onToggled: { step.pendingRefresh = true; runner.run("gmset", ["photon-gamemode", "boot", checked ? "game" : "desktop"]) }
            }
        }
        QQC2.Label {
            text: qsTr("To leave Game Mode: \"Switch to Desktop\" in Steam's power menu, or Ctrl+Alt+Backspace on a keyboard.")
            color: P.Tokens.text_1
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
