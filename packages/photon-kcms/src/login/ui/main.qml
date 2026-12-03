// Login: power animations (D-40, photon-curtain) and the wallet at a login
// without a password (D-41, photon-wallet). Both tools work for this user
// alone, so nothing here asks for a password through polkit.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    readonly property bool haveCurtain: kcm.have("photon-curtain")
    readonly property bool haveWallet: kcm.have("photon-wallet")
    readonly property bool working: kcm.busy.length > 0

    readonly property bool animations: !!kcm.results.curtain && kcm.results.curtain.ok
                                       && kcm.results.curtain.out.trim() === "true"
    // photon-wallet status: "key:   value" lines.
    readonly property var wallet: {
        const r = kcm.results.wallet
        if (!r || !r.ok) return null
        const o = {}
        r.out.split("\n").forEach(function (l) {
            const i = l.indexOf(":")
            if (i > 0) o[l.slice(0, i).trim()] = l.slice(i + 1).trim()
        })
        return o
    }
    readonly property bool remembers: !!wallet && wallet.remember === "yes"
    readonly property bool hasWallet: !!wallet && wallet.wallet === "exists"
    property bool asking: false   // the password field is showing

    function refresh() {
        if (haveCurtain) kcm.run("curtain", ["photon-curtain", "status"])
        if (haveWallet) kcm.run("wallet", ["photon-wallet", "status"])
    }

    Component.onCompleted: refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "curtainset") kcm.run("curtain", ["photon-curtain", "status"])
            if (key === "remember" && ok) { page.asking = false; pw.text = "" }
            if (key === "remember" || key === "forget") kcm.run("wallet", ["photon-wallet", "status"])
        }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Login")
            subtitle: i18n("What happens when you sign in, wake the computer, put it to sleep or turn it off.")
        }

        P.Panel {
            title: i18n("Animations")
            visible: page.haveCurtain
            active: page.animations
            P.SettingRow {
                label: i18n("Power animations")
                hint: i18n("A short scene with sound at login, wake, sleep and power off.")
                QQC2.Switch {
                    checked: page.animations
                    enabled: !page.working && !!kcm.results.curtain
                    onToggled: kcm.run("curtainset", ["photon-curtain", checked ? "on" : "off"])
                }
            }
            P.SettingRow {
                label: i18n("Preview")
                Repeater {
                    model: [
                        { scene: "login", label: i18n("Login") },
                        { scene: "wake", label: i18n("Wake") },
                        { scene: "sleep", label: i18n("Sleep") },
                        { scene: "shutdown", label: i18n("Power off") }
                    ]
                    delegate: P.PhotonButton {
                        required property var modelData
                        text: modelData.label
                        onClicked: kcm.start(["photon-curtain", modelData.scene])
                    }
                }
            }
        }

        P.Panel {
            title: i18n("Wallet")
            visible: page.haveWallet
            active: page.remembers
            P.SettingRow {
                label: i18n("Open the wallet at login without asking")
                hint: page.hasWallet || !page.wallet
                      ? i18n("For automatic login and the way back from Game Mode, where no password is typed. This is as safe as a wallet with an empty password: anyone who can use this account can read what it keeps.")
                      : i18n("There is no wallet yet. One that never asks is made at the next login.")
                QQC2.Switch {
                    checked: page.remembers || page.asking
                    enabled: !page.working && page.hasWallet
                    onToggled: {
                        if (checked) { page.asking = true; pw.forceActiveFocus() }
                        else if (page.asking) page.asking = false
                        else kcm.run("forget", ["photon-wallet", "forget"])
                    }
                }
            }
            P.SettingRow {
                visible: page.asking
                label: i18n("The wallet's password, once")
                hint: i18n("The one the wallet asks for. Photon keeps a key made from it, never the password itself.")
                QQC2.TextField {
                    id: pw
                    echoMode: TextInput.Password
                    implicitWidth: 220
                    enabled: !page.working
                    onAccepted: rememberBtn.clicked()
                }
                P.PhotonButton {
                    id: rememberBtn
                    text: i18n("Remember")
                    primary: true
                    enabled: !page.working
                    onClicked: kcm.runInput("remember", ["photon-wallet", "remember", "--password-stdin"], pw.text)
                }
            }
        }

        QQC2.Label {
            visible: !page.haveCurtain && !page.haveWallet
            text: i18n("The tools for this page are not installed (photon-curtain, photon-wallet).")
            color: P.Tokens.warn
        }

        Repeater {
            model: ["curtainset", "remember", "forget"]
            delegate: QQC2.Label {
                required property string modelData
                readonly property var r: kcm.results[modelData]
                visible: !!r && !r.ok && !page.working
                text: r ? (r.err || i18n("That was not changed.")) : ""
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
