// AirPods page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page
    readonly property var connectedPods: kcm.airpods.filter(d => d.connected)

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("AirPods")
            subtitle: i18n("Sound, battery, ear detection and noise control for AirPods and Beats.")
            trailing: P.StatusPill {
                level: page.connectedPods.length > 0 ? "ok" : kcm.airpods.length > 0 ? "info" : "off"
                text: page.connectedPods.length > 0 ? i18n("Connected") : kcm.airpods.length > 0 ? i18n("Paired") : i18n("Not paired")
            }
        }

        RowLayout {
            visible: kcm.busy
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: i18n("Setting up… the first time this installs LibrePods."); color: P.Tokens.text_1 }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        QQC2.Label {
            visible: kcm.notice.length > 0 && kcm.error.length === 0
            text: kcm.notice
            color: P.Tokens.text_1
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Your AirPods")
            active: page.connectedPods.length > 0
            P.SettingRow {
                visible: kcm.airpods.length === 0
                label: i18n("No AirPods paired yet")
                hint: i18n("Open the case near this computer, hold the button on the back until the light flashes white, then pair them in Bluetooth.")
                P.PhotonButton { text: i18n("Bluetooth"); onClicked: kcm.openBluetooth() }
            }
            Repeater {
                model: kcm.airpods
                P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: modelData.connected ? i18n("Connected. Sound uses AAC when the AirPods offer it.") : i18n("Paired, not connected")
                    P.StatusPill {
                        visible: modelData.battery !== null && modelData.battery !== undefined
                        level: modelData.battery <= 15 ? "danger" : modelData.battery <= 30 ? "warn" : "ok"
                        text: i18n("Battery %1%", modelData.battery)
                    }
                }
            }
        }

        P.Panel {
            title: i18n("AirPods features")
            accent: P.Tokens.secondary
            active: kcm.featuresOn
            P.SettingRow {
                label: i18n("Battery for each AirPod and the case, ear detection, noise control")
                hint: i18n("Uses LibrePods, an open-source app, which is installed the first time. To talk to AirPods, this computer tells Bluetooth devices it is an Apple device; pair your AirPods again once after turning this on. Switching it off undoes that.")
                P.StatusPill {
                    visible: kcm.featuresOn
                    level: kcm.running ? "ok" : "warn"
                    text: kcm.running ? i18n("Running") : i18n("Not running")
                }
                QQC2.Switch { checked: kcm.featuresOn; enabled: !kcm.busy; onToggled: kcm.setFeatures(checked) }
            }
            P.SettingRow {
                visible: kcm.featuresOn && kcm.installed
                label: i18n("Noise control and settings")
                hint: i18n("Off, Transparency, Adaptive and Noise Cancellation, Conversational Awareness and the per-bud battery are in LibrePods, also in the system tray.")
                P.PhotonButton { primary: true; text: i18n("Open LibrePods"); onClicked: kcm.openLibrePods() }
            }
            QQC2.Label {
                text: i18n("Not possible on Linux: switching automatically between your Apple devices, spatial audio with head tracking, and Siri.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
