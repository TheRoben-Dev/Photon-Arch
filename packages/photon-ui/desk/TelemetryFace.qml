// 02 TELEMETRY: the machine's vitals as a printed readout. Each reading is a
// label, a figure and a line of small print; a dot meter shows its size at a
// glance and a leader line carries it to its second reading (temperature,
// share, upload). Storage under it, used as dots and free as hatching, then
// the processor's load as one trace whose red square is now. Red: the live
// dot and the trace's head, plus a temperature past `hot`.
import QtQuick
import org.photon.ui as P
import "Words.js" as W

Plate {
    id: face
    designWidth: 480
    designHeight: 400
    index: "02"
    title: qsTr("Telemetry")
    tag: host
    live: true

    property string host: ""
    property real cpu: 0               // 0..1
    property real cpuTemp: NaN         // °C
    property real load: NaN
    property real gpu: NaN             // 0..1, NaN: no reading
    property real gpuTemp: NaN
    property string gpuName: ""
    property real memUsed: 0           // bytes
    property real memTotal: 0
    property real rx: 0                // bytes per second
    property real tx: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property real uptime: 0            // seconds
    property var history: []           // cpu, 0..1, oldest first
    property real hot: 85

    function pct(v) { return isNaN(v) ? "—" : Math.round(v * 100) + "%" }
    function temp(v) { return isNaN(v) || v <= 0 ? "—" : Math.round(v) + "°C" }
    // network on a log scale up to 1 Gbit/s
    function netScale(b) { return Math.min(1, Math.log(1 + b) / Math.log(1 + 125e6)) }

    readonly property var rows: [
        { k: qsTr("Processor"), v: pct(cpu), sub: isNaN(load) ? "" : qsTr("Load %1").arg(load.toFixed(2)), m: cpu,
          r: temp(cpuTemp), hot: cpuTemp >= hot },
        { k: qsTr("Graphics"), v: pct(gpu), sub: gpuName, m: isNaN(gpu) ? 0 : gpu,
          r: temp(gpuTemp), hot: gpuTemp >= hot },
        { k: qsTr("Memory"), v: W.size(memUsed, true), sub: qsTr("of %1").arg(W.size(memTotal, true)),
          m: memTotal > 0 ? memUsed / memTotal : 0, r: memTotal > 0 ? Math.round(memUsed / memTotal * 100) + "%" : "—", hot: false },
        { k: qsTr("Network"), v: W.rate(rx), sub: qsTr("Down"), m: netScale(rx),
          r: "↑ " + W.rate(tx), hot: false }
    ]

    Repeater {
        model: face.rows
        Item {
            id: row
            required property var modelData
            required property int index
            x: 20 * face.s
            y: (48 + index * 62) * face.s
            width: face.designWidth * face.s - 40 * face.s
            height: 58 * face.s

            Label { s: face.s; size: 9; text: row.modelData.k }
            Figure { y: 11 * face.s; s: face.s; size: 26; text: row.modelData.v }
            Label {
                y: 44 * face.s; s: face.s; size: 9
                width: 168 * face.s
                color: P.Tokens.inkFaint
                text: row.modelData.sub
            }
            P.DotMeter {
                id: meter
                x: 176 * face.s; y: 22 * face.s
                width: 124 * face.s
                rows: 2; pitch: 5 * face.s; dot: 2.2 * face.s
                height: rows * pitch
                value: row.modelData.m
            }
            P.Leader {
                x1: meter.x + meter.width + 6 * face.s; y1: meter.y + meter.height / 2
                x2: 346 * face.s; y2: y1
                elbow: 0
            }
            Text {
                x: 358 * face.s
                width: parent.width - x
                elide: Text.ElideRight
                anchors.verticalCenter: meter.verticalCenter
                text: row.modelData.r
                color: row.modelData.hot ? P.Tokens.signal : P.Tokens.ink
                font.family: P.Tokens.mono
                font.pixelSize: Math.round(12 * face.s)
                font.features: { "tnum": 1 }
            }
        }
    }

    // storage: used as dots, free as hatching
    Item {
        x: 20 * face.s; y: 300 * face.s
        width: face.designWidth * face.s - 40 * face.s
        height: 26 * face.s
        Label { s: face.s; size: 9; text: qsTr("Storage") }
        Label {
            anchors.right: parent.right
            s: face.s; size: 9
            color: P.Tokens.inkDim
            text: face.diskTotal > 0 ? qsTr("%1 of %2 · %3 free").arg(W.size(face.diskUsed)).arg(W.size(face.diskTotal))
                                         .arg(W.size(face.diskTotal - face.diskUsed)) : "—"
        }
        readonly property real share: face.diskTotal > 0 ? Math.min(1, face.diskUsed / face.diskTotal) : 0
        P.DotMeter {
            id: used
            y: 16 * face.s
            width: Math.max(0, Math.floor(parent.width * parent.share / (5 * face.s)) * 5 * face.s)
            rows: 2; pitch: 5 * face.s; dot: 2.2 * face.s
            height: rows * pitch
            value: 1
        }
        P.Hatch {
            x: used.width + 4 * face.s; y: used.y
            width: parent.width - x; height: used.height
            pitch: Math.max(4, Math.round(5 * face.s))
            color: P.Tokens.line
        }
    }

    // the processor's load, one trace
    Label { x: 20 * face.s; y: 338 * face.s; s: face.s; size: 9; text: qsTr("Signal") }
    Label {
        anchors.right: parent.right; anchors.rightMargin: 20 * face.s
        y: 338 * face.s; s: face.s; size: 9
        color: P.Tokens.inkDim
        text: qsTr("Up %1").arg(W.uptime(face.uptime))
    }
    P.Trace {
        x: 20 * face.s; y: 352 * face.s
        width: face.designWidth * face.s - 40 * face.s
        height: 30 * face.s
        samples: 90
        values: face.history
    }
}
