// Magic Keyboard & Trackpad page (D-25), drawn with org.photon.ui.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function kindName(kind) {
        if (kind === "keyboard") return i18n("Keyboard")
        if (kind === "trackpad") return i18n("Trackpad")
        return i18n("Mouse")
    }
    // Live preview of the symbols with the choices on the page, before Apply.
    function sample(seq) {
        return P.Prefs.formatShortcut(seq, kcm.appleSymbols, kcm.macShortcuts)
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Magic Keyboard & Trackpad")
            subtitle: i18n("Apple keyboards, trackpads and mice, over USB or Bluetooth.")
            trailing: P.StatusPill {
                level: kcm.devices.length > 0 ? "ok" : "off"
                text: kcm.devices.length > 0 ? i18np("%1 connected", "%1 connected", kcm.devices.length) : i18n("None connected")
            }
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
            title: i18n("Devices")
            active: kcm.devices.length > 0
            P.SettingRow {
                visible: kcm.devices.length === 0
                label: i18n("No Apple keyboard, trackpad or mouse is connected")
                hint: i18n("Plug it in with a cable, or pair it in Bluetooth: hold its power button until the light blinks.")
            }
            Repeater {
                model: kcm.devices
                P.SettingRow {
                    required property var modelData
                    label: modelData.name
                    hint: page.kindName(modelData.kind) + " · " + (modelData.bus === "bluetooth" ? i18n("Bluetooth") : modelData.bus === "usb" ? i18n("USB") : modelData.bus)
                    P.StatusPill {
                        visible: modelData.battery !== null && modelData.battery !== undefined
                        level: modelData.battery <= 15 ? "danger" : modelData.battery <= 30 ? "warn" : "ok"
                        text: i18n("Battery %1%", modelData.battery)
                    }
                }
            }
        }

        P.Panel {
            title: i18n("Keyboard")
            active: kcm.hasKeyboard
            P.SettingRow {
                label: i18n("Top row")
                hint: i18n("What the top row does without fn. The other one needs fn held.")
                QQC2.ComboBox {
                    id: fnBox
                    Layout.preferredWidth: 300
                    textRole: "text"
                    valueRole: "value"
                    model: [
                        { value: 3, text: i18n("Automatic") },
                        { value: 1, text: i18n("Brightness, volume and media") },
                        { value: 2, text: i18n("F1 to F12") },
                        { value: 0, text: i18n("F1 to F12, fn does nothing") },
                    ]
                    Component.onCompleted: currentIndex = indexOfValue(kcm.fnmode)
                    Connections { target: kcm; function onChanged() { fnBox.currentIndex = fnBox.indexOfValue(kcm.fnmode) } }
                    onActivated: kcm.fnmode = currentValue
                }
            }
            P.SettingRow {
                label: i18n("Swap ⌥ Option and ⌘ Command")
                hint: i18n("Puts Alt next to the space bar, where a PC keyboard has it. Leave off for a Mac-like feel.")
                QQC2.Switch { checked: kcm.swapOptCmd; onToggled: kcm.swapOptCmd = checked }
            }
            P.SettingRow {
                label: i18n("Layout of the key below Esc")
                hint: i18n("Swedish and other European Magic Keyboards are ISO. If § and < come out swapped, pick ISO.")
                QQC2.ComboBox {
                    id: isoBox
                    Layout.preferredWidth: 300
                    textRole: "text"
                    valueRole: "value"
                    model: [
                        { value: -1, text: i18n("Detect automatically") },
                        { value: 1, text: i18n("ISO (European)") },
                        { value: 0, text: i18n("ANSI (US)") },
                    ]
                    Component.onCompleted: currentIndex = indexOfValue(kcm.isoLayout)
                    Connections { target: kcm; function onChanged() { isoBox.currentIndex = isoBox.indexOfValue(kcm.isoLayout) } }
                    onActivated: kcm.isoLayout = currentValue
                }
            }
            QQC2.Label {
                visible: !kcm.driverLoaded
                text: i18n("The Apple keyboard driver loads when a keyboard is connected. Settings saved now apply then.")
                color: P.Tokens.text_1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Shortcuts")
            accent: P.Tokens.secondary
            active: kcm.macShortcuts
            P.SettingRow {
                label: i18n("Mac-style shortcuts")
                hint: i18n("⌘C copies, ⌘V pastes, ⌘Tab switches apps, ⌘Space opens search, ⌘⇧4 takes a screenshot, ⌥← and ⌥→ jump by word. ⌃C still stops a program in a terminal. On other keyboards the Windows key acts as ⌘. Right ⌘ stays the Meta key for the launcher and Plasma's own shortcuts. Applies to every user.")
                P.StatusPill {
                    visible: kcm.macShortcuts
                    level: kcm.keydActive ? "ok" : "warn"
                    text: kcm.keydActive ? i18n("Active") : i18n("Not running")
                }
                QQC2.Switch { checked: kcm.macShortcuts; onToggled: kcm.macShortcuts = checked }
            }
            P.SettingRow {
                label: i18n("Show Apple key symbols")
                hint: i18n("Shortcut hints use ⌘ ⌥ ⌃ ⇧ instead of key names. Copy is shown as %1, a new tab as %2. Photon's apps change right away; other KDE apps after you log in again, when Photon's language is English.",
                           page.sample("Ctrl+C"), page.sample("Ctrl+T"))
                QQC2.Switch { checked: kcm.appleSymbols; onToggled: kcm.appleSymbols = checked }
            }
        }

        P.Panel {
            title: i18n("Trackpad")
            active: kcm.hasTrackpad
            P.SettingRow {
                label: i18n("Mac-style trackpad")
                hint: kcm.hasTrackpad
                      ? i18n("Tap to click, natural scrolling, tap and drag, and right click with two fingers. Plasma's swipe gestures work as on any touchpad. Change details in Touchpad settings.")
                      : i18n("Connect a Magic Trackpad to set it up. Force Touch and the deep click are not supported on Linux; the normal click works.")
                P.PhotonButton {
                    text: i18n("Apply")
                    enabled: kcm.hasTrackpad
                    onClicked: kcm.applyTrackpadDefaults()
                }
            }
        }
    }
}
