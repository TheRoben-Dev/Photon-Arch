// Control Center's System page, the dossier. Adapted from Ryoku's Profile page
// (photon-meridian, ryoku/hub/quickshell/pages/ProfilePage.qml,
// GPL-3.0-or-later): the identity set big on the left, the machine's live
// vitals as callouts with leader lines pinned to a hero, the dossier
// small-print at the foot, kinetic ghost words dissolving through a dither,
// a marginalia spine. Photon's hero is its own dot-matrix photon field, not
// Ryoku's bust. Read-only: nothing here asks for a password.
// `cc` is the window (open()); `runner` runs tools and reads files.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.photon.ui as P

Rectangle {
    id: root
    color: P.Tokens.paper
    clip: true

    // ── data ────────────────────────────────────────────────────────────────
    function json(key) {
        const r = runner.results[key]
        if (!r || !r.ok) return null
        try { return JSON.parse(r.out) } catch (e) { return null }
    }
    function out(key) {
        const r = runner.results[key]
        return r && r.ok ? r.out : ""
    }
    function refresh() {
        runner.run("updates", ["photon-update", "status", "--json"])
        runner.run("airplay", ["photon-airplay", "status", "--json"])
        runner.run("ssh", ["photon-ssh", "status"])
        runner.run("gaming", ["photon-gamemode", "status", "--json"])
        runner.run("idle", ["photon-idle", "status", "--json"])
        runner.run("df", ["df", "-B1", "--output=size,used", "/"])
    }
    Component.onCompleted: {
        refresh()
        // once: where the sensors are, what is installed, when this system was born
        runner.run("probe", ["sh", "-c",
            "for d in /sys/class/hwmon/hwmon*; do case $(cat $d/name 2>/dev/null) in k10temp|coretemp|zenpower|cpu_thermal) echo cpu=$d/temp1_input; break;; esac; done; " +
            "for c in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r $c ] && { echo gpu=$c; break; }; done; " +
            "command -v nvidia-smi >/dev/null && echo nvidia=1; " +
            "echo pkgs=$(pacman -Qq 2>/dev/null | wc -l); echo explicit=$(pacman -Qqe 2>/dev/null | wc -l); " +
            "echo born=$(head -c 12 /var/log/pacman.log 2>/dev/null | tr -dc 0-9-); " +
            "echo plasma=$(plasmashell --version 2>/dev/null | awk '{print $2}')"])
        sample()
    }
    Timer { interval: 30000; running: root.visible; repeat: true; onTriggered: root.refresh() }

    readonly property var probe: {
        const o = {}
        for (const l of root.out("probe").split("\n")) {
            const i = l.indexOf("=")
            if (i > 0) o[l.slice(0, i)] = l.slice(i + 1).trim()
        }
        return o
    }
    readonly property var updates: json("updates")
    readonly property var airplay: json("airplay")
    readonly property var gaming: json("gaming")
    readonly property var idle: json("idle")
    readonly property bool sshOn: /server:\s+active/.test(out("ssh"))
    readonly property var osRelease: {
        const o = {}
        for (const line of runner.readFile("/etc/os-release").split("\n")) {
            const m = line.match(/^([A-Z_]+)=("?)(.*)\2$/)
            if (m) o[m[1]] = m[3]
        }
        return o
    }
    readonly property string host: runner.readFile("/proc/sys/kernel/hostname").trim() || "photon"
    readonly property string user: runner.env("USER") || "photon"
    readonly property string kernel: runner.readFile("/proc/sys/kernel/osrelease").trim()
    readonly property int pending: updates && updates.pending ? updates.pending.total : 0
    readonly property var homeNets: airplay && airplay.networks ? airplay.networks : []
    readonly property bool onHome: homeNets.length > 0 && homeNets.every(n => n.home)
    readonly property var disk: {
        const l = out("df").trim().split("\n")
        const p = l.length > 1 ? l[1].trim().split(/\s+/) : []
        return p.length === 2 ? { size: +p[0], used: +p[1] } : null
    }
    readonly property int edition: {
        const id = runner.readFile("/etc/machine-id").trim()
        return id.length >= 8 ? parseInt(id.slice(0, 8), 16) % 10000 : 1
    }
    readonly property string barcodeText: (host.toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 8)
                                           + "-" + (probe.born || "").replace(/-/g, "").slice(2, 8))
    readonly property string status: {
        if (updates && updates.rebootNeeded) return qsTr("Restart to finish the last update.")
        if (pending > 0) return pending === 1 ? qsTr("One update waiting. Everything else nominal.")
                                              : qsTr("%1 updates waiting. Everything else nominal.").arg(pending)
        return qsTr("Up to date. All systems nominal.")
    }

    // ── live telemetry, sampled at Tokens.telemetryInterval while visible ────
    property real cpu: 0
    property real cpuTemp: NaN
    property real gpu: NaN
    property real gpuTemp: NaN
    property string gpuName: ""
    property real memUsed: 0
    property real memTotal: 1
    property real rx: 0
    property real tx: 0
    property real load: 0
    property real uptime: 0
    property string clock: ""
    property var _cpuPrev: null
    property var _netPrev: null
    property int _tick: 0

    function sample() {
        const now = Date.now()
        clock = Qt.formatTime(new Date(), "HH:mm")
        const st = runner.readFile("/proc/stat").split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        if (st.length >= 4) {
            const idle = st[3] + (st[4] || 0), total = st.reduce((a, b) => a + b, 0)
            if (_cpuPrev) cpu = Math.max(0, Math.min(1, 1 - (idle - _cpuPrev.idle) / Math.max(1, total - _cpuPrev.total)))
            _cpuPrev = { idle: idle, total: total }
        }
        if (probe.cpu) cpuTemp = parseInt(runner.readFile(probe.cpu)) / 1000
        const mi = {}
        for (const l of runner.readFile("/proc/meminfo").split("\n")) {
            const m = l.match(/^(\w+):\s+(\d+)/)
            if (m) mi[m[1]] = +m[2] * 1024
        }
        if (mi.MemTotal) { memTotal = mi.MemTotal; memUsed = mi.MemTotal - (mi.MemAvailable || 0) }
        let r = 0, t = 0
        for (const l of runner.readFile("/proc/net/dev").split("\n").slice(2)) {
            const m = l.trim().match(/^([^:]+):\s*(.*)$/)
            if (!m || m[1] === "lo" || /^(veth|docker|br-|virbr)/.test(m[1])) continue
            const f = m[2].split(/\s+/).map(Number)
            r += f[0]; t += f[8]
        }
        if (_netPrev) {
            const dt = Math.max(0.2, (now - _netPrev.at) / 1000)
            rx = Math.max(0, (r - _netPrev.r) / dt); tx = Math.max(0, (t - _netPrev.t) / dt)
        }
        _netPrev = { r: r, t: t, at: now }
        load = parseFloat(runner.readFile("/proc/loadavg")) || 0
        uptime = parseFloat(runner.readFile("/proc/uptime")) || 0
        if (probe.gpu) gpu = parseInt(runner.readFile(probe.gpu)) / 100
        if (probe.nvidia && _tick % 3 === 0)
            runner.run("nvidia", ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,name", "--format=csv,noheader,nounits"])
        _tick++
        trace.push(Math.min(1, load / 8))
    }
    Timer {
        interval: P.Tokens.telemetryInterval
        running: root.visible
        repeat: true
        onTriggered: root.sample()
    }
    Connections {
        target: runner
        function onResultsChanged() {
            const n = root.out("nvidia").split(",").map(s => s.trim())
            if (n.length >= 3) { root.gpu = +n[0] / 100; root.gpuTemp = +n[1]; root.gpuName = n[2] }
        }
    }

    function rate(b) {
        if (b >= 1e9) return (b / 1e9).toFixed(1) + " GB/s"
        if (b >= 1e6) return (b / 1e6).toFixed(1) + " MB/s"
        if (b >= 1e3) return (b / 1e3).toFixed(0) + " kB/s"
        return b.toFixed(0) + " B/s"
    }
    function gb(b) { return (b / 1073741824).toFixed(b > 107374182400 ? 0 : 1) }
    function since(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        return (d > 0 ? d + "d " : "") + h + "h " + (m < 10 ? "0" : "") + m + "m"
    }

    // ── layout ──────────────────────────────────────────────────────────────
    readonly property real m: P.Tokens.s6 + P.Tokens.s3          // outer margin
    readonly property real colW: Math.min(360, width * 0.34)       // the dossier column

    // the hero: Photon's field, right of the dossier
    P.PhotonField {
        id: field
        x: root.colW + root.m * 2
        y: 0
        width: root.width - x
        height: root.height
        radius: Math.min(width * 0.19, height * 0.19)
        cx: width * 0.44
        cy: height * 0.54
        rayLength: 1.7
        running: root.visible
    }

    // Kinetic ghost words: the life of a photon, dissolving one into the next
    // through 1-bit Bayer cells, behind the identity.
    Item {
        id: kinetic
        x: root.m + 40
        y: P.Tokens.s1
        width: Math.min(820, root.width - x)
        height: 180
        readonly property var words: [qsTr("EMIT"), qsTr("TRAVEL"), qsTr("REFRACT"), qsTr("ARRIVE"), qsTr("REST")]
        property int idx: 0
        property real mix: 0
        Text {
            id: epithet
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: kinetic.words[kinetic.idx]
            color: Qt.rgba(P.Tokens.ink.r, P.Tokens.ink.g, P.Tokens.ink.b, 0.11)
            opacity: 1 - kinetic.mix
            font.family: P.Tokens.display
            font.pixelSize: 200
            transform: Scale {
                origin.x: 0; origin.y: epithet.height / 2
                xScale: 1 + 0.1 * Math.sin(kinetic.mix * Math.PI)
                yScale: 1 - 0.07 * Math.sin(kinetic.mix * Math.PI)
            }
        }
        Canvas {
            anchors.left: epithet.left
            anchors.verticalCenter: epithet.verticalCenter
            width: Math.ceil(epithet.implicitWidth) + 6
            height: 150
            property real m: kinetic.mix
            onMChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                g.reset()
                if (m < 0.02) return
                const cell = 10, cols = Math.ceil(width / cell), rows = Math.ceil(height / cell)
                const bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
                g.fillStyle = Qt.rgba(P.Tokens.ink.r, P.Tokens.ink.g, P.Tokens.ink.b, 0.16)
                for (let gy = 0; gy < rows; gy++) {
                    const thr = m * (0.3 + 0.7 * Math.sin((gy + 0.5) / rows * Math.PI))
                    for (let gx = 0; gx < cols; gx++)
                        if ((bayer[gy % 4][gx % 4] + 0.5) / 16 < thr) g.fillRect(gx * cell, gy * cell, cell - 1, cell - 1)
                }
            }
        }
        SequentialAnimation {
            running: root.visible
            loops: Animation.Infinite
            PauseAnimation { duration: 2600 }
            NumberAnimation { target: kinetic; property: "mix"; from: 0; to: 1; duration: 240; easing.type: Easing.InQuad }
            ScriptAction { script: kinetic.idx = (kinetic.idx + 1) % kinetic.words.length }
            NumberAnimation { target: kinetic; property: "mix"; from: 1; to: 0; duration: 240; easing.type: Easing.OutQuad }
        }
    }

    // Marginalia spine, on the right edge
    Text {
        x: root.width - P.Tokens.s4 - width / 2 - height / 2
        y: root.height / 2 - height / 2
        rotation: -90
        text: ("PHOTON ORCHESTRATOR · " + (root.osRelease.VERSION_ID || root.osRelease.BUILD_ID || "rolling")
               + " · KERNEL " + root.kernel.split("-")[0] + " · LIGHT ON BLACK").toUpperCase()
        color: P.Tokens.inkFaint
        font.family: P.Tokens.mono
        font.pixelSize: P.Tokens.fTiny
        font.letterSpacing: P.Tokens.trackMark
    }

    // Corner chips, top right
    Row {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: P.Tokens.s6
        anchors.topMargin: P.Tokens.s5
        spacing: P.Tokens.s2
        P.PhotonButton { text: qsTr("Files"); onClicked: runner.start(["dolphin"]) }
        P.PhotonButton {
            text: root.pending > 0 ? qsTr("Updates · %1").arg(root.pending) : qsTr("Updates")
            primary: root.pending > 0
            onClicked: cc.open("updates")
        }
        P.PhotonButton { text: qsTr("About"); onClicked: cc.open("about") }
    }

    // ── LEFT: identity ──────────────────────────────────────────────────────
    Column {
        id: head
        x: root.m
        y: P.Tokens.s6 * 2
        width: root.colW
        spacing: P.Tokens.s3
        Row {
            height: P.Tokens.s5
            spacing: P.Tokens.s2
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; color: P.Tokens.inkDim }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "·  " + qsTr("SYSTEM DOSSIER") + "  ·  01"
                color: P.Tokens.inkMuted
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fTiny
                font.letterSpacing: P.Tokens.trackMark
            }
        }
        Text {
            width: Math.min(560, root.width - root.m * 2)
            text: root.host
            color: P.Tokens.ink
            font.family: P.Tokens.display
            font.pixelSize: 96
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 30
            lineHeight: 0.9
        }
        Text {
            text: "@" + root.user + "   ·   " + root.clock
            color: P.Tokens.inkMuted
            font.family: P.Tokens.mono
            font.pixelSize: P.Tokens.fSmall
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.status
            color: root.updates && root.updates.rebootNeeded ? P.Tokens.signal : P.Tokens.inkDim
            font.family: P.Tokens.display
            font.italic: true
            font.pixelSize: P.Tokens.fRow + 2
        }
    }

    // ── the live scan: vitals as callouts, leaders to the field ─────────────
    Item {
        id: telem
        anchors.fill: parent
        readonly property real y0: head.y + head.height + P.Tokens.s6
        readonly property real span: foot.y - y0 - P.Tokens.s5
        readonly property real gap: Math.max(52, Math.min(78, (span - 20) / 4))
        readonly property bool full: gap >= 66
        readonly property var pins: [
            { k: "cpu", name: qsTr("PROCESSOR"), a: -2.55, d: 0.72 },
            { k: "gpu", name: qsTr("GRAPHICS"), a: -3.0, d: 0.62 },
            { k: "mem", name: qsTr("MEMORY"), a: 2.95, d: 0.66 },
            { k: "net", name: qsTr("NETWORK"), a: 2.5, d: 0.78 }
        ]
        visible: span > 140

        Row {
            x: root.m
            y: telem.y0
            spacing: P.Tokens.s2
            P.LiveDot { anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("LIVE TELEMETRY")
                color: P.Tokens.inkMuted
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fTiny
                font.letterSpacing: P.Tokens.trackMark
            }
        }
        Repeater {
            model: telem.pins
            delegate: Item {
                id: pin
                required property var modelData
                required property int index
                readonly property real py: telem.y0 + 22 + index * telem.gap
                readonly property var big: {
                    const k = modelData.k
                    if (k === "cpu") return Math.round(root.cpu * 100) + "%"
                    if (k === "gpu") return isNaN(root.gpu) ? "—" : Math.round(root.gpu * 100) + "%"
                    if (k === "mem") return root.gb(root.memUsed) + " GB"
                    return root.rate(root.rx)
                }
                readonly property string sub: {
                    const k = modelData.k
                    if (k === "cpu") return (isNaN(root.cpuTemp) ? "" : Math.round(root.cpuTemp) + "°C · ") + qsTr("LOAD %1").arg(root.load.toFixed(2))
                    if (k === "gpu") return isNaN(root.gpuTemp) ? (root.gpuName || qsTr("NO SENSOR")) : Math.round(root.gpuTemp) + "°C · " + root.gpuName.replace(/^NVIDIA GeForce /, "")
                    if (k === "mem") return qsTr("OF %1 GB").arg(root.gb(root.memTotal))
                    return "↑ " + root.rate(root.tx)
                }
                readonly property real frac: {
                    const k = modelData.k
                    if (k === "cpu") return root.cpu
                    if (k === "gpu") return isNaN(root.gpu) ? 0 : root.gpu
                    if (k === "mem") return root.memUsed / root.memTotal
                    return Math.min(1, Math.log10(1 + root.rx) / 9)
                }
                Column {
                    x: root.m
                    y: pin.py
                    spacing: 1
                    Text {
                        text: pin.modelData.name
                        color: P.Tokens.inkMuted
                        font.family: P.Tokens.mono
                        font.pixelSize: P.Tokens.fTiny
                        font.letterSpacing: P.Tokens.trackLabel
                    }
                    Text {
                        text: pin.big
                        color: P.Tokens.ink
                        font.pixelSize: telem.full ? 28 : 22
                        font.weight: Font.Medium
                        font.features: ({ "tnum": 1 })
                    }
                    Text {
                        visible: telem.full
                        text: pin.sub.toUpperCase()
                        color: P.Tokens.inkDim
                        font.family: P.Tokens.mono
                        font.pixelSize: P.Tokens.fMicro - 1
                    }
                }
                // the dot meter: the figure as lit dots, the head red only when it runs hot
                P.DotMeter {
                    id: meter
                    x: root.m + 150
                    y: pin.py + 20
                    width: Math.max(60, root.colW - 150)
                    height: 10
                    value: pin.frac
                    signalHead: pin.frac > 0.85
                }
                P.Leader {
                    readonly property point to: field.ringPoint(pin.modelData.a, pin.modelData.d)
                    x1: meter.x + meter.width + 10
                    y1: meter.y + meter.height / 2
                    x2: field.x + to.x
                    y2: field.y + to.y
                    elbow: 18
                }
            }
        }
    }

    // ── LEFT foot: the dossier small-print ──────────────────────────────────
    Column {
        id: foot
        x: root.m
        y: root.height - height - P.Tokens.s6
        width: root.colW
        spacing: P.Tokens.s3

        Column {
            width: parent.width
            SpecRow { k: qsTr("Session"); v: "Plasma " + (root.probe.plasma || "6") + " · " + (runner.env("XDG_SESSION_TYPE") || "wayland") }
            SpecRow { k: qsTr("Kernel"); v: root.kernel.split("-")[0] }
            SpecRow { k: qsTr("Uptime"); v: root.since(root.uptime) }
        }
        Column {
            width: parent.width
            spacing: P.Tokens.s2
            P.DotMeter {
                width: parent.width
                height: 10
                value: root.disk ? root.disk.used / root.disk.size : 0
                signalHead: root.disk ? root.disk.used / root.disk.size > 0.9 : false
            }
            Text {
                text: root.disk ? qsTr("STORAGE · %1 OF %2 GB · %3 PACKAGES, %4 EXPLICIT").arg(root.gb(root.disk.used)).arg(root.gb(root.disk.size))
                                  .arg(root.probe.pkgs || "—").arg(root.probe.explicit || "—")
                                : qsTr("STORAGE")
                color: P.Tokens.inkMuted
                font.family: P.Tokens.mono
                font.pixelSize: 10
            }
        }
        Item {
            width: parent.width
            height: bc.implicitHeight + 16
            P.Barcode {
                id: bc
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: root.barcodeText
                barHeight: 26
                unit: 1
            }
            Text {
                anchors.right: parent.right
                anchors.top: parent.top
                text: qsTr("No. %1").arg(("000" + root.edition).slice(-4))
                color: P.Tokens.inkDim
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fMicro
            }
        }
    }

    // a paper backing, so the field's ring ticks never strike through the status text
    Rectangle { anchors.fill: statusCol; anchors.margins: -6; color: P.Tokens.paper; opacity: 0.88 }
    // ── RIGHT: status index under the chips, the load trace at the foot ─────
    Column {
        id: statusCol
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: P.Tokens.s6 + P.Tokens.s3
        anchors.topMargin: P.Tokens.s6 * 2 + 4
        width: Math.min(320, root.width * 0.28)
        spacing: 0

        P.IndexLabel { width: parent.width; index: "02"; text: qsTr("Status") }
        Item { width: 1; height: P.Tokens.s2 }
        StatusRow {
            k: qsTr("Updates"); page: "updates"
            v: !root.updates ? qsTr("Checking") : root.pending > 0 ? qsTr("%1 ready").arg(root.pending) : qsTr("Current")
            hot: !!root.updates && root.updates.rebootNeeded
        }
        StatusRow {
            k: qsTr("Network"); page: "network"
            v: root.homeNets.length === 0 ? qsTr("Offline") : (root.onHome ? qsTr("Home") : qsTr("Public")) + " · " + root.homeNets[0].name
        }
        StatusRow {
            k: qsTr("AirPlay"); page: "airplay"
            v: !root.airplay ? qsTr("Not installed")
               : (root.airplay.audioState === "active" || root.airplay.screenState === "active") ? qsTr("Visible") : qsTr("Off")
        }
        StatusRow { k: qsTr("Remote"); page: "remote"; v: root.sshOn ? qsTr("SSH on") : qsTr("SSH off") }
        StatusRow {
            k: qsTr("Gaming"); page: "gaming"
            v: !root.gaming ? "—" : root.gaming.now === "game" ? qsTr("In Game Mode") : root.gaming.boot === "game" ? qsTr("Boots to Game Mode") : qsTr("Desktop")
        }
        StatusRow {
            k: qsTr("Power"); page: "power"
            v: root.idle && root.idle.profile ? root.idle.profile : root.idle && root.idle.wol && root.idle.wol.setting === "on" ? qsTr("Wake-on-LAN") : "—"
        }
    }
    Column {
        anchors.right: statusCol.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: P.Tokens.s6
        width: statusCol.width
        Item {
            width: parent.width
            height: 16
            Text {
                text: qsTr("SIGNAL")
                color: P.Tokens.inkMuted
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fTiny
                font.letterSpacing: P.Tokens.trackLabel
            }
            Text {
                anchors.right: parent.right
                text: qsTr("LOAD %1").arg(root.load.toFixed(2))
                color: P.Tokens.inkDim
                font.family: P.Tokens.mono
                font.pixelSize: P.Tokens.fTiny
            }
        }
        P.Trace { id: trace; width: parent.width; height: 40; samples: 90 }
    }

    // ── pieces ──────────────────────────────────────────────────────────────
    component SpecRow: Item {
        id: sr
        property string k
        property string v
        width: parent ? parent.width : 0
        height: P.Tokens.s5
        Text {
            id: srk
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: sr.k.toUpperCase()
            color: P.Tokens.inkMuted
            font.family: P.Tokens.mono
            font.pixelSize: P.Tokens.fTiny + 1
            font.letterSpacing: P.Tokens.trackLabel
        }
        Text {
            id: srv
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, sr.width * 0.66)
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: sr.v
            color: P.Tokens.ink
            font.family: P.Tokens.mono
            font.pixelSize: P.Tokens.fSmall - 1
        }
        Rectangle {
            anchors.left: srk.right; anchors.right: srv.left
            anchors.leftMargin: P.Tokens.s3; anchors.rightMargin: P.Tokens.s3
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: P.Tokens.lineSoft
        }
    }

    // A status line that opens its page: "UPDATES ······ CURRENT ›"
    component StatusRow: Item {
        id: st
        property string k
        property string v
        property string page
        property bool hot: false
        width: parent ? parent.width : 0
        height: 30
        Rectangle { anchors.fill: parent; color: ma.containsMouse ? P.Tokens.tint5 : "transparent" }
        Text {
            id: stk
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: st.k.toUpperCase()
            color: P.Tokens.inkMuted
            font.family: P.Tokens.mono
            font.pixelSize: P.Tokens.fTiny + 1
            font.letterSpacing: P.Tokens.trackLabel
        }
        Text {
            id: stv
            anchors.right: arrow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, st.width * 0.6)
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: st.v
            color: st.hot ? P.Tokens.signal : P.Tokens.ink
            font.pixelSize: P.Tokens.fSmall
        }
        Text {
            id: arrow
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: "›"
            color: ma.containsMouse ? P.Tokens.ink : P.Tokens.inkFaint
            font.pixelSize: P.Tokens.fBody
        }
        Rectangle {
            anchors.left: stk.right; anchors.right: stv.left
            anchors.leftMargin: P.Tokens.s3; anchors.rightMargin: P.Tokens.s3
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            color: P.Tokens.lineSoft
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: P.Tokens.lineSoft; opacity: 0.5 }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cc.open(st.page)
        }
    }
}
