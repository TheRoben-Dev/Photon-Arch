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
g = t["geometry"]
f = t["fonts"]

def col(name):
    return f'    readonly property color {name.replace("-", "_")}: "{c[name]}"\n'

lines = [
    "// Generated from Nightgrid's tokens.json by gen-tokens.py (photon-ui). Do not edit.\n",
    "pragma Singleton\n",
    "import QtQuick\n\n",
    "QtObject {\n",
    f'    readonly property string source: "{t["source"]["repo"]}@{t["source"]["ref"]}"\n',
]
lines += [col(k) for k in ("bg-0", "bg-1", "bg-2", "line", "text-0", "text-1", "cyan", "magenta", "danger", "ok", "warn", "mint")]
lines += [
    f'    readonly property color on_accent: "{t["on-accent"]}"\n',
    "    // Desktop roles: neutrals lead, red is the one accent (Roben, 2026-12-01)\n",
    "    readonly property color primary: text_0\n",
    "    readonly property color secondary: magenta\n",
    f'    readonly property string fontDisplay: "{f["display"]}"\n',
    f'    readonly property string fontMono: "{f["mono"]}"\n',
    f'    readonly property int chamfer: {g["chamfer"]}\n',
    f'    readonly property int chamferSm: {g["chamfer-sm"]}\n',
    "    readonly property int hit: 28\n",
    "    readonly property real tracking: 0.14\n",
    "    readonly property int fsXs: 11\n    readonly property int fsSm: 12\n    readonly property int fsMd: 13\n",
    "    readonly property int fsLg: 16\n    readonly property int fsXl: 22\n",
    "    readonly property int durFast: 120\n    readonly property int dur: 160\n    readonly property int durSlow: 200\n",
    "}\n",
]
open(out, "w").write("".join(lines))
