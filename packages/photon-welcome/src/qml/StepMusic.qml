// Apple Music (D-30): Cider recommended (paid, Flathub), Sidra as the free
// choice. Both through photon-apple music; Photon never handles the Apple ID.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    property int rev: 0   // bumped after an install, to look again
    readonly property bool haveTool: rev >= 0 && runner.have("photon-apple")
    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var st: json("music")
    readonly property bool working: runner.busy.indexOf("musicinstall") >= 0
    function refresh() { runner.run("music", ["photon-apple", "music", "status", "--json"]) }
    onShownChanged: if (shown && haveTool) refresh()
    Connections {
        target: runner
        function onResultsChanged() {
            if (step.waiting && !step.working) { step.waiting = false; step.refresh() }
        }
    }
    property bool waiting: false
    function install(app) { waiting = true; runner.run("musicinstall", ["photon-apple", "music", "install", app]) }

    title: qsTr("Apple Music")
    subtitle: qsTr("If you have an Apple Music subscription, pick an app for it. You sign in with your Apple ID inside the app; Photon never sees it.")
    laterText: qsTr("Not now")

    Missing {
        visible: !step.haveTool
        pkg: "photon-apple"
        what: qsTr("Apple device support: Apple Music, AirPods, iCloud and more")
        onInstalled: { step.rev++; if (step.haveTool) step.refresh() }
    }

    RowLayout {
        visible: step.haveTool
        Layout.fillWidth: true
        spacing: 16

        P.Panel {
            title: qsTr("Cider · recommended")
            active: !!step.st && step.st.cider
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            QQC2.Label {
                text: qsTr("The fuller app: its own player with lyrics, themes, plugins and a mini player. Cider is paid (a one-time purchase from cider.sh); after buying it, install it here from Flathub.")
                color: P.Tokens.text_0
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            RowLayout {
                spacing: 8
                P.StatusPill { visible: !!step.st && step.st.cider; level: "ok"; text: qsTr("Installed") }
                P.PhotonButton {
                    visible: !!step.st && step.st.cider
                    text: qsTr("Open")
                    onClicked: runner.start(["photon-apple", "music", "open", "cider"])
                }
                P.PhotonButton {
                    visible: !step.st || !step.st.cider
                    text: qsTr("Buy at cider.sh")
                    onClicked: Qt.openUrlExternally("https://cider.sh")
                }
                P.PhotonButton {
                    visible: !step.st || !step.st.cider
                    primary: true
                    enabled: !!step.st && step.st.flatpak && !step.working
                    text: qsTr("Install")
                    onClicked: step.install("cider")
                }
            }
        }

        P.Panel {
            title: qsTr("Sidra · free")
            active: !!step.st && step.st.sidra
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            QQC2.Label {
                text: qsTr("Free and open source: Apple's own Apple Music web player in a window of its own, with media keys, notifications and the player controls in the panel.")
                color: P.Tokens.text_0
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            RowLayout {
                spacing: 8
                P.StatusPill { visible: !!step.st && step.st.sidra; level: "ok"; text: qsTr("Installed") }
                P.PhotonButton {
                    visible: !!step.st && step.st.sidra
                    text: qsTr("Open")
                    onClicked: runner.start(["photon-apple", "music", "open", "sidra"])
                }
                P.PhotonButton {
                    visible: !step.st || !step.st.sidra
                    primary: !step.st || !step.st.cider
                    enabled: !!step.st && !step.working
                    text: qsTr("Install")
                    onClicked: step.install("sidra")
                }
            }
        }
    }

    QQC2.Label {
        visible: step.working
        text: qsTr("Installing… Sidra asks for your password.")
        color: P.Tokens.text_1
    }
    QQC2.Label {
        visible: !!runner.results.musicinstall && !runner.results.musicinstall.ok && !step.working
        text: runner.results.musicinstall ? (runner.results.musicinstall.err || qsTr("Nothing was installed.")) : ""
        color: P.Tokens.danger
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
}
