// AirDrop & File Sharing page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function verdictText(a) {
        if (a.inUse) return i18n("This computer is online through it")
        if (a.verdict === "ok") return i18n("Can do AirDrop")
        if (a.verdict === "untested") return i18n("Might work, not proven yet")
        if (a.verdict === "no") return i18n("Can't do AirDrop")
        return i18n("Unknown")
    }
    function verdictLevel(a) {
        if (a.inUse) return "warn"
        return a.verdict === "ok" ? "ok" : a.verdict === "untested" ? "info" : a.verdict === "no" ? "danger" : "off"
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("AirDrop & File Sharing")
            subtitle: i18n("Send files between this computer and your iPhone, iPad or Mac.")
            trailing: P.StatusPill {
                level: kcm.receiving ? "ok" : kcm.localsend ? "info" : "off"
                text: kcm.receiving ? i18n("AirDrop on") : kcm.localsend ? i18n("LocalSend ready") : i18n("Not set up")
            }
        }

        RowLayout {
            visible: kcm.busy
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: kcm.busyText; color: P.Tokens.text_1 }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("LocalSend (recommended)")
            active: kcm.localsend
            P.SettingRow {
                label: kcm.localsend ? i18n("LocalSend is installed") : i18n("Share files both ways on your home network")
                hint: i18n("Open source, free, works with any Wi-Fi or Ethernet. Install LocalSend from the App Store on your iPhone, iPad or Mac; devices on the same network see each other.")
                P.PhotonButton {
                    visible: !kcm.localsend
                    primary: true
                    enabled: kcm.flatpak && !kcm.busy
                    text: i18n("Install")
                    onClicked: kcm.installLocalSend()
                }
                P.PhotonButton { visible: kcm.localsend; primary: true; text: i18n("Open LocalSend"); onClicked: kcm.openLocalSend() }
            }
        }

        P.Panel {
            title: i18n("AirDrop (experimental)")
            accent: P.Tokens.secondary
            active: kcm.receiving
            QQC2.Label {
                text: i18n("Receive files sent with AirDrop from an iPhone, iPad or Mac. This needs a Wi-Fi adapter that can do Apple's own Wi-Fi link, and that adapter can't be used for the internet while AirDrop is on, so be online through Ethernet or a second adapter. On the Apple device, set AirDrop to \"Everyone for 10 Minutes\". Sending from this computer to an iPhone does not work yet; use LocalSend for that.")
                color: P.Tokens.text_1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            P.SettingRow {
                visible: !kcm.adapters.some(a => a.verdict !== "no")
                label: kcm.adapters.length === 0 ? i18n("No Wi-Fi adapter found") : i18n("No adapter here can do AirDrop")
                hint: i18n("Plug in a USB adapter with an Atheros AR9170 chip (carl9170 driver), which is known to work. Until then, use LocalSend below.")
            }
            Repeater {
                model: kcm.adapters
                P.SettingRow {
                    required property var modelData
                    label: modelData.name + (modelData.driver.length > 0 ? " · " + modelData.driver : "")
                    hint: modelData.inUse ? i18n("Switch to Ethernet first, or plug in a second adapter for AirDrop.")
                          : modelData.verdict === "untested" ? i18n("This adapter supports the needed mode, but AirDrop on it is not proven. Try it, and tell us how it went.")
                          : modelData.check
                    P.StatusPill { level: page.verdictLevel(modelData); text: page.verdictText(modelData) }
                    P.PhotonButton {
                        visible: !kcm.receiving
                        enabled: !kcm.busy && !modelData.inUse && modelData.verdict !== "no"
                        text: i18n("Receive AirDrop")
                        onClicked: kcm.startAirDrop(modelData.name)
                    }
                }
            }
            P.SettingRow {
                visible: kcm.receiving || kcm.running
                label: kcm.receiving ? i18n("Receiving: this computer shows up in AirDrop") : i18n("Starting…")
                hint: i18n("Files land in %1.", kcm.folder)
                P.PhotonButton { text: i18n("Open folder"); onClicked: kcm.openFolder() }
                P.PhotonButton { text: i18n("Stop"); enabled: !kcm.busy; onClicked: kcm.stopAirDrop() }
            }
        }
    }
}
