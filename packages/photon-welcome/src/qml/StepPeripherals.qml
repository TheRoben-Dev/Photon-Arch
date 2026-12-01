// Peripherals (D-26): apps for the devices connected now. Same backend as the
// Peripherals page in Control Center (photon-peripherals).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    property int rev: 0   // bumped after an install, to look again
    readonly property bool haveTool: rev >= 0 && runner.have("photon-peripherals")
    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var found: (json("detect") || []).filter(e => !e.dismissed || e.installed)
    readonly property bool working: runner.busy.indexOf("perinstall") >= 0
    function refresh() { runner.run("detect", ["photon-peripherals", "detect", "--json"]) }
    onShownChanged: if (shown && haveTool) refresh()
    Timer { interval: 5000; repeat: true; running: step.shown && step.haveTool && !step.working; onTriggered: step.refresh() }

    title: qsTr("Peripherals")
    subtitle: qsTr("Mice, keyboards and headsets work without extra apps. For the ones plugged in now, an open-source app adds lighting, extra buttons or the battery level. Devices you plug in later are offered when they are found.")
    laterText: found.length ? qsTr("Not now") : ""

    Missing {
        visible: !step.haveTool
        pkg: "photon-peripherals"
        what: qsTr("Peripheral detection: finds the apps for your mice, keyboards and headsets")
        onInstalled: { step.rev++; if (step.haveTool) step.refresh() }
    }

    P.Panel {
        title: qsTr("Connected now")
        visible: step.haveTool
        Layout.fillWidth: true
        QQC2.Label {
            visible: !!runner.results.detect && step.found.length === 0
            text: qsTr("Nothing connected needs an extra app.")
            color: P.Tokens.text_1
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        Repeater {
            model: step.found
            delegate: P.SettingRow {
                required property var modelData
                label: modelData.brand + "  ·  " + modelData.app
                hint: modelData.summary + "\n" + qsTr("Found: %1").arg(modelData.devices.map(d => d.name || (d.vendor + ":" + d.product)).filter((v, i, a) => a.indexOf(v) === i).join(", "))
                P.StatusPill { visible: modelData.installed; level: "ok"; text: qsTr("Installed") }
                P.PhotonButton {
                    visible: !modelData.installed
                    primary: true
                    enabled: !step.working
                    text: qsTr("Install")
                    onClicked: runner.run("perinstall", ["photon-peripherals", "install", modelData.id])
                }
            }
        }
        QQC2.Label {
            visible: step.found.length > 0
            text: qsTr("Install opens a terminal window that shows the download and asks for your password.")
            color: P.Tokens.text_1
            font.pixelSize: P.Tokens.fsSm
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
