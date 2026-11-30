// Apple Music page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Apple Music")
            subtitle: i18n("Your Apple Music library, playlists and radio on this computer.")
            trailing: P.StatusPill {
                level: kcm.installed ? "ok" : "off"
                text: kcm.installed ? i18n("Cider installed") : i18n("Not installed")
            }
        }

        RowLayout {
            visible: kcm.busy
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: i18n("Installing Cider from Flathub…"); color: P.Tokens.text_1 }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Cider")
            active: kcm.installed
            P.SettingRow {
                label: kcm.installed ? i18n("Cider is installed") : i18n("Install Cider")
                hint: i18n("Cider is an Apple Music app for Linux by Cider Collective, a paid app (from $3.49 at cider.sh), not made by Apple or Photon. You need an Apple Music subscription. Play and pause work with the keyboard's media keys and the panel's media controls.")
                P.PhotonButton {
                    visible: !kcm.installed
                    primary: true
                    enabled: kcm.flatpak && !kcm.busy
                    text: i18n("Install")
                    onClicked: kcm.install()
                }
                P.PhotonButton { visible: kcm.installed; primary: true; text: i18n("Open Cider"); onClicked: kcm.open() }
            }
            QQC2.Label {
                text: i18n("Lossless is not available in Cider: it plays through Apple's web player, which does not offer it.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
