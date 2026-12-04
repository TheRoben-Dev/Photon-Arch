/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-3.0-or-later
*/
// Photon System Status: Control Center's status index on the desktop. Reads
// the same tools as Control Center's System page (photon-update,
// photon-tailscale, photon-ssh, photon-idle; nmcli for the network), every
// five minutes and after a click. Read-only: nothing here asks for a password.
// A line opens its Control Center page.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.photon.desk as D

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // "##key" starts each tool's output
    readonly property string command: "sh -c '"
        + "echo \"##updates\"; photon-update status --json 2>/dev/null; "
        + "echo \"##tailscale\"; photon-tailscale status --json 2>/dev/null; "
        + "echo \"##ssh\"; photon-ssh status 2>/dev/null; "
        + "echo \"##idle\"; photon-idle status --json 2>/dev/null; "
        + "echo \"##net\"; nmcli -t -f NAME,TYPE connection show --active 2>/dev/null; "
        + "echo \"##host\"; cat /proc/sys/kernel/hostname; "
        + "echo \"##release\"; . /etc/os-release; echo \"$VERSION_ID\"; true'"
    property var parts: ({})
    function refresh() { runner.connectSource(command) }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (sourceName, data) => {
            const o = {}
            let key = ""
            for (const line of String(data.stdout || "").split("\n")) {
                const m = line.match(/^##(\w+)$/)
                if (m) { key = m[1]; o[key] = ""; continue }
                if (key) o[key] += line + "\n"
            }
            root.parts = o
            disconnectSource(sourceName)
        }
    }
    P5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: sourceName => disconnectSource(sourceName)
    }
    Timer { interval: 300000; repeat: true; running: true; onTriggered: root.refresh() }
    // after a page was opened, look again once the user is likely done there
    Timer { id: later; interval: 60000; onTriggered: root.refresh() }
    Component.onCompleted: refresh()

    function json(k) { try { return JSON.parse(parts[k] || "") } catch (e) { return null } }
    readonly property var updates: json("updates")
    readonly property var tailscale: json("tailscale")
    readonly property var idle: json("idle")
    readonly property bool sshOn: /server:\s+active/.test(parts.ssh || "")
    readonly property int pending: updates && updates.pending ? updates.pending.total : 0
    readonly property var nets: (parts.net || "").trim().split("\n").filter(l => l && !/:(loopback|bridge|tun|wireguard)$/.test(l))
                                 .map(l => ({ name: l.replace(/\\:/g, "\u0001").split(":")[0].replace(/\u0001/g, ":"), type: l.split(":").pop() }))
    readonly property string host: (parts.host || "").trim()

    readonly property string sentence: {
        if (!updates) return i18n("Reading the system…")
        if (updates.rebootNeeded) return i18n("Restart to finish the last update.")
        if (pending === 1) return i18n("One update waiting. Everything else nominal.")
        if (pending > 1) return i18n("%1 updates waiting. Everything else nominal.", pending)
        return i18n("Up to date. All systems nominal.")
    }
    readonly property var rows: [
        { k: i18n("Updates"), page: "updates", hot: !!updates && updates.rebootNeeded,
          v: !updates ? "—" : updates.rebootNeeded ? i18n("Restart needed") : pending > 0 ? i18n("%1 ready", pending) : i18n("Current") },
        { k: i18n("Network"), page: "network", hot: false,
          v: nets.length === 0 ? i18n("Offline") : nets[0].name + (nets[0].type.indexOf("wireless") >= 0 ? " · " + i18n("Wi-Fi") : "") },
        { k: i18n("Tailscale"), page: "kcm_photon_tailscale", hot: false,
          v: !tailscale || !tailscale.installed ? i18n("Not set up")
             : tailscale.running ? i18n("Connected · %1 online", (tailscale.peers || []).filter(p => p.online).length)
             : tailscale.backend === "NeedsLogin" ? i18n("Signed out") : i18n("Off") },
        { k: i18n("Remote"), page: "remote", hot: false, v: sshOn ? i18n("SSH on") : i18n("SSH off") },
        { k: i18n("Power"), page: "power", hot: false,
          v: idle && idle.profile ? idle.profile : idle && idle.wol && idle.wol.setting === "on" ? i18n("Wake-on-LAN") : "—" }
    ]

    toolTipMainText: sentence

    D.LookWatch {}

    fullRepresentation: D.StatusFace {
        Layout.preferredWidth: 380
        Layout.preferredHeight: 318
        Layout.minimumWidth: 260
        Layout.minimumHeight: 218
        fill: Plasmoid.configuration.plate
        host: root.host.toUpperCase()
        sentence: root.sentence
        channel: root.updates && root.updates.channel ? String(root.updates.channel).toUpperCase() : ""
        version: (root.parts.release || "").trim()
        code: root.host.toUpperCase().replace(/[^A-Z0-9-]/g, "").slice(0, 10)
        rows: root.rows
        onOpen: page => {
            // page ids are fixed above, so they need no quoting; setsid -f
            // returns at once, and the stamp makes each click a new source
            launcher.connectSource("setsid -f photon-control-center " + page + " # " + Date.now())
            later.restart()
        }
    }
}
