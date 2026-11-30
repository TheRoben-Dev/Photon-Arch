// Control Center overview: the state of the computer at a glance. Each tile
// reads one Photon tool through `runner` and opens its section on click.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.bg_0

    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    function text(key) {
        const r = runner.results[key]
        return r && r.ok ? r.out : ""
    }
    function refresh() {
        runner.run("updates", ["photon-update", "status", "--json"])
        runner.run("airplay", ["photon-airplay", "status", "--json"])
        runner.run("ssh", ["photon-ssh", "status"])
        runner.run("gaming", ["photon-gamemode", "status", "--json"])
        runner.run("idle", ["photon-idle", "status", "--json"])
    }
    Component.onCompleted: refresh()
    Timer { interval: 30000; running: root.visible; repeat: true; onTriggered: root.refresh() }

    readonly property var updates: json("updates")
    readonly property var airplay: json("airplay")
    readonly property var gaming: json("gaming")
    readonly property var idle: json("idle")
    readonly property string sshText: text("ssh")
    readonly property bool sshOn: /server:\s+active/.test(sshText)
    readonly property var osRelease: {
        const out = {}
        for (const line of runner.readFile("/etc/os-release").split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) out[m[1]] = m[3]
        }
        return out
    }
    readonly property string kernel: runner.readFile("/proc/sys/kernel/osrelease").trim()
    readonly property var homeNets: airplay && airplay.networks ? airplay.networks : []
    readonly property bool onHome: homeNets.length > 0 && homeNets.every(n => n.home)

    QQC2.ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

        ColumnLayout {
            width: parent.width
            spacing: 18

            Item { Layout.preferredHeight: 10 }

            P.Hero {
                Layout.leftMargin: 28
                Layout.rightMargin: 28
                title: root.osRelease.PRETTY_NAME || qsTr("Photon Orchestrator")
                subtitle: qsTr("Every setting in one place. Pick a section on the left, or start from what needs a look below.")
                trailing: P.PhotonButton {
                    text: qsTr("Refresh")
                    onClicked: root.refresh()
                }
            }

            GridLayout {
                Layout.leftMargin: 28
                Layout.rightMargin: 28
                Layout.fillWidth: true
                columns: root.width > 1100 ? 3 : 2
                columnSpacing: 14
                rowSpacing: 14

                Tile {
                    title: qsTr("Updates")
                    readonly property int pending: root.updates && root.updates.pending ? root.updates.pending.total : 0
                    value: !root.updates ? qsTr("Checking…")
                         : pending === 1 ? qsTr("1 update ready") : pending > 1 ? qsTr("%1 updates ready").arg(pending) : qsTr("Up to date")
                    hint: root.updates ? qsTr("Channel: %1").arg(root.updates.channel)
                                         + (root.updates.rebootNeeded ? qsTr(" · restart to finish the last update") : "")
                                       : ""
                    pill: !root.updates ? "" : pending > 0 ? qsTr("Ready") : qsTr("Current")
                    level: pending > 0 ? "info" : "ok"
                    onClicked: cc.open("updates")
                }
                Tile {
                    title: qsTr("Network")
                    value: root.homeNets.length === 0 ? qsTr("Not connected") : root.homeNets.map(n => n.name).join(", ")
                    hint: root.homeNets.length === 0 ? "" : root.onHome
                          ? qsTr("Home network: AirPlay and remote access can reach this computer.")
                          : qsTr("Not a home network: this computer is closed to other devices.")
                    pill: root.homeNets.length === 0 ? "" : root.onHome ? qsTr("Home") : qsTr("Public")
                    level: root.onHome ? "ok" : "warn"
                    onClicked: cc.open("network")
                }
                Tile {
                    title: qsTr("AirPlay")
                    readonly property bool live: !!root.airplay && (root.airplay.audioState === "active" || root.airplay.screenState === "active")
                    value: root.airplay ? (root.airplay.name || qsTr("AirPlay")) : qsTr("Not installed")
                    hint: live ? qsTr("iPhone, iPad and Mac can play and mirror here.") : qsTr("Receiving is off.")
                    pill: root.airplay ? (live ? qsTr("Visible") : qsTr("Off")) : ""
                    level: live ? "ok" : "off"
                    accent: P.Tokens.secondary
                    onClicked: cc.open("airplay")
                }
                Tile {
                    title: qsTr("Remote access")
                    value: root.sshOn ? qsTr("SSH is on") : qsTr("SSH is off")
                    hint: root.sshOn ? qsTr("Reachable from the home network only.") : qsTr("Nobody can log in to this computer over the network.")
                    pill: root.sshText.length ? (root.sshOn ? qsTr("On") : qsTr("Off")) : ""
                    level: root.sshOn ? "info" : "off"
                    onClicked: cc.open("remote")
                }
                Tile {
                    title: qsTr("Gaming")
                    value: !root.gaming ? qsTr("Game Mode") : root.gaming.boot === "game" ? qsTr("Starts in Game Mode") : qsTr("Starts on the desktop")
                    hint: root.gaming ? qsTr("Decky Loader: %1 · HDR: %2").arg(root.gaming.decky).arg(root.gaming.hdr ? root.gaming.hdr.effective : "?") : ""
                    pill: root.gaming && root.gaming.now === "game" ? qsTr("In Game Mode") : ""
                    level: "info"
                    accent: P.Tokens.secondary
                    onClicked: cc.open("gaming")
                }
                Tile {
                    title: qsTr("Power")
                    value: root.idle ? (root.idle.profile ? qsTr("Profile: %1").arg(root.idle.profile) : qsTr("Idle Node")) : qsTr("Power")
                    hint: root.idle && root.idle.wol ? (root.idle.wol.setting === "on" ? qsTr("Wake-on-LAN is on.") : qsTr("Wake-on-LAN is off.")) : ""
                    pill: ""
                    onClicked: cc.open("power")
                }
                Tile {
                    title: qsTr("About")
                    value: root.osRelease.VERSION_ID ? qsTr("Version %1").arg(root.osRelease.VERSION_ID) : (root.osRelease.NAME || "")
                    hint: qsTr("Linux %1").arg(root.kernel)
                    onClicked: cc.open("about")
                }
            }
            Item { Layout.preferredHeight: 20 }
        }
    }
}
