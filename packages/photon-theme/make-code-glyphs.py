#!/usr/bin/env python3
"""Writes code-glyphs.json: the outlines of A-Z, 0-9 and a few marks from
JetBrains Mono Bold (OFL 1.1), for the file-type codes on document icons
(dossier rule: codes, not pictures of foreign glyphs). The package build has
no font tools, so this runs once by hand (needs fontTools):

    ./make-code-glyphs.py /usr/share/fonts/TTF/JetBrainsMono-Bold.ttf
"""
import json
import pathlib
import sys

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-."

font = TTFont(sys.argv[1])
gs, cmap = font.getGlyphSet(), font.getBestCmap()
upm = font["head"].unitsPerEm
out = {"source": "JetBrains Mono Bold, OFL-1.1", "upm": upm,
       "advance": gs[cmap[ord("A")]].width, "cap": font["OS/2"].sCapHeight, "glyphs": {}}
for ch in CHARS:
    pen = SVGPathPen(gs)
    gs[cmap[ord(ch)]].draw(pen)
    out["glyphs"][ch] = pen.getCommands()
pathlib.Path(__file__).with_name("code-glyphs.json").write_text(json.dumps(out, separators=(",", ":")))
