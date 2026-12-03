// Step 1: hello, and what the next steps are for.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    readonly property var os: {
        const o = {}
        for (const line of runner.readFile("/etc/os-release").split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) o[m[1]] = m[3]
        }
        return o
    }
    title: qsTr("Welcome to Photon")
    subtitle: qsTr("A few choices to finish setting up %1. Each takes a moment, and each can be left for later.").arg(os.PRETTY_NAME || "Photon Orchestrator")
    nextText: qsTr("Start")

    P.Panel {
        title: qsTr("What comes next")
        Layout.fillWidth: true
        Repeater {
            model: [
                [qsTr("Steam"), qsTr("Sign in once, so Game Mode starts straight into your library.")],
                [qsTr("Apple Music"), qsTr("Pick an app for your Apple Music subscription, if you have one.")],
                [qsTr("Peripherals"), qsTr("Apps for the lighting, buttons and battery of the mice, keyboards and headsets plugged in.")],
                [qsTr("Remote access"), qsTr("Log in to this computer from your laptop or phone over SSH, or keep it off.")],
                [qsTr("This computer"), qsTr("Its name on your network and for AirPlay, and how early updates arrive.")]
            ]
            delegate: P.SettingRow {
                required property var modelData
                label: modelData[0]
                hint: modelData[1]
            }
        }
    }
    QQC2.Label {
        text: qsTr("Tip: Page Down and Page Up, or Ctrl and the arrow keys, move between steps.")
        color: P.Tokens.text_1
        font.pixelSize: P.Tokens.fsSm
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
}
