// About this computer: the card on the left, every detail on the right.
// Hardware comes from photon-specs, which reads only what the signed-in
// user may read, so opening this page never asks for a password.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtCore
import org.photon.ui as P

Item {
    id: page

    property bool reduceMotion: false
    property string tierOverride: ""          // for screenshots of the other rarities
    property real stillTime: -1               // >= 0: hold every animation at this time

    property var s: null
    property string channel: ""
    property string reportText: ""
    property string saved: ""

    // GIF export: one full animation cycle, frame by frame at fixed times,
    // so the last frame leads straight back into the first.
    readonly property int gifFps: 20
    readonly property real gifStart: 2.0          // the logo has decoded by then
    property bool exporting: false
    property int exportFrame: 0
    property string exportDir: ""
    property string exportOut: ""
    readonly property int gifFrames: Math.round(cardItem.cycle * gifFps)
    readonly property real exportTime: gifStart + exportFrame / gifFps

    function picturesDir() {
        return StandardPaths.writableLocation(StandardPaths.PicturesLocation).toString().replace("file://", "")
    }
    function exportGif() {
        if (exporting || !s) return
        exportDir = StandardPaths.writableLocation(StandardPaths.CacheLocation).toString().replace("file://", "") + "/photon-card-frames"
        exportOut = picturesDir() + "/" + (sys.host || "photon") + "-card.gif"
        exportFrame = 0
        exporting = true
        kcm.run("gif-dir", ["mkdir", "-p", exportDir])       // continues in onFinished
    }
    function grabFrame() {
        // The grab renders the card with exportTime already applied
        cardItem.grabToImage(r => {
            const name = exportDir + "/f" + ("00" + exportFrame).slice(-3) + ".png"
            if (!r.saveToFile(name)) { exporting = false; saved = i18n("Couldn't write the frames"); savedTimer.restart(); return }
            if (exportFrame + 1 < gifFrames) { exportFrame++; grabFrame() }
            else kcm.run("gif", ["photon-card-gif", exportDir, exportOut, String(gifFps)])
        })
    }

    implicitHeight: layout.implicitHeight

    function out(key) { const r = kcm.results[key]; return r && r.ok ? r.out.trim() : "" }
    function load() {
        kcm.run("specs", ["photon-specs"])
        kcm.run("report", ["photon-specs", "--report"])
        kcm.run("channel", ["photon-channel", "get"])
    }
    Connections {
        target: kcm
        function onFinished(key, ok) {
            if (key === "specs" && ok) {
                try { page.s = JSON.parse(page.out("specs")) } catch (e) { page.s = null }
            } else if (key === "channel") {
                page.channel = page.out("channel")
            } else if (key === "report") {
                page.reportText = page.out("report")
            } else if (key === "gif-dir") {
                if (ok) page.grabFrame(); else page.exporting = false
            } else if (key === "gif") {
                page.exporting = false
                page.saved = ok ? i18n("GIF saved to Pictures") : i18n("GIF export failed")
                savedTimer.restart()
            }
        }
    }
    Component.onCompleted: load()

    // --- formatting ---------------------------------------------------------
    function gb(mb) { return mb >= 1024 ? Math.round(mb / 1024) + " GB" : mb + " MB" }
    function bytes(b) {
        if (b >= 1e12) return (Math.round(b / 1e11) / 10) + " TB"
        if (b >= 1e9) return Math.round(b / 1e9) + " GB"
        return Math.round(b / 1e6) + " MB"
    }
    function ghz(mhz) { return (Math.round(mhz / 100) / 10).toFixed(1) }
    function uptime(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
        return d ? i18n("%1 d %2 h", d, h) : h ? i18n("%1 h %2 min", h, m) : i18n("%1 min", m)
    }
    function date(iso) { return iso ? new Date(iso + "T12:00:00").toLocaleDateString(Qt.locale(), "d MMM yyyy") : "" }
    function mode(d) {
        return d.width ? d.width + "×" + d.height + (d.refresh ? " · " + d.refresh + " Hz" : "") : ""
    }

    readonly property var sys: s ? s.system : ({})
    readonly property var cpu: s ? s.cpu : ({})
    readonly property var gpu: s && s.gpus.length ? s.gpus[0] : null
    readonly property var mem: s ? s.memory : ({})
    readonly property var disks: s ? s.storage.filter(d => !d.removable) : []
    readonly property var screen0: s && s.displays.length ? s.displays[0] : null
    readonly property var wired: s ? s.network.find(n => n.kind === "ethernet") : null
    readonly property var wifi: s ? s.network.find(n => n.kind === "wifi") : null
    readonly property string tier: tierOverride || (s ? s.rarity.tier : "common")

    readonly property var moves: !s ? [] : [
        ["CPU", cpu.model, i18n("%1 cores · %2 threads", cpu.cores, cpu.threads) + (cpu.l3_mb ? " · " + i18n("%1 MB L3", cpu.l3_mb) : ""),
         cpu.max_mhz ? ghz(cpu.max_mhz) : cpu.threads, cpu.max_mhz ? "GHz" : i18n("threads")],
        gpu ? ["GPU", gpu.name, [gpu.link, gpu.driver + (gpu.driver_version ? " " + gpu.driver_version : "")].filter(x => x).join(" · "),
               gpu.vram_mb ? Math.round(gpu.vram_mb / 1024) : "—", gpu.vram_mb ? "GB" : ""]
            : ["GPU", i18n("No graphics card found"), "", "—", ""],
        ["RAM", i18n("Memory"), mem.type ? [mem.type, mem.slots_used + " × " + gb(mem.modules[0].size_mb), mem.speed + " MT/s"].join(" · ") : i18n("%1 usable", gb(mem.usable_mb)),
         Math.round(mem.total_mb / 1024), "GB"],
        disks.length ? ["SSD", disks[0].model, disks[0].kind + (disks.length > 1 ? " · " + i18np("+%1 more drive", "+%1 more drives", disks.length - 1) : ""),
                        bytes(disks.reduce((a, d) => a + d.size, 0)).split(" ")[0], bytes(disks.reduce((a, d) => a + d.size, 0)).split(" ")[1]]
                     : ["SSD", i18n("Storage"), "", "—", ""],
    ]
    readonly property var stats: !s ? [] : [
        [i18n("DISPLAY"), screen0 ? mode(screen0) : "—"],
        [i18n("NETWORK"), [wired ? wired.standard : "", wifi ? wifi.standard : ""].filter(x => x).join(" · ") || "—"],
        [i18n("UPTIME"), uptime(sys.uptime_s)],
    ]
    readonly property string flavour: !s ? "" :
        (sys.installed ? i18n("Assembled %1.", date(sys.installed)) + " " : "")
        + i18n("%1 packages strong, running %2 on Linux %3.", sys.packages, sys.desktop, sys.kernel.split("-")[0])
    readonly property var info: !s ? [] : [
        ["OS", sys.name + " " + sys.version],
        ["Kernel", sys.kernel],
        ["Uptime", uptime(sys.uptime_s)],
        ["Packages", sys.packages + " pacman" + (sys.flatpaks ? ", " + sys.flatpaks + " flatpak" : "")],
        ["Shell", sys.shell],
        ["DE", sys.desktop],
        ["Display", screen0 ? mode(screen0).replace(" · ", " @ ") : "—"],
        ["CPU", cpu.model],
        ["GPU", gpu ? gpu.name.replace(/^NVIDIA GeForce /, "") : "—"],
        ["Memory", gb(mem.total_mb)],
    ]

    // One clock for the card, so the logo, foil and edge light stay in step
    property real clock: stillTime >= 0 ? stillTime : 0
    Timer {
        interval: 33
        repeat: true
        running: page.stillTime < 0 && !page.reduceMotion && page.visible
        property double started: 0
        onTriggered: {
            if (!started) started = Date.now() - page.clock * 1000
            page.clock = (Date.now() - started) / 1000
        }
        onRunningChanged: started = 0
    }
    // Reduced motion: show the finished frame, still
    Binding { target: page; property: "clock"; value: 3.0; when: page.reduceMotion && page.stillTime < 0 }

    ColumnLayout {
        id: layout
        width: parent.width
        spacing: 16

        P.Hero {
            title: i18n("About this computer")
            subtitle: page.s ? i18n("%1 %2, on the %3 channel.", page.sys.name, page.sys.version, page.channel || "?")
                             : i18n("Reading the hardware…")
            trailing: [
                Text {
                    text: page.saved
                    visible: page.saved.length > 0
                    color: P.Tokens.text_1
                    font.pixelSize: P.Tokens.fsSm
                    Timer { id: savedTimer; interval: 4000; onTriggered: page.saved = "" }
                },
                P.PhotonButton {
                    text: i18n("Save image")
                    enabled: page.s !== null && !page.exporting
                    onClicked: {
                        const file = page.picturesDir() + "/" + (page.sys.host || "photon") + "-card.png"
                        cardItem.grabToImage(r => { page.saved = r.saveToFile(file) ? i18n("Image saved to Pictures") : i18n("Couldn't save the image"); savedTimer.restart() },
                                             Qt.size(cardItem.width * 2, cardItem.height * 2))
                    }
                },
                P.PhotonButton {
                    text: page.exporting ? (page.exportFrame + 1 < page.gifFrames ? i18n("Recording %1%", Math.round(page.exportFrame * 100 / page.gifFrames)) : i18n("Encoding…"))
                                         : i18n("Save GIF")
                    enabled: page.s !== null && !page.exporting && kcm.have("photon-card-gif")
                    onClicked: page.exportGif()
                },
                P.PhotonButton {
                    text: copied.running ? i18n("Copied") : i18n("Copy report")
                    primary: true
                    enabled: page.reportText.length > 0
                    onClicked: {
                        kcm.copyText(i18n("Update channel: %1", page.channel || "unknown") + "\n" + page.reportText)
                        copied.restart()
                    }
                    Timer { id: copied; interval: 2000 }
                }
            ]
        }

        Text {
            visible: !!(kcm && kcm.results && kcm.results.specs) && !kcm.results.specs.ok
            text: i18n("Couldn't read the hardware: %1", kcm && kcm.results && kcm.results.specs ? kcm.results.specs.err : "")
            color: P.Tokens.warn
            font.pixelSize: P.Tokens.fsMd
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        GridLayout {
            columns: page.width >= 1060 ? 2 : 1
            columnSpacing: 24
            rowSpacing: 16
            Layout.fillWidth: true

            // --- the card, and why it has the rarity it has --------------
            ColumnLayout {
                Layout.alignment: Qt.AlignTop | (parent.columns === 1 ? Qt.AlignHCenter : Qt.AlignLeft)
                Layout.preferredWidth: 460
                spacing: 12

                Item {
                    id: holder
                    Layout.preferredWidth: 460
                    Layout.preferredHeight: 644
                    readonly property real tiltX: hover.containsMouse && !page.exporting ? (hover.mouseY / height - 0.5) * -7 : 0
                    readonly property real tiltY: hover.containsMouse && !page.exporting ? (hover.mouseX / width - 0.5) * 9 : 0

                    SpecCard {
                        id: cardItem
                        anchors.centerIn: parent
                        specs: page.s || ({})
                        tier: page.tier
                        name: page.sys.host || "photon"
                        form: page.s ? page.s.board.form : ""
                        power: page.s ? page.s.rarity.score : 0
                        cardNo: page.sys.card_no || "0000"
                        moves: page.moves
                        stats: page.stats
                        flavour: page.flavour
                        strip: !page.s ? "" : [page.s.board.vendor + " " + page.s.board.name, page.s.board.bios ? "BIOS " + page.s.board.bios : ""]
                                                 .map(x => x.trim()).filter(x => x).join(" · ") || page.s.board.form
                        footer: ("Photon Orchestrator " + (page.sys.version || "")).toUpperCase().trim()
                                + (page.channel ? " · " + page.channel.toUpperCase() : "")
                        header: (page.sys.user || "you") + "@" + (page.sys.host || "photon")
                        info: page.info
                        time: page.exporting ? page.exportTime : page.clock
                        pointer: hover.containsMouse && !page.exporting ? hover.mouseX / width : -1
                        transform: [
                            Rotation { origin.x: 230; origin.y: 322; axis { x: 1; y: 0; z: 0 } angle: holder.tiltX
                                       Behavior on angle { NumberAnimation { duration: 180 } } },
                            Rotation { origin.x: 230; origin.y: 322; axis { x: 0; y: 1; z: 0 } angle: holder.tiltY
                                       Behavior on angle { NumberAnimation { duration: 180 } } }
                        ]
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: !page.reduceMotion
                        acceptedButtons: Qt.NoButton
                    }
                }

                P.Panel {
                    title: i18n("Rarity")
                    Layout.fillWidth: false
                    Layout.preferredWidth: 460
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: cardItem.rarityName.toUpperCase()
                            color: P.Tokens.text_0
                            font.family: P.Tokens.fontDisplay
                            font.weight: Font.Bold
                            font.pixelSize: P.Tokens.fsXl
                            font.letterSpacing: 2
                        }
                        Text {
                            text: cardItem.mark
                            color: page.tier === "prism" || page.tier === "ultra" ? P.Tokens.secondary : P.Tokens.text_0
                            font.pixelSize: P.Tokens.fsMd
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: i18n("PWR %1 / 100", page.s ? page.s.rarity.score : 0)
                            color: P.Tokens.text_1
                            font.family: P.Tokens.fontMono
                            font.pixelSize: P.Tokens.fsSm
                        }
                    }
                    Repeater {
                        model: page.s ? [[i18n("Processor"), page.s.rarity.parts.cpu, 40], [i18n("Graphics"), page.s.rarity.parts.gpu, 45],
                                         [i18n("Memory"), page.s.rarity.parts.memory, 15]] : []
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 10
                            P.SectionLabel { text: modelData[0]; Layout.preferredWidth: 90; slashes: false }
                            Rectangle {
                                Layout.fillWidth: true
                                height: 4
                                color: P.Tokens.bg_2
                                Rectangle { width: parent.width * modelData[1] / modelData[2]; height: parent.height; color: P.Tokens.text_0 }
                            }
                            Text {
                                text: modelData[1] + "/" + modelData[2]
                                color: P.Tokens.text_1
                                font.family: P.Tokens.fontMono
                                font.pixelSize: P.Tokens.fsXs
                                Layout.preferredWidth: 40
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: i18n("Common below 30, holo from 30, prism holo from 55, ultra rare from 78.")
                        color: P.Tokens.text_1
                        font.pixelSize: P.Tokens.fsSm
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // --- every detail --------------------------------------------
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                spacing: 16
                visible: page.s !== null

                SpecPanel {
                    title: i18n("Processor")
                    rows: [
                        [i18n("Model"), page.cpu.model],
                        [i18n("Cores"), i18n("%1 cores, %2 threads", page.cpu.cores, page.cpu.threads)],
                        [i18n("Top speed"), page.cpu.max_mhz ? ghz(page.cpu.max_mhz) + " GHz" : ""],
                        [i18n("L3 cache"), page.cpu.l3_mb ? page.cpu.l3_mb + " MB" : ""],
                    ]
                }
                SpecPanel {
                    title: i18n("Graphics")
                    rows: page.s ? page.s.gpus.map(g => [g.integrated ? i18n("Built in") : i18n("Card"),
                        g.name + "\n" + [g.vram_mb ? gb(g.vram_mb) + " " + i18n("video memory") : "", g.link,
                                         i18n("driver %1", (g.driver + " " + g.driver_version).trim())].filter(x => x).join(" · ")]) : []
                }
                SpecPanel {
                    title: i18n("Memory")
                    rows: page.s ? [[i18n("Installed"), gb(page.mem.total_mb) + (page.mem.type ? " " + page.mem.type : "")
                                     + (page.mem.speed ? i18n(" at %1 MT/s", page.mem.speed) : "")],
                                    [i18n("Slots"), page.mem.slots ? i18n("%1 of %2 used", page.mem.slots_used, page.mem.slots) : ""]]
                                   .concat((page.mem.modules || []).map(m => [m.slot || i18n("Module"),
                                       [gb(m.size_mb), m.maker, m.part].filter(x => x).join(" · ")
                                       + (m.rated && m.rated !== m.speed ? "\n" + i18n("rated %1 MT/s, running at %2", m.rated, m.speed) : "")]))
                                 : []
                }
                P.Panel {
                    title: i18n("Storage")
                    visible: page.s !== null
                    Repeater {
                        model: page.s ? page.s.storage : []
                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: modelData.model; color: P.Tokens.text_0; font.pixelSize: P.Tokens.fsMd + 1; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: modelData.kind + " · " + page.bytes(modelData.size); color: P.Tokens.text_1; font.family: P.Tokens.fontMono; font.pixelSize: P.Tokens.fsSm }
                            }
                            Repeater {
                                model: modelData.mounts
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text { text: modelData.mount; color: P.Tokens.text_1; font.family: P.Tokens.fontMono; font.pixelSize: P.Tokens.fsXs; Layout.preferredWidth: 120; elide: Text.ElideMiddle }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 4
                                        color: P.Tokens.bg_2
                                        Rectangle {
                                            readonly property real k: modelData.size ? modelData.used / modelData.size : 0
                                            width: parent.width * k; height: parent.height
                                            color: k > 0.9 ? P.Tokens.secondary : P.Tokens.text_0
                                        }
                                    }
                                    Text { text: i18n("%1 free", page.bytes(modelData.size - modelData.used)); color: P.Tokens.text_1; font.family: P.Tokens.fontMono; font.pixelSize: P.Tokens.fsXs; Layout.preferredWidth: 80; horizontalAlignment: Text.AlignRight }
                                }
                            }
                        }
                    }
                }
                SpecPanel {
                    title: i18n("Displays")
                    rows: page.s ? page.s.displays.map(d => [d.connector, [d.maker, d.name].filter(x => x && x !== d.connector).join(" ")
                        + (d.inches ? " · " + d.inches + "\"" : "") + "\n" + [mode(d), d.scale && d.scale !== 1 ? i18n("scale %1%", Math.round(d.scale * 100)) : "", d.hdr ? "HDR" : ""].filter(x => x).join(" · ")]) : []
                }
                SpecPanel {
                    title: i18n("Network and wireless")
                    rows: page.s ? page.s.network.map(n => [n.kind === "wifi" ? i18n("Wi-Fi") : i18n("Ethernet"),
                        n.name + "\n" + [n.standard, n.speed_mbps ? (n.speed_mbps >= 1000 ? n.speed_mbps / 1000 + " Gb/s" : n.speed_mbps + " Mb/s") + " " + i18n("link") : (n.up ? i18n("connected") : i18n("not connected")), n.driver].filter(x => x).join(" · ")])
                        .concat(page.s.bluetooth ? [[i18n("Bluetooth"), page.s.bluetooth]] : []) : []
                }
                SpecPanel {
                    title: i18n("Motherboard and firmware")
                    rows: page.s ? [
                        [i18n("Board"), (page.s.board.vendor + " " + page.s.board.name).trim()],
                        [i18n("Model"), page.s.board.product && page.s.board.product !== page.s.board.name ? (page.s.board.maker + " " + page.s.board.product).trim() : ""],
                        [i18n("Firmware"), (page.sys.uefi ? "UEFI" : "BIOS") + (page.s.board.bios ? " " + page.s.board.bios : "") + (page.s.board.bios_date ? " (" + page.s.board.bios_date + ")" : "")],
                        [i18n("Secure Boot"), page.sys.secure_boot === "on" ? i18n("On") : page.sys.secure_boot === "off" ? i18n("Off") : ""],
                        [i18n("Audio"), page.s.audio.join("\n")],
                    ] : []
                }
                SpecPanel {
                    title: i18n("Software")
                    rows: [
                        [i18n("System"), (page.sys.name || "") + " " + (page.sys.version || "")],
                        [i18n("Update channel"), page.channel],
                        [i18n("Desktop"), (page.sys.desktop || "") + (page.sys.session ? " (" + page.sys.session + ")" : "")],
                        [i18n("Kernel"), page.sys.kernel || ""],
                        [i18n("Packages"), page.sys.packages ? i18n("%1 from pacman", page.sys.packages) + (page.sys.flatpaks ? ", " + i18n("%1 Flatpak apps", page.sys.flatpaks) : "") : ""],
                        [i18n("Installed"), date(page.sys.installed)],
                    ]
                }
                P.Panel {
                    title: i18n("Help")
                    P.SettingRow {
                        label: i18n("Report a problem")
                        hint: i18n("Copy the report and include it, with what you did and what happened.")
                        P.PhotonButton {
                            text: i18n("Open issues")
                            onClicked: Qt.openUrlExternally("https://github.com/TheRoben-Dev/Photon-Arch/issues")
                        }
                    }
                }
            }
        }
    }
}
