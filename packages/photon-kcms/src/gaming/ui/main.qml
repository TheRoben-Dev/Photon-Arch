// Game Mode: start in Game Mode, HDR, resolution, Decky Loader.
// Backend: photon-gamemode (status --json; it asks for rights itself).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function json(key) {
        const r = kcm.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var st: json("status")
    readonly property bool working: kcm.busy.length > 0
    readonly property var outputs: ["auto", "native", "1920x1080", "2560x1440", "3840x2160"]

    function refresh() { kcm.run("status", ["photon-gamemode", "status", "--json"]) }
    function set(args) { kcm.run("set", ["photon-gamemode"].concat(args)) }
    Component.onCompleted: refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) { if (key === "set") page.refresh() }
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Game Mode")
            subtitle: i18n("A full-screen Steam session, like a console. Leave it with \"Switch to Desktop\" in Steam's menu or Ctrl+Alt+Backspace.")
            trailing: P.StatusPill {
                level: page.st && page.st.now === "game" ? "info" : "off"
                text: !page.st ? i18n("Unknown") : page.st.now === "game" ? i18n("In Game Mode") : i18n("On the desktop")
            }
        }

        QQC2.Label {
            visible: !page.st && !!kcm.results.status
            text: i18n("Game Mode is not installed or did not answer.")
            color: P.Tokens.warn
        }

        P.Panel {
            title: i18n("Start")
            visible: !!page.st
            P.SettingRow {
                label: i18n("Start in Game Mode")
                hint: i18n("Every time this computer starts, go straight to Steam's full-screen mode.")
                QQC2.Switch {
                    checked: !!page.st && page.st.boot === "game"
                    enabled: !page.working && !!page.st && page.st.steam
                    onToggled: page.set(["boot", checked ? "game" : "desktop"])
                }
            }
            P.SettingRow {
                label: i18n("Switch to Game Mode now")
                hint: page.st && !page.st.steam ? i18n("Install Steam first.") : i18n("The desktop closes; your open apps close with it.")
                P.PhotonButton {
                    primary: true
                    text: i18n("Switch")
                    enabled: !!page.st && page.st.steam && page.st.now !== "game"
                    onClicked: kcm.start(["photon-gamemode", "switch", "game"])
                }
            }
        }

        P.Panel {
            title: i18n("Picture")
            visible: !!page.st
            P.SettingRow {
                label: i18n("HDR")
                hint: page.st ? i18n("Now: %1. Auto follows the desktop's HDR setting.", page.st.hdr.effective) : ""
                QQC2.ComboBox {
                    model: [i18n("Auto"), i18n("On"), i18n("Off")]
                    readonly property var values: ["auto", "on", "off"]
                    currentIndex: page.st ? Math.max(0, values.indexOf(page.st.hdr.setting)) : 0
                    enabled: !page.working
                    onActivated: index => page.set(["hdr", values[index]])
                }
            }
            P.SettingRow {
                label: i18n("Resolution")
                hint: page.st ? i18n("Now: %1. Auto uses half size on 4K screens with the NVIDIA driver, for frame rate.", page.st.output.effective) : ""
                QQC2.ComboBox {
                    model: [i18n("Auto"), i18n("Native"), "1080p", "1440p", "4K"]
                    currentIndex: page.st ? Math.max(0, page.outputs.indexOf(page.st.output.setting)) : 0
                    enabled: !page.working
                    onActivated: index => page.set(["output", page.outputs[index]])
                }
            }
        }

        P.Panel {
            title: i18n("Plugins")
            visible: !!page.st
            P.SettingRow {
                label: i18n("Decky Loader")
                hint: page.st && page.st.decky === "not-installed" ? i18n("Not installed.")
                      : i18n("Plugins in Game Mode's quick access menu (…). Restart Steam after switching.")
                QQC2.Switch {
                    checked: !!page.st && page.st.decky === "on"
                    enabled: !page.working && !!page.st && page.st.decky !== "not-installed"
                    onToggled: page.set(["decky", checked ? "on" : "off"])
                }
            }
        }

        QQC2.Label {
            visible: !!kcm.results.set && !kcm.results.set.ok && !page.working
            text: kcm.results.set ? (kcm.results.set.err || i18n("That was not changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
