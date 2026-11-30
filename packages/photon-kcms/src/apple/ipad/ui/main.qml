// iPad as a Display page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page
    readonly property string address: kcm.addresses.length > 0 ? kcm.addresses[0] + ":" + kcm.port : kcm.hostname + ".local:" + kcm.port

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("iPad as a Display")
            subtitle: i18n("Use an iPad as an extra screen next to this one, over your home Wi-Fi.")
            trailing: P.StatusPill {
                level: kcm.running ? "ok" : "off"
                text: kcm.running ? i18n("Screen on") : i18n("Off")
            }
        }

        RowLayout {
            visible: kcm.busy
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: i18n("Working… the first time this installs KDE's virtual screen."); color: P.Tokens.text_1 }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Extra screen")
            active: kcm.running
            P.SettingRow {
                label: i18n("Your iPad")
                hint: i18n("Sets the screen to the iPad's own resolution, shown at 2x like on the iPad.")
                QQC2.ComboBox {
                    id: modelBox
                    Layout.preferredWidth: 320
                    textRole: "name"
                    valueRole: "id"
                    model: kcm.models
                    enabled: !kcm.busy
                    Component.onCompleted: currentIndex = indexOfValue(kcm.model)
                    Connections { target: kcm; function onStateChanged() { modelBox.currentIndex = modelBox.indexOfValue(kcm.model) } }
                    onActivated: kcm.model = currentValue
                }
            }
            P.SettingRow {
                label: kcm.running ? i18n("The iPad screen is on") : i18n("Turn on the iPad screen")
                hint: kcm.running ? i18n("Arrange it next to this screen in Display settings. Turning it off closes the screen; windows on it move back.")
                                  : i18n("Adds a screen to this computer that the iPad shows. Only devices on your home network can connect.")
                P.PhotonButton {
                    visible: kcm.running
                    text: i18n("Display settings")
                    onClicked: kcm.openDisplaySettings()
                }
                P.PhotonButton {
                    primary: !kcm.running
                    enabled: !kcm.busy
                    text: kcm.running ? i18n("Turn off") : i18n("Turn on")
                    onClicked: kcm.running ? kcm.stop() : kcm.start()
                }
            }
        }

        P.Panel {
            title: i18n("On the iPad")
            accent: P.Tokens.secondary
            active: kcm.running
            P.SettingRow {
                label: i18n("1. Get a VNC app")
                hint: i18n("Any VNC viewer from the App Store, for example RealVNC Viewer or Screens.")
            }
            P.SettingRow {
                label: i18n("2. Connect to %1", page.address)
                hint: kcm.addresses.length > 1 ? i18n("Other addresses of this computer: %1", kcm.addresses.slice(1).join(", ")) : ""
                P.PhotonButton { text: i18n("Copy"); onClicked: { addr.text = page.address; addr.selectAll(); addr.copy() } }
                TextEdit { id: addr; visible: false }
            }
            P.SettingRow {
                label: i18n("3. Password: %1", kcm.password.length > 0 ? kcm.password : i18n("made when you first turn the screen on"))
                hint: i18n("Touch works like a mouse: tap to click, drag to move. The Apple Pencil works as a pointer without pressure.")
            }
            QQC2.Label {
                text: i18n("This is not Apple's Sidecar, which only works with a Mac, so expect a little delay: fine for chat, documents and monitoring, not for games or video.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
