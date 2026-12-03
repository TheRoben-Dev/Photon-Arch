/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// The launcher's colours: the active Look's (Control Center > Looks,
// photon-look, D-46) when one is set, else the built-in palette in tokens.js.
// A Look is a Look.qml with colour properties named like the tokens (bg_0,
// text_0, magenta...), so any Look added later works without changes here.
// Any colour a Look leaves out comes from the built-in palette.
import QtQuick
import "tokens.js" as Tokens

QtObject {
    id: lookPalette

    // URL of the active Look.qml, "" for the built-in palette. main.qml sets
    // it to the Look's own file (plus its time stamp), so a new Look gives a
    // new URL and QML's component cache never hands back the old colours.
    property string source: ""

    readonly property QtObject look: {
        if (!source)
            return null;
        const c = Qt.createComponent(source);
        if (c.status !== Component.Ready) {
            console.warn("photon launcher: cannot read the Look", source, c.errorString());
            return null;
        }
        return c.createObject(lookPalette);
    }

    function pick(key) {
        const k = key.replace(/-/g, "_");
        return look && look[k] !== undefined ? look[k] : Tokens.c[key];
    }
    // a + (b - a) * t, channel by channel
    function mix(a, b, t) {
        a = Qt.color(a); b = Qt.color(b);
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }

    readonly property color bg: pick("bg-0")
    readonly property color raised: pick("bg-1")
    readonly property color lift: pick("bg-2")
    readonly property color line: pick("line")
    readonly property color edge: mix(line, dim, 0.45)
    readonly property color text: pick("text-0")
    readonly property color dim: pick("text-1")
    readonly property color red: pick("magenta")
    // The dossier's quieter greys: rules, labels, codes.
    readonly property color rule2: pick("rule-2")
    readonly property color faint: pick("text-2")
    readonly property color ghost: pick("text-3")
    readonly property color reverse: pick("bg-0")
    readonly property string serif: Tokens.fonts.serif || "serif"
    readonly property string display: Tokens.fonts.display
    readonly property string mono: Tokens.fonts.mono
}
