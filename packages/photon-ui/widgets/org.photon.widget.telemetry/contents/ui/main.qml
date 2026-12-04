/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-3.0-or-later
*/
// Photon Telemetry: org.photon.desk's TelemetryFace fed by ksystemstats
// (the same sensors as System Monitor), read once a second. The graphics
// card is the discrete one unless the settings name another: a Ryzen with
// its own iGPU otherwise shows the idle iGPU.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
import org.photon.desk as D

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    component S: Sensors.Sensor { updateRateLimit: 1000 }
    function num(s) { const v = Number(s.value); return isFinite(v) ? v : NaN }

    S { id: cpu; sensorId: "cpu/all/usage" }
    S { id: cpuTemp; sensorId: "cpu/all/averageTemperature" }
    S { id: load; sensorId: "cpu/loadaverages/loadaverage1" }
    S { id: memUsed; sensorId: "memory/physical/used" }
    S { id: memTotal; sensorId: "memory/physical/total" }
    S { id: rx; sensorId: "network/all/download" }
    S { id: tx; sensorId: "network/all/upload" }
    S { id: diskUsed; sensorId: "disk/all/used"; updateRateLimit: 30000 }
    S { id: diskTotal; sensorId: "disk/all/total"; updateRateLimit: 30000 }
    S { id: uptime; sensorId: "os/system/uptime"; updateRateLimit: 60000 }
    S { id: hostname; sensorId: "os/system/hostname"; updateRateLimit: 600000 }

    // which GPU: the configured one, else the first with a discrete name
    S { id: gpuName0; sensorId: "gpu/gpu0/name"; updateRateLimit: 600000 }
    S { id: gpuName1; sensorId: "gpu/gpu1/name"; updateRateLimit: 600000 }
    S { id: gpuName2; sensorId: "gpu/gpu2/name"; updateRateLimit: 600000 }
    readonly property var gpuNames: [String(gpuName0.value || ""), String(gpuName1.value || ""), String(gpuName2.value || "")]
    readonly property int gpuIndex: {
        if (Plasmoid.configuration.gpu >= 0) return Plasmoid.configuration.gpu
        const i = gpuNames.findIndex(n => /nvidia|geforce|rtx|gtx|radeon rx|radeon pro|arc a|arc b/i.test(n))
        return i >= 0 ? i : 0
    }
    S { id: gpu; sensorId: "gpu/gpu" + root.gpuIndex + "/usage" }
    S { id: gpuTemp; sensorId: "gpu/gpu" + root.gpuIndex + "/temperature" }
    readonly property string gpuLabel: (gpuNames[gpuIndex] || "")
        .replace(/\b(NVIDIA|AMD|Intel\(R\)|Corporation|GeForce|Radeon(?= RX)|Graphics)\b/gi, "")
        .replace(/\[|\]/g, "").replace(/\s+/g, " ").trim()

    // the processor's load, one sample a second
    property var history: []
    Timer {
        interval: 1000; repeat: true; running: true
        onTriggered: {
            const a = root.history.slice(-89)
            a.push(Math.max(0, Math.min(1, (root.num(cpu) || 0) / 100)))
            root.history = a
        }
    }

    toolTipMainText: i18n("Processor %1%", Math.round(num(cpu) || 0))

    D.LookWatch {}

    fullRepresentation: D.TelemetryFace {
        Layout.preferredWidth: 480
        Layout.preferredHeight: 400
        Layout.minimumWidth: 300
        Layout.minimumHeight: 250
        fill: Plasmoid.configuration.plate
        host: String(hostname.value || "").toUpperCase()
        cpu: (root.num(cpu) || 0) / 100
        cpuTemp: root.num(cpuTemp)
        load: root.num(load)
        gpu: isNaN(root.num(gpu)) ? NaN : root.num(gpu) / 100
        gpuTemp: root.num(gpuTemp)
        gpuName: root.gpuLabel
        memUsed: root.num(memUsed) || 0
        memTotal: root.num(memTotal) || 0
        rx: root.num(rx) || 0
        tx: root.num(tx) || 0
        diskUsed: root.num(diskUsed) || 0
        diskTotal: root.num(diskTotal) || 0
        uptime: root.num(uptime) || 0
        history: root.history
    }
}
