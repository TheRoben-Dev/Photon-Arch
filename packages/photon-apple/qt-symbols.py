#!/usr/bin/env python3
"""Write the Qt catalogues behind "Apple symbols in every KDE app" (D-25).

qt_en_Psym.ts: the ⌘ key is Meta, so Meta -> ⌘ and Control -> ⌃.
qt_en_Pmac.ts: Mac-style shortcuts are on (keyd makes ⌘ act as Control),
               so Control -> ⌘ and Meta -> ❖.
Both only rename words QKeySequence prints in the "QShortcut" context; every
other string falls through to Qt's own English catalogue. lrelease turns them
into .qm files. Usage: qt-symbols.py OUTDIR
"""
import sys
from pathlib import Path
from xml.sax.saxutils import escape

HAIR = " "  # an empty translation counts as "untranslated", so join with a hair space
KEYS = {
    "Shift": "⇧", "Alt": "⌥", "+": HAIR,
    "Backspace": "⌫", "Return": "↩", "Enter": "⌤", "Del": "⌦", "Esc": "⎋", "Tab": "⇥",
    "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "PgUp": "⇞", "PgDown": "⇟",
    "Home": "↖", "End": "↘",
}
VARIANTS = {
    "en_Psym": {"Ctrl": "⌃", "Meta": "⌘"},
    "en_Pmac": {"Ctrl": "⌘", "Meta": "❖"},
}

out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
for tag, mods in VARIANTS.items():
    msgs = "".join(
        f"    <message>\n        <source>{escape(src)}</source>\n        <translation>{escape(dst)}</translation>\n    </message>\n"
        for src, dst in {**mods, **KEYS}.items())
    (out / f"qt_{tag}.ts").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<!DOCTYPE TS>\n'
        f'<TS version="2.1" language="en">\n<context>\n    <name>QShortcut</name>\n{msgs}</context>\n</TS>\n',
        encoding="utf-8")
