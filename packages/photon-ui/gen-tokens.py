#!/usr/bin/env python3
"""Write Tokens.qml (the org.photon.ui singleton) from Nightgrid's tokens.json.

Colour roles follow the desktop theme (Roben, 2026-12-01): black, white and
red. Neutrals lead: "primary" (focus, active frames, filled buttons) is the
white text colour; "secondary" is red (Nightgrid's magenta token), the one
accent, used sparingly. Cyan and yellow are not roles here.
"""
import json
import sys

src, out = sys.argv[1], sys.argv[2]
t = json.load(open(src))
c = t["themes"][t["default"]]["colors"]
# Photon's dossier refinement (photon-theme/dossier.json), when given.
d = json.load(open(sys.argv[3])) if len(sys.argv) > 3 else {}
c.update(d.get("colors", {}))
c.update(d.get("extra", {"rule-2": c["line"], "text-2": c["text-1"], "text-3": c["line"]}))
t["on-accent"] = d.get("on-accent", t["on-accent"])
motion = d.get("motion", {})
g = t["geometry"]
f = t["fonts"]

def col(name):
    return f'    readonly property color {name.replace("-", "_")}: "{c[name]}"\n'

# The role names of Ryoku's ui kit (photon-meridian, ryoku/ui/Singletons/
# Tokens.qml, GPL-3.0), mapped onto Photon's palette, so components ported
# from Ryoku keep their own vocabulary: paper and ink, bone plates, hairlines
# as ink at an opacity, one red. Photon is square: no radius.
RYOKU_ROLES = """    // -- Ryoku's roles (ported components use these) --
    readonly property color paper: bg_0
    readonly property color paperLift: bg_1
    readonly property color ink: text_0
    readonly property color inkDim: Qt.tint(text_1, Qt.rgba(text_0.r, text_0.g, text_0.b, 0.35))
    readonly property color inkMuted: Qt.rgba(inkDim.r, inkDim.g, inkDim.b, 0.88)
    readonly property color inkFaint: Qt.rgba(inkDim.r, inkDim.g, inkDim.b, 0.68)
    readonly property color bone: text_0
    readonly property color inkOnBone: bg_0
    readonly property color inkOnBoneDim: Qt.rgba(bg_0.r, bg_0.g, bg_0.b, 0.62)
    readonly property color lineOnBone: Qt.rgba(bg_0.r, bg_0.g, bg_0.b, 0.26)
    readonly property color hair: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.26)
    readonly property color lineSoft: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.13)
    readonly property color lineStrong: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.42)
    readonly property color tint5: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.05)
    readonly property color tint10: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.10)
    readonly property color tint16: Qt.rgba(text_0.r, text_0.g, text_0.b, 0.16)
    readonly property color sun: signal
    readonly property color alert: signal
    readonly property string display: fontSerif
    readonly property string ui: Qt.application.font.family
    readonly property string mono: fontMono
    readonly property int fTitle: 32
    readonly property int fHero: 34
    readonly property int fValue: 26
    readonly property int fRow: 15
    readonly property int fBody: 14
    readonly property int fSmall: 13
    readonly property int fMicro: 11
    readonly property int fTiny: 9
    readonly property real trackLabel: 1.4
    readonly property real trackMark: 2.2
    readonly property int s1: 4
    readonly property int s2: 8
    readonly property int s3: 12
    readonly property int s4: 16
    readonly property int s5: 24
    readonly property int s6: 32
    readonly property int s7: 48
    readonly property int radius: 0
    readonly property int border: 1
    readonly property int rowH: 48
    readonly property int ctlH: 26
    readonly property int snap: 120
    readonly property int move: 220
    readonly property int ease: Easing.OutCubic
"""

lines = [
    "// Generated from Nightgrid's tokens.json by gen-tokens.py (photon-ui). Do not edit.\n",
    "pragma Singleton\n",
    "import QtQuick\n\n",
    "QtObject {\n",
    f'    readonly property string source: "{t["source"]["repo"]}@{t["source"]["ref"]}"\n',
]
lines += [col(k) for k in ("bg-0", "bg-1", "bg-2", "line", "rule-2", "text-0", "text-1", "text-2", "text-3",
                           "cyan", "magenta", "danger", "ok", "warn", "mint")]
lines += [
    f'    readonly property color on_accent: "{t["on-accent"]}"\n',
    "    // Desktop roles: neutrals lead, red is the one accent (Roben, 2026-12-01)\n",
    "    readonly property color primary: text_0\n",
    "    readonly property color secondary: magenta\n",
    "    // The dossier style: the one red mark, and the roles of the type.\n",
    "    readonly property color signal: magenta\n",
    f'    readonly property string fontSerif: "{d.get("fonts", {}).get("serif", f["display"])}"\n',
    "    readonly property real labelTracking: 0.2\n",
    "    readonly property real ghostOpacity: 0.05\n",
    f'    readonly property int telemetryInterval: {int(1000 / motion.get("telemetry-hz", 1))}\n',
    f'    readonly property int blinkPeriod: {motion.get("blink-period-ms", 2000)}\n',
    f'    readonly property int planetLoop: {motion.get("planet-loop-s", 24) * 1000}\n',
    f'    readonly property string fontDisplay: "{f["display"]}"\n',
    f'    readonly property string fontMono: "{f["mono"]}"\n',
    f'    readonly property int chamfer: {g["chamfer"]}\n',
    f'    readonly property int chamferSm: {g["chamfer-sm"]}\n',
    "    readonly property int hit: 28\n",
    "    readonly property real tracking: 0.14\n",
    "    readonly property int fsXs: 11\n    readonly property int fsSm: 12\n    readonly property int fsMd: 13\n",
    "    readonly property int fsLg: 16\n    readonly property int fsXl: 22\n",
    "    readonly property int durFast: 120\n    readonly property int dur: 160\n    readonly property int durSlow: 200\n",
    RYOKU_ROLES,
    "}\n",
]
open(out, "w").write("".join(lines))
