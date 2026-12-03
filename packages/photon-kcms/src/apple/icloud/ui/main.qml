// iCloud page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("iCloud")
            subtitle: i18n("Your iCloud calendars, contacts, Drive and Photos on this computer.")
            trailing: P.StatusPill {
                level: kcm.expired ? "warn" : kcm.connected || kcm.calendars.length > 0 ? "ok" : "off"
                text: kcm.expired ? i18n("Sign in again") : kcm.connected ? kcm.appleId
                      : kcm.calendars.length > 0 ? i18n("Calendars on") : i18n("Not set up")
            }
        }

        RowLayout {
            visible: kcm.busy && kcm.busyText.length > 0
            spacing: 8
            QQC2.BusyIndicator { running: visible; implicitWidth: 22; implicitHeight: 22 }
            QQC2.Label { text: kcm.busyText; color: P.Tokens.text_1; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
        QQC2.Label {
            visible: kcm.error.length > 0
            text: kcm.error
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        P.Panel {
            title: i18n("Calendars and contacts")
            active: kcm.calendars.length > 0
            P.SettingRow {
                label: kcm.calendars.length > 0
                       ? i18np("%1 account", "%1 accounts", kcm.calendars.length)
                       : i18n("Add your iCloud calendars and contacts")
                hint: i18n("Make an app-specific password at account.apple.com (Sign-In and Security, App-Specific Passwords). In the window that opens, press Add, pick iCloud, and enter your Apple ID and that password. Events show in the panel calendar and Merkuro, contacts in Merkuro Contacts.")
                P.PhotonButton {
                    text: i18n("Get a password")
                    onClicked: Qt.openUrlExternally("https://account.apple.com/account/manage")
                }
                P.PhotonButton {
                    primary: true
                    enabled: !kcm.busy
                    text: kcm.calendars.length > 0 ? i18n("Add another") : i18n("Add")
                    onClicked: kcm.addCalendars()
                }
            }
            Repeater {
                model: kcm.calendars
                P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: i18n("Change or remove it in Merkuro, under Settings, Accounts.")
                    P.PhotonButton { text: i18n("Open Merkuro"); onClicked: kcm.openCalendarApp() }
                }
            }
            QQC2.Label {
                text: i18n("Not available on Linux: Reminders (Apple no longer offers upgraded lists to other apps), Passwords and Keychain (Apple's app and browser extension need a Mac or Windows), Notes, Messages and Find My. Use the Passwords app on your iPhone for passwords.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("iCloud Drive and Photos")
            active: kcm.connected && !kcm.expired

            // Step 1: sign in
            ColumnLayout {
                visible: !kcm.connected && !kcm.pendingCode
                Layout.fillWidth: true
                spacing: 10
                QQC2.Label {
                    text: i18n("Sign in with your Apple ID and its real password (Apple does not accept app-specific passwords here). Apple then shows a code on your iPhone, iPad or Mac. iCloud is in experimental support in rclone, the tool Photon uses.")
                    color: P.Tokens.text_1
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                RowLayout {
                    spacing: 8
                    QQC2.TextField {
                        id: idField
                        placeholderText: i18n("Apple ID (email)")
                        text: kcm.appleId
                        inputMethodHints: Qt.ImhEmailCharactersOnly
                        Layout.preferredWidth: 240
                    }
                    QQC2.TextField {
                        id: pwField
                        placeholderText: i18n("Password")
                        echoMode: TextInput.Password
                        Layout.preferredWidth: 200
                        onAccepted: signIn.clicked()
                    }
                    P.PhotonButton {
                        id: signIn
                        primary: true
                        text: i18n("Sign in")
                        enabled: !kcm.busy && idField.text.indexOf("@") > 0 && pwField.text.length > 0
                        onClicked: { kcm.connectAccount(idField.text, pwField.text); pwField.text = "" }
                    }
                }
            }

            // Step 2: the code
            P.SettingRow {
                visible: kcm.pendingCode
                label: i18n("Enter the code from your Apple device")
                hint: i18n("Allow the sign-in on your iPhone, iPad or Mac, then type the six digits shown.")
                QQC2.TextField {
                    id: codeField
                    placeholderText: "123456"
                    maximumLength: 6
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: RegularExpressionValidator { regularExpression: /\d{0,6}/ }
                    Layout.preferredWidth: 110
                    onAccepted: if (text.length === 6) kcm.sendCode(text)
                }
                P.PhotonButton {
                    primary: true
                    text: i18n("Continue")
                    enabled: !kcm.busy && codeField.text.length === 6
                    onClicked: { kcm.sendCode(codeField.text); codeField.text = "" }
                }
            }

            // Signed in
            P.SettingRow {
                visible: kcm.connected && kcm.expired
                label: i18n("Apple wants a new code")
                hint: i18n("Apple's sign-in lasts 30 days. Sign in again to keep Drive and Photos up to date.")
                P.PhotonButton { primary: true; text: i18n("Sign in again"); enabled: !kcm.busy; onClicked: kcm.disconnectAccount() }
            }
            P.SettingRow {
                visible: kcm.connected
                label: i18n("iCloud Drive")
                hint: i18n("In %1/drive and in Dolphin. Files download when opened and are kept in a cache of up to 10 GB.", kcm.folder)
                P.StatusPill { visible: kcm.drive; level: "ok"; text: i18n("Connected") }
                QQC2.Switch { checked: kcm.drive; enabled: !kcm.busy; onToggled: kcm.setDrive(checked) }
            }
            P.SettingRow {
                visible: kcm.connected
                label: i18n("iCloud Photos")
                hint: i18n("In %1/photos, read-only: view and copy photos, but add or delete them on your Apple devices.", kcm.folder)
                P.StatusPill { visible: kcm.photos; level: "ok"; text: i18n("Connected") }
                QQC2.Switch { checked: kcm.photos; enabled: !kcm.busy; onToggled: kcm.setPhotos(checked) }
            }
            P.SettingRow {
                visible: kcm.connected
                label: i18n("Signed in as %1", kcm.appleId)
                hint: kcm.daysLeft >= 0 ? i18np("Apple asks for a new code in %1 day. Photon reminds you.", "Apple asks for a new code in %1 days. Photon reminds you.", kcm.daysLeft) : ""
                P.PhotonButton { text: i18n("Open folder"); onClicked: kcm.openFolder() }
                P.PhotonButton { text: i18n("Sign out"); enabled: !kcm.busy; onClicked: kcm.disconnectAccount() }
            }
        }
    }
}
