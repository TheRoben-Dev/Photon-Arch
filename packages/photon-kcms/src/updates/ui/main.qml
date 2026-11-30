// Updates and channel (D-24): what is waiting, installing it, the update
// channel, and what changed. Backend: photon-update.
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
    readonly property var hist: json("history") || []
    readonly property bool checking: kcm.busy.indexOf("status") >= 0
    readonly property int total: st ? st.pending.total : 0
    property string wantedChannel: ""

    function refresh(fresh) {
        kcm.run("status", ["photon-update", fresh ? "check" : "status", "--json"])
        kcm.run("history", ["photon-update", "history", "--json"])
    }
    Component.onCompleted: refresh(false)
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "channel") page.refresh(true)
        }
    }
    // After "Install" runs in its terminal, notice the result without a click.
    Timer { interval: 15000; repeat: true; running: page.visible; onTriggered: page.refresh(false) }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("Updates")
            subtitle: i18n("Photon and its apps update together from one place. Every update takes a snapshot first, so you can go back.")
            trailing: P.StatusPill {
                level: !page.st ? "off" : page.total > 0 ? "info" : "ok"
                text: page.checking ? i18n("Checking") : !page.st ? i18n("Unknown") : page.total > 0 ? i18n("%1 waiting", page.total) : i18n("Up to date")
            }
        }

        QQC2.Label {
            visible: !kcm.have("photon-update")
            text: i18n("The updates tool is not installed (photon-update, in photon-control-center).")
            color: P.Tokens.warn
        }

        P.Panel {
            title: i18n("Restart needed")
            accent: P.Tokens.warn
            active: true
            visible: !!page.st && page.st.rebootNeeded
            P.SettingRow {
                label: i18n("A new kernel is installed")
                hint: i18n("Restart to start using it. Until then, some devices plugged in now may not work.")
                P.PhotonButton { text: i18n("Restart"); onClicked: kcm.start(["dbus-send", "--session", "--type=method_call", "--dest=org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt.promptReboot"]) }
            }
        }

        P.Panel {
            title: i18n("Waiting to install")
            active: page.total > 0
            P.SettingRow {
                label: !page.st ? i18n("Checking for updates…")
                     : page.total === 0 ? i18n("Everything is up to date")
                     : page.total === 1 ? i18n("1 update is ready") : i18n("%1 updates are ready", page.total)
                hint: !page.st ? "" : (page.st.pending.photon > 0 ? i18n("%1 from Photon. ", page.st.pending.photon) : "")
                      + (page.st.checked ? i18n("Checked %1.", page.st.checked.replace("T", " ").slice(0, 16)) : "")
                P.PhotonButton {
                    text: page.checking ? i18n("Checking…") : i18n("Check now")
                    enabled: !page.checking
                    onClicked: page.refresh(true)
                }
                P.PhotonButton {
                    primary: true
                    text: i18n("Install")
                    enabled: page.total > 0
                    onClicked: kcm.start(["photon-update", "install"])
                }
            }
            QQC2.Label {
                visible: !!page.st && page.st.error.length > 0
                text: page.st ? page.st.error : ""
                color: P.Tokens.warn
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Repeater {
                model: page.st ? page.st.pending.packages.slice(0, 60) : []
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: modelData.name
                        color: P.Tokens.text_0
                        font.family: P.Tokens.fontMono
                        font.pixelSize: P.Tokens.fsSm
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    P.StatusPill { visible: modelData.photon; level: "info"; text: "photon" }
                    Text {
                        text: modelData.from + "  →  " + modelData.to
                        color: P.Tokens.text_1
                        font.family: P.Tokens.fontMono
                        font.pixelSize: P.Tokens.fsSm
                    }
                }
            }
            QQC2.Label {
                visible: !!page.st && page.st.pending.packages.length > 60
                text: i18n("…and %1 more.", page.st ? page.st.pending.packages.length - 60 : 0)
                color: P.Tokens.text_1
            }
            QQC2.Label {
                text: i18n("Install opens a terminal window: pacman shows what it does there and asks before anything unusual. Flatpak apps update right after.")
                color: P.Tokens.text_1
                font.pixelSize: P.Tokens.fsSm
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Update channel")
            readonly property var descriptions: ({
                "stable": i18n("Tested releases. Recommended."),
                "testing": i18n("The next release a few days early. Things may break, and you can go back."),
                "dev": i18n("Every change as it is made, for Photon's developers.")
            })
            id: channelPanel
            Repeater {
                model: page.st ? page.st.channels : []
                delegate: P.SettingRow {
                    required property string modelData
                    label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                    hint: channelPanel.descriptions[modelData] || ""
                    P.StatusPill { visible: page.st && page.st.channel === modelData; level: "ok"; text: i18n("Current") }
                    P.PhotonButton {
                        visible: page.st && page.st.channel !== modelData
                        enabled: kcm.busy.indexOf("channel") < 0
                        text: i18n("Switch")
                        onClicked: { page.wantedChannel = modelData; confirm.open() }
                    }
                }
            }
            QQC2.Label {
                visible: kcm.results.channel !== undefined && !kcm.results.channel.ok && kcm.busy.indexOf("channel") < 0
                text: kcm.results.channel ? (kcm.results.channel.err || i18n("The channel was not changed.")) : ""
                color: P.Tokens.danger
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        P.Panel {
            title: i18n("Recent changes")
            visible: page.hist.length > 0
            Repeater {
                model: page.hist.slice(0, 8)
                delegate: P.SettingRow {
                    required property var modelData
                    label: (modelData.full ? i18n("Full update") : i18n("Software change")) + " · " + modelData.at.replace("T", " ").slice(0, 16)
                    hint: i18n("%1 updated, %2 installed, %3 removed", modelData.upgraded, modelData.installed, modelData.removed)
                          + (modelData.packages.length ? ": " + modelData.packages.slice(0, 8).join(", ") + (modelData.packages.length > 8 ? "…" : "") : "")
                }
            }
        }

        P.Panel {
            title: i18n("Going back")
            P.SettingRow {
                label: i18n("Undo an update")
                hint: i18n("Before each update Photon takes a snapshot of the system. If something breaks, restart, choose \"Snapshots\" in the boot menu and pick the one from before the update. Photon then asks whether to keep it.")
            }
        }
    }

    QQC2.Dialog {
        id: confirm
        anchors.centerIn: parent
        modal: true
        title: i18n("Switch to %1?", page.wantedChannel)
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label {
            width: 420
            wrapMode: Text.WordWrap
            text: page.wantedChannel === "stable"
                  ? i18n("Packages newer than stable stay until stable catches up. Your password is needed.")
                  : i18n("Updates from %1 arrive before they are fully tested. You can switch back at any time. Your password is needed.", page.wantedChannel)
        }
        onAccepted: kcm.run("channel", ["photon-update", "channel", page.wantedChannel])
    }
}
