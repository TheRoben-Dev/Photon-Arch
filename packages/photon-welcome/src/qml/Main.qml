// Photon Welcome: a rail of steps on the left, one step at a time on the
// right, Back and Continue at the bottom. Every step can be left for later;
// Control Center has the same settings.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

QQC2.ApplicationWindow {
    id: win
    width: 1120
    height: 740
    minimumWidth: 860
    minimumHeight: 600
    visible: true
    title: qsTr("Welcome to Photon")
    color: P.Tokens.bg_0

    readonly property var steps: [
        { id: "hello", name: qsTr("Welcome"), page: helloStep },
        { id: "steam", name: qsTr("Steam"), page: steamStep },
        { id: "music", name: qsTr("Apple Music"), page: musicStep },
        { id: "peripherals", name: qsTr("Peripherals"), page: peripheralsStep },
        { id: "remote", name: qsTr("Remote access"), page: remoteStep },
        { id: "computer", name: qsTr("This computer"), page: computerStep },
        { id: "done", name: qsTr("Done"), page: doneStep }
    ]
    property int current: Math.max(0, steps.findIndex(s => s.id === startStep))
    readonly property var step: steps[current].page

    function go(i) { current = Math.max(0, Math.min(steps.length - 1, i)) }
    function finish() { runner.markDone(); Qt.quit() }

    // Keyboard and controller (Steam Input maps the D-pad and A/B to keys).
    Shortcut { sequences: ["Ctrl+Right", "PgDown"]; onActivated: win.go(win.current + 1) }
    Shortcut { sequences: ["Ctrl+Left", "PgUp", "Escape"]; onActivated: win.go(win.current - 1) }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Step rail
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 248
            color: P.Tokens.bg_1
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: P.Tokens.line }
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 4
                Text {
                    text: "PHOTON"
                    color: P.Tokens.primary
                    font.family: P.Tokens.fontDisplay
                    font.weight: Font.Bold
                    font.pixelSize: P.Tokens.fsXl
                    font.letterSpacing: P.Tokens.fsXl * P.Tokens.tracking
                }
                P.SectionLabel { text: "// " + qsTr("setup"); Layout.bottomMargin: 20 }
                Repeater {
                    model: win.steps
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool here: index === win.current
                        readonly property bool past: index < win.current
                        Layout.fillWidth: true
                        implicitHeight: 40
                        Rectangle { visible: parent.here; width: 3; height: parent.height; color: P.Tokens.primary }
                        Rectangle { anchors.fill: parent; visible: parent.here || railMouse.containsMouse; color: P.Tokens.bg_2; opacity: parent.here ? 1 : 0.6; z: -1 }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            spacing: 12
                            Text {
                                text: parent.parent.past ? "✓" : String(index + 1).padStart(2, "0")
                                color: parent.parent.past ? P.Tokens.ok : parent.parent.here ? P.Tokens.primary : P.Tokens.text_1
                                font.family: P.Tokens.fontMono
                                font.pixelSize: P.Tokens.fsSm
                                Layout.preferredWidth: 20
                            }
                            Text {
                                text: modelData.name
                                color: parent.parent.here ? P.Tokens.text_0 : P.Tokens.text_1
                                font.family: P.Tokens.fontDisplay
                                font.weight: Font.DemiBold
                                font.pixelSize: P.Tokens.fsLg
                                Layout.fillWidth: true
                            }
                        }
                        MouseArea { id: railMouse; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(index) }
                    }
                }
                Item { Layout.fillHeight: true }
                Text {
                    text: qsTr("Everything here can be changed later in Control Center.")
                    color: P.Tokens.text_1
                    font.pixelSize: P.Tokens.fsSm
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // The step and the buttons
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            StackLayout {
                id: pages
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: win.current
                StepHello { id: helloStep }
                StepSteam { id: steamStep }
                StepMusic { id: musicStep }
                StepPeripherals { id: peripheralsStep }
                StepRemote { id: remoteStep }
                StepComputer { id: computerStep }
                StepDone { id: doneStep; onFinish: win.finish() }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: P.Tokens.line }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 24
                Layout.topMargin: 16
                Layout.bottomMargin: 16
                spacing: 12
                P.PhotonButton {
                    text: qsTr("Back")
                    visible: win.current > 0
                    onClicked: win.go(win.current - 1)
                }
                Item { Layout.fillWidth: true }
                P.PhotonButton {
                    visible: win.step.laterText.length > 0 && win.current < win.steps.length - 1
                    text: win.step.laterText
                    onClicked: win.go(win.current + 1)
                }
                P.PhotonButton {
                    id: next
                    primary: true
                    focus: true
                    text: win.current === win.steps.length - 1 ? qsTr("Finish") : win.step.nextText
                    onClicked: win.current === win.steps.length - 1 ? win.finish() : win.go(win.current + 1)
                }
            }
        }
    }
}
