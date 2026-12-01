// Shown on a step whose Photon tool is not installed: says what is missing
// and installs it (pacman through pkexec, which asks for the password).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

P.Panel {
    id: box
    property string pkg            // package to install
    property string what           // what it brings, in words
    signal installed()
    readonly property string key: "install-" + pkg
    readonly property bool working: runner.busy.indexOf(key) >= 0
    property bool asked: false

    title: qsTr("Not installed yet")
    accent: P.Tokens.warn
    active: true
    Layout.fillWidth: true

    P.SettingRow {
        label: box.what
        hint: qsTr("Comes in the package %1. Installing asks for your password.").arg(box.pkg)
        P.PhotonButton {
            primary: true
            enabled: !box.working
            text: box.working ? qsTr("Installing…") : qsTr("Install")
            onClicked: { box.asked = true; runner.run(box.key, ["pkexec", "pacman", "-S", "--needed", "--noconfirm", box.pkg]) }
        }
    }
    QQC2.Label {
        readonly property var r: runner.results[box.key]
        visible: box.asked && !box.working && !!r && !r.ok
        text: r ? qsTr("It was not installed: %1").arg((r.err || "").split("\n").slice(-3).join(" ") || qsTr("cancelled")) : ""
        color: P.Tokens.danger
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    Connections {
        target: runner
        function onResultsChanged() {
            const r = runner.results[box.key]
            if (box.asked && !box.working && r && r.ok) { box.asked = false; box.installed() }
        }
    }
}
