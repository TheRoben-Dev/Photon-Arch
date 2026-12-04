// Last step: where everything lives from now on.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    signal finish()
    title: qsTr("All set")
    subtitle: qsTr("Photon is ready. Welcome will not open by itself again; it stays in the menu.")

    P.Panel {
        title: qsTr("From here")
        Layout.fillWidth: true
        P.SettingRow {
            label: qsTr("Control Center")
            hint: qsTr("Every setting in one place: updates, network, AirPlay, Game Mode, peripherals and the rest.")
            P.PhotonButton {
                visible: runner.have("photon-control-center")
                text: qsTr("Open")
                onClicked: { runner.start(["photon-control-center"]); step.finish() }
            }
        }
        P.SettingRow {
            label: qsTr("Field guide")
            hint: qsTr("How Photon works, from updates and rollback to Secure Boot, Tailscale and Apple devices. Also in the menu as Guide.")
            P.PhotonButton {
                visible: runner.have("photon-guide")
                text: qsTr("Read")
                onClicked: runner.start(["photon-guide"])
            }
        }
        P.SettingRow {
            label: qsTr("Game Mode")
            hint: qsTr("Steam's full-screen mode, like a console. Start it from the menu or from Control Center. Ctrl+Alt+Backspace brings you back.")
        }
        P.SettingRow {
            label: qsTr("Updates")
            hint: qsTr("Photon and its apps update together; a notice in the panel says when updates are waiting.")
        }
    }
}
