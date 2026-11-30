// Apple Music page (D-25), drawn with org.photon.ui. Cider is recommended
// (paid); Sidra is the free option. Welcome offers the same two.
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
            subtitle: i18n("Your Apple Music library, playlists and radio on this computer. Both apps need an Apple Music subscription.")
            trailing: P.StatusPill {
                level: kcm.cider || kcm.sidra ? "ok" : "off"
                text: kcm.cider ? i18n("Cider installed") : kcm.sidra ? i18n("Sidra installed") : i18n("No app yet")
            }
        }

        RowLayout {
            visible: kcm.busy
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: kcm.busyApp === "cider" ? i18n("Installing Cider from Flathub…") : i18n("Installing Sidra…"); color: P.Tokens.text_1 }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Cider (recommended)")
            active: kcm.cider
            P.SettingRow {
                label: kcm.cider ? i18n("Cider is installed") : i18n("A full Apple Music app")
                hint: i18n("By Cider Collective, not Apple or Photon. Paid, from $3.49 at cider.sh. Its own look, lyrics, themes, Discord and Last.fm, and media keys. Installed from Flathub. Lossless is not available: it plays through Apple's web player.")
                P.PhotonButton {
                    visible: !kcm.cider
                    primary: true
                    enabled: kcm.flatpak && !kcm.busy
                    text: i18n("Install")
                    onClicked: kcm.install("cider")
                }
                P.PhotonButton { visible: kcm.cider; primary: true; text: i18n("Open"); onClicked: kcm.open("cider") }
            }
        }

        P.Panel {
            title: i18n("Sidra (free)")
            accent: P.Tokens.secondary
            active: kcm.sidra
            P.SettingRow {
                label: kcm.sidra ? i18n("Sidra is installed") : i18n("Apple's own web player as an app")
                hint: i18n("Free and open source. Shows music.apple.com in its own window, with media keys and the panel's media controls. Fewer extras than Cider.")
                P.PhotonButton {
                    visible: !kcm.sidra
                    enabled: !kcm.busy
                    text: i18n("Install")
                    onClicked: kcm.install("sidra")
                }
                P.PhotonButton { visible: kcm.sidra; text: i18n("Open"); onClicked: kcm.open("sidra") }
            }
        }
    }
}
