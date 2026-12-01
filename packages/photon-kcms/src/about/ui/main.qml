// About this computer: Photon version and channel, hardware, and a report
// to copy into a bug report or a message.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.photon.ui as P

KCM.SimpleKCM {
    id: page

    function kv(text) {
        const o = {}
        for (const line of text.split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) o[m[1]] = m[3]
        }
        return o
    }
    function out(key) { const r = kcm.results[key]; return r && r.ok ? r.out.trim() : "" }

    readonly property var os: kv(kcm.readFile("/etc/os-release"))
    readonly property string kernel: kcm.readFile("/proc/sys/kernel/osrelease").trim()
    readonly property string cpu: {
        const m = kcm.readFile("/proc/cpuinfo").match(/^model name\s*:\s*(.*)$/m)
        return m ? m[1].replace(/\s+/g, " ") : ""
    }
    readonly property int threads: (kcm.readFile("/proc/cpuinfo").match(/^processor\s*:/mg) || []).length
    readonly property string memory: {
        const m = kcm.readFile("/proc/meminfo").match(/^MemTotal:\s*(\d+)/m)
        return m ? (Math.round(parseInt(m[1]) / 1048576 * 10) / 10) + " GiB" : ""
    }
    readonly property var gpus: out("gpu").split("\n").filter(l => /VGA|3D|Display/.test(l)).map(l => l.replace(/^.*?(VGA compatible controller|3D controller|Display controller):\s*/, ""))
    readonly property string secureBoot: {
        const r = out("sb")
        return r.indexOf("enabled") >= 0 ? i18n("On") : r.indexOf("disabled") >= 0 ? i18n("Off") : i18n("Unknown")
    }
    readonly property var rows: [
        [i18n("System"), (os.PRETTY_NAME || "Photon Orchestrator") + (os.VERSION_ID ? " " + os.VERSION_ID : "")],
        [i18n("Update channel"), out("channel") || i18n("unknown")],
        [i18n("Computer name"), out("host")],
        [i18n("Desktop"), out("plasma").replace("plasmashell ", "Plasma ")],
        [i18n("Kernel"), kernel],
        [i18n("Processor"), cpu + (threads ? " · " + i18n("%1 threads", threads) : "")],
        [i18n("Memory"), memory],
        [i18n("Graphics"), gpus.join("\n")],
        [i18n("Secure Boot"), secureBoot],
    ]
    function report() {
        return rows.map(r => r[0] + ": " + r[1].split("\n").join("; ")).join("\n")
    }

    Component.onCompleted: {
        kcm.run("channel", ["photon-channel", "get"])
        kcm.run("host", ["hostname"])
        kcm.run("plasma", ["plasmashell", "--version"])
        kcm.run("gpu", ["lspci"])
        kcm.run("sb", ["bootctl", "status", "--no-pager"])
    }

    background: Rectangle { color: P.Tokens.bg_0 }

    ColumnLayout {
        width: parent.width
        spacing: 16

        P.Hero {
            title: page.os.NAME || "Photon Orchestrator"
            subtitle: i18n("Version %1, on the %2 channel.", page.os.VERSION_ID || "?", page.out("channel") || "?")
            trailing: P.PhotonButton {
                text: copied.running ? i18n("Copied") : i18n("Copy report")
                onClicked: { kcm.copyText(page.report()); copied.restart() }
                Timer { id: copied; interval: 2000 }
            }
        }

        P.Panel {
            title: i18n("This computer")
            Repeater {
                model: page.rows
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 16
                    visible: modelData[1].length > 0
                    P.SectionLabel {
                        text: modelData[0]
                        Layout.preferredWidth: 160
                        Layout.alignment: Qt.AlignTop
                    }
                    Text {
                        text: modelData[1]
                        color: P.Tokens.text_0
                        font.pixelSize: P.Tokens.fsMd + 1
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }

        P.Panel {
            title: i18n("Help")
            P.SettingRow {
                label: i18n("Report a problem")
                hint: i18n("Copy the report above and include it, with what you did and what happened.")
                P.PhotonButton {
                    text: i18n("Open issues")
                    onClicked: Qt.openUrlExternally(page.os.BUG_REPORT_URL || "https://github.com/TheRoben-Dev/Photon-Arch/issues")
                }
            }
        }
    }
}
