// Peripherals (D-26): the devices connected now that have an open-source app,
// and installing or opening it. Backend: photon-peripherals.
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
    readonly property var found: json("detect")
    readonly property bool installedTool: kcm.have("photon-peripherals")
    readonly property bool working: kcm.busy.length > 0
    readonly property var shown: (found || []).filter(e => !e.dismissed || e.installed)
    readonly property var hidden: (found || []).filter(e => e.dismissed && !e.installed)

    function refresh() { kcm.run("detect", ["photon-peripherals", "detect", "--json"]) }
    Component.onCompleted: if (installedTool) refresh()
    Connections {
        target: kcm
        function onFinished(key, ok) { if (key === "install" || key === "dismiss") page.refresh() }
    }
    // Plugging a device in, or an install finishing in its terminal, shows up without a click.
    Timer { interval: 5000; repeat: true; running: page.visible && page.installedTool && !page.working; onTriggered: page.refresh() }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Peripherals")
            subtitle: i18n("Mice, keyboards, headsets, lights and coolers connected now that have an open-source app for their buttons, lighting or battery. Nothing leaves this computer.")
            trailing: P.StatusPill {
                visible: !!page.found
                level: page.shown.length ? "info" : "off"
                text: page.shown.length === 1 ? i18n("1 device with an app") : i18n("%1 devices with an app", page.shown.length)
            }
        }

        QQC2.Label {
            visible: !page.installedTool
            text: i18n("Peripheral detection is not installed (photon-peripherals).")
            color: P.Tokens.warn
        }

        P.Panel {
            title: i18n("Connected now")
            visible: page.installedTool
            QQC2.Label {
                visible: !!page.found && page.shown.length === 0
                text: i18n("Nothing connected needs an extra app. Mice, keyboards and headsets work without one; an app only adds lighting, extra buttons or battery level.")
                color: P.Tokens.text_1
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Repeater {
                model: page.shown
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.brand + "  ·  " + modelData.app
                    hint: modelData.summary
                          + "\n" + i18n("Found: %1", modelData.devices.map(d => d.name || (d.vendor + ":" + d.product)).filter((v, i, a) => a.indexOf(v) === i).join(", "))
                          + (modelData.note ? "\n" + modelData.note : "")
                    P.StatusPill {
                        visible: modelData.installed
                        level: "ok"
                        text: i18n("Installed")
                    }
                    P.PhotonButton {
                        visible: modelData.installed && modelData.desktop.length > 0
                        text: i18n("Open")
                        onClicked: kcm.start(["kstart", "--application", modelData.desktop])
                    }
                    P.PhotonButton {
                        visible: !modelData.installed
                        primary: true
                        text: i18n("Install")
                        enabled: !page.working
                        onClicked: kcm.run("install", ["photon-peripherals", "install", modelData.id])
                    }
                    P.PhotonButton {
                        visible: !modelData.installed
                        text: i18n("Not needed")
                        enabled: !page.working
                        onClicked: kcm.run("dismiss", ["photon-peripherals", "dismiss", modelData.id])
                    }
                }
            }
            QQC2.Label {
                text: i18n("Install opens a terminal window that shows the download and asks for your password.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Not offered again")
            visible: page.hidden.length > 0
            Repeater {
                model: page.hidden
                delegate: P.SettingRow {
                    required property var modelData
                    label: modelData.brand + "  ·  " + modelData.app
                    hint: modelData.summary
                    P.PhotonButton {
                        text: i18n("Offer again")
                        enabled: !page.working
                        onClicked: kcm.run("dismiss", ["photon-peripherals", "undismiss", modelData.id])
                    }
                }
            }
        }

        QQC2.Label {
            visible: !!kcm.results.install && !kcm.results.install.ok && !page.working
            text: kcm.results.install ? (kcm.results.install.err || i18n("Nothing was installed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
