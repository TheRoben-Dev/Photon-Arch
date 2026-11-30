// AirPlay page in System Settings (D-21), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function serviceLevel(state, wanted) {
        if (!wanted) return "off"
        if (state === "active") return "ok"
        if (state === "activating" || state === "reloading") return "info"
        if (state === "failed") return "danger"
        return "warn"
    }
    function serviceText(state, wanted) {
        if (!wanted) return i18n("Off")
        if (state === "active") return i18n("Live")
        if (state === "failed") return i18n("Failed")
        if (state === "activating") return i18n("Starting")
        return i18n("Not running")
    }
    readonly property string shownName: kcm.name.length > 0 ? kcm.name : kcm.hostname

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("AirPlay")
            subtitle: i18n("Use this computer as a speaker and a screen for iPhone, iPad and Mac, and play to AirPlay speakers.")
            trailing: P.StatusPill {
                level: page.serviceLevel(kcm.audioState, kcm.audio) === "ok" || page.serviceLevel(kcm.screenState, kcm.screen) === "ok" ? "ok" : "off"
                text: level === "ok" ? i18n("Visible as %1", page.shownName) : i18n("Not visible")
            }
        }

        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Name")
            P.SettingRow {
                label: i18n("Shown on Apple devices")
                hint: kcm.nameValid ? i18n("Leave empty to use this computer's name, %1. Screen mirroring appears as \"%2 Screen\".", kcm.hostname, page.shownName)
                                    : i18n("Up to 50 characters, without quotes, backslashes or semicolons.")
                QQC2.TextField {
                    text: kcm.name
                    placeholderText: kcm.hostname
                    maximumLength: 50
                    Layout.preferredWidth: 260
                    onTextEdited: kcm.name = text
                }
            }
        }

        P.Panel {
            title: i18n("Receive audio")
            active: kcm.audio
            P.SettingRow {
                label: i18n("Appear as an AirPlay 2 speaker")
                hint: i18n("Sound plays through this computer's current output. Several Apple devices can group it with other speakers.")
                P.StatusPill { level: page.serviceLevel(kcm.audioState, kcm.audio); text: page.serviceText(kcm.audioState, kcm.audio) }
                QQC2.Switch { checked: kcm.audio; onToggled: kcm.audio = checked }
            }
        }

        P.Panel {
            title: i18n("Screen mirroring")
            active: kcm.screen
            P.SettingRow {
                label: i18n("Receive screen mirroring")
                hint: i18n("Appears as \"%1 Screen\" in Screen Mirroring.", page.shownName)
                P.StatusPill { level: page.serviceLevel(kcm.screenState, kcm.screen); text: page.serviceText(kcm.screenState, kcm.screen) }
                QQC2.Switch { checked: kcm.screen; onToggled: kcm.screen = checked }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("Mirror full screen")
                hint: kcm.fullscreen ? i18n("A mirrored device fills the whole screen.")
                                     : i18n("A mirrored device opens in a window you can move and resize.")
                QQC2.Switch { checked: kcm.fullscreen; onToggled: kcm.fullscreen = checked }
            }
            P.SettingRow {
                enabled: kcm.screen
                label: i18n("Require a PIN")
                hint: kcm.pinValid ? i18n("A device enters these four digits the first time it mirrors. Empty means no PIN.")
                                   : i18n("The PIN must be four digits.")
                QQC2.TextField {
                    text: kcm.pin
                    placeholderText: "0000"
                    maximumLength: 4
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: RegularExpressionValidator { regularExpression: /[0-9]{0,4}/ }
                    font.family: P.Tokens.fontMono
                    Layout.preferredWidth: 90
                    onTextEdited: kcm.pin = text
                }
            }
        }

        P.Panel {
            title: i18n("Play to AirPlay speakers")
            active: kcm.send
            P.SettingRow {
                label: i18n("Show AirPlay speakers as sound outputs")
                hint: i18n("Speakers on the network appear in the volume menu next to this computer's own outputs.")
                QQC2.Switch { checked: kcm.send; onToggled: kcm.send = checked }
            }
            P.SectionLabel {
                visible: kcm.send
                slashes: false
                text: kcm.speakers.length > 0 ? i18np("%1 speaker found", "%1 speakers found", kcm.speakers.length) : i18n("No speakers found yet")
            }
            Repeater {
                model: kcm.send ? kcm.speakers : []
                delegate: RowLayout {
                    required property string modelData
                    spacing: 10
                    Rectangle { width: 6; height: 6; radius: 3; color: P.Tokens.primary }
                    QQC2.Label { text: modelData; color: P.Tokens.text_0 }
                }
            }
        }

        P.Panel {
            title: i18n("Behind the scenes")
            GridLayout {
                columns: 2
                columnSpacing: 16
                rowSpacing: 8
                QQC2.Label { text: i18n("Network discovery (Avahi)"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.avahiState === "active" ? "ok" : "danger"; text: kcm.avahiState || "?" }
                QQC2.Label { text: i18n("AirPlay 2 timing (nqptp)"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.nqptpState === "active" ? "ok" : "warn"; text: kcm.nqptpState || "?" }
                QQC2.Label { text: i18n("Firewall"); color: P.Tokens.text_1 }
                P.StatusPill { level: kcm.firewall ? "ok" : "warn"; text: kcm.firewall ? i18n("Open for home networks") : i18n("Not opened yet") }
                QQC2.Label { text: i18n("Screen mirroring ports"); color: P.Tokens.text_1 }
                QQC2.Label { text: kcm.screenPorts; font.family: P.Tokens.fontMono; color: P.Tokens.text_0 }
            }
        }
    }
}
