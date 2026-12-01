// This computer: its name (the network, AirPlay, Nightgrid) and the update
// channel. Backends: hostnamectl (polkit asks for the password),
// photon-airplay apply (advertise the new name), photon-update channel.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Step {
    id: step
    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    readonly property var upd: json("upd")
    readonly property string host: runner.results.host && runner.results.host.ok ? runner.results.host.out.trim() : ""
    readonly property bool working: runner.busy.length > 0
    property var pending: []
    readonly property var descriptions: ({
        "stable": qsTr("Tested releases. Recommended."),
        "testing": qsTr("The next release a few days early. Things may break, and every update can be undone."),
        "dev": qsTr("Every change as it is made, for Photon's developers.")
    })
    function refresh() {
        runner.run("host", ["hostnamectl", "hostname", "--pretty"])
        if (runner.have("photon-update")) runner.run("upd", ["photon-update", "status", "--json"])
    }
    function act(key, argv) { pending = pending.concat([key]); runner.run(key, argv) }
    onShownChanged: if (shown) refresh()
    Connections {
        target: runner
        function onResultsChanged() {
            const left = step.pending.filter(k => runner.busy.indexOf(k) >= 0)
            if (left.length === step.pending.length) return
            const finished = step.pending.filter(k => left.indexOf(k) < 0)
            step.pending = left
            if (finished.indexOf("rename") >= 0 && runner.results.rename.ok && runner.have("photon-airplay"))
                runner.run("airplay", ["photon-airplay", "apply"])
            step.refresh()
        }
    }

    title: qsTr("This computer")
    subtitle: qsTr("Its name, as your other devices see it, and how early it gets updates.")

    P.Panel {
        title: qsTr("Name")
        Layout.fillWidth: true
        P.SettingRow {
            label: qsTr("Computer name")
            hint: qsTr("Shown on your network, as the AirPlay speaker and screen on your iPhone and Mac, and in Nightgrid. Now: %1").arg(step.host || "…")
        }
        RowLayout {
            Layout.fillWidth: true
            QQC2.TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: step.host || qsTr("For example: Living Room PC")
                maximumLength: 50
            }
            P.PhotonButton {
                primary: true
                text: qsTr("Rename")
                enabled: nameField.text.trim().length > 0 && nameField.text.trim() !== step.host && !step.working
                onClicked: step.act("rename", ["hostnamectl", "hostname", nameField.text.trim()])
            }
        }
        QQC2.Label {
            visible: !!runner.results.rename && !step.working
            text: runner.results.rename ? (runner.results.rename.ok ? qsTr("Renamed.") : (runner.results.rename.err || qsTr("The name was not changed."))) : ""
            color: runner.results.rename && runner.results.rename.ok ? P.Tokens.ok : P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    P.Panel {
        title: qsTr("Update channel")
        visible: !!step.upd
        Layout.fillWidth: true
        Repeater {
            model: step.upd ? step.upd.channels : []
            delegate: P.SettingRow {
                required property string modelData
                label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                hint: step.descriptions[modelData] || ""
                P.StatusPill { visible: step.upd.channel === modelData; level: "ok"; text: qsTr("Current") }
                P.PhotonButton {
                    visible: step.upd.channel !== modelData
                    enabled: !step.working
                    text: qsTr("Switch")
                    onClicked: step.act("channel", ["photon-update", "channel", modelData])
                }
            }
        }
        QQC2.Label {
            text: qsTr("Switching asks for your password. Before every update Photon takes a snapshot, so an update can be undone from the boot menu.")
            color: P.Tokens.text_1
            font.pixelSize: P.Tokens.fsSm
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        QQC2.Label {
            visible: !!runner.results.channel && !runner.results.channel.ok && !step.working
            text: runner.results.channel ? (runner.results.channel.err || qsTr("The channel was not changed.")) : ""
            color: P.Tokens.danger
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
