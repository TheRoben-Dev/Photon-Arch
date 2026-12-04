"""Photon's action icons: the one-colour glyphs of menus, toolbars and buttons
(Breeze's `actions` context, 2,229 names, 4,354 with their -symbolic and -rtl
twins), plus the busy spinner (`animations`) and the emoji faces (`emotes`).
Until 2026-12-04 these were Breeze's own; Roben's rule is that no stock icon
is left (2026-12-01) and that the last ones are drawn in the dossier style
(2026-12-04).

Same drawing rules as every small Photon icon (`nightgrid_icons.bare`): line
glyphs on a 64 grid, square caps, mitred corners, the colour scheme's text
colour. An action is a base glyph, sometimes with a modifier in the bottom
right corner (add, remove, edit, ...); with a modifier the base shrinks into
the top left so the two never touch, because Qt's SVG renderer has no masks
to cut one out of the other.

How a name gets its picture, first match wins:
  EXACT     names that need a particular drawing
  RULES     (pattern, glyph) on what the name says
  MODIFIERS (pattern, corner mark) for the corner
Names that match no rule keep Breeze's drawing; `ci` lists them (they belong
to applications Photon doesn't ship: Gnumeric, LabPlot, Umbrello, Step...).
"""
import pathlib
import re

import nightgrid_icons  # noqa: F401  (adds its glyphs to GLYPHS)
from nightgrid_svg import GLYPHS, _svg

# --- Glyphs ----------------------------------------------------------------------
# Only what GLYPHS (nightgrid_svg + nightgrid_icons) doesn't already have.
A = {
    # arrows
    "arrow-right": "M10,32 H52 M38,18 L52,32 L38,46",
    "arrow-left": "M54,32 H12 M26,18 L12,32 L26,46",
    "arrow-up": "M32,54 V12 M18,26 L32,12 L46,26",
    "arrow-down": "M32,10 V52 M18,38 L32,52 L46,38",
    "chev-right": "M24,14 L42,32 L24,50",
    "chev-left": "M40,14 L22,32 L40,50",
    "chev-up": "M14,40 L32,22 L50,40",
    "chev-down": "M14,24 L32,42 L50,24",
    "chev-double-right": "M14,14 L32,32 L14,50 M32,14 L50,32 L32,50",
    "chev-double-left": "M50,14 L32,32 L50,50 M32,14 L14,32 L32,50",
    "to-end": "M16,14 L34,32 L16,50 M48,12 V52",
    "to-start": "M48,14 L30,32 L48,50 M16,12 V52",
    "to-top": "M14,44 L32,26 L50,44 M12,14 H52",
    "to-bottom": "M14,20 L32,38 L50,20 M12,50 H52",
    "jump": "M12,48 V36 L20,28 H50 M38,16 L50,28 L38,40",
    "undo": "M22,14 L10,26 L22,38 M10,26 H40 L52,38 V44 L46,50 H30",
    "redo": "M42,14 L54,26 L42,38 M54,26 H24 L12,38 V44 L18,50 H34",
    "refresh": "M50,22 A20,20 0 1 0 52,36 M52,10 V22 H40",
    "sync": "M12,28 A20,20 0 0 1 48,18 M50,8 V20 H38 M52,36 A20,20 0 0 1 16,46 M14,56 V44 H26",
    "swap": "M12,22 H50 M40,12 L50,22 L40,32 M52,42 H14 M24,32 L14,42 L24,52",
    "expand": "M38,10 H54 V26 M54,10 L36,28 M26,54 H10 V38 M10,54 L28,36",
    "collapse": "M52,12 L36,28 M36,16 V28 H48 M12,52 L28,36 M28,48 V36 H16",
    "move": "M32,8 V56 M8,32 H56 M26,14 L32,8 L38,14 M26,50 L32,56 L38,50 M14,26 L8,32 L14,38 M50,26 L56,32 L50,38",
    "export": "M28,14 H12 V52 H50 V36 M30,34 L54,10 M40,10 H54 V24",
    "import": "M28,14 H12 V52 H50 V36 M52,12 L30,34 M30,20 V34 H44",
    "external": "M28,14 H12 V52 H50 V36 M30,34 L54,10 M40,10 H54 V24",
    "exit": "M38,12 H14 V52 H38 M28,32 H54 M46,24 L54,32 L46,40",
    "enter": "M26,12 H50 V52 H26 M10,32 H36 M28,24 L36,32 L28,40",
    "return": "M52,12 V36 H14 M24,26 L14,36 L24,46",
    "rotate-right": "M46,16 A20,20 0 1 0 52,36 M48,6 V18 H36",
    "rotate-left": "M18,16 A20,20 0 1 1 12,36 M16,6 V18 H28",
    "flip-h": "M32,8 V56 M26,16 L10,48 H26 Z M38,16 L54,48 H38 Z",
    "flip-v": "M8,32 H56 M16,26 L48,10 V26 Z M16,38 L48,54 V38 Z",
    # editing
    "copy": "M22,10 H50 V42 H22 Z M14,22 V54 H42",
    "cut": "M18,40 A7,7 0 1 1 17.9,40 M46,40 A7,7 0 1 1 45.9,40 M22,42 L44,10 M42,42 L20,10",
    "paste": "M16,14 H48 V54 H16 Z M24,10 H40 V18 H24 Z M24,32 H40 M24,42 H34",
    "eraser": "M36,10 L54,28 L30,52 H18 L10,44 Z M22,24 L40,42 M24,52 H54",
    "clear": "M24,14 H54 V50 H24 L10,32 Z M32,24 L46,40 M46,24 L32,40",
    "select": "M10,10 H18 M26,10 H38 M46,10 H54 V18 M54,26 V38 M54,46 V54 H46 M38,54 H26 M18,54 H10 V46 M10,38 V26 M10,18 V10",
    "select-all": "M10,10 H18 M26,10 H38 M46,10 H54 V18 M54,26 V38 M54,46 V54 H46 M38,54 H26 M18,54 H10 V46 M10,38 V26 M10,18 V10 M20,20 H44 V44 H20 Z",
    "lasso": "M14,32 A20,13 0 1 1 30,44 L24,54 M30,44 L22,42",
    "rename": "M8,20 H40 V44 H8 Z M16,28 V36 M48,12 V52 M42,12 H54 M42,52 H54",
    "link": "M28,36 L36,28 M24,26 L16,34 V42 L22,48 H30 L38,40 M40,38 L48,30 V22 L42,16 H34 L26,24",
    "unlink": "M24,26 L16,34 V42 L22,48 H30 L38,40 M40,38 L48,30 V22 L42,16 H34 L26,24 M8,8 L56,56",
    "comment": "M10,12 H54 V44 H28 L16,54 V44 H10 Z M20,24 H44 M20,32 H36",
    "group": "M10,10 H18 M10,10 V18 M54,10 H46 M54,10 V18 M10,54 H18 M10,54 V46 M54,54 H46 M54,54 V46 M18,18 H36 V36 H18 Z M28,28 H46 V46 H28 Z",
    "ungroup": "M12,12 H32 V32 H12 Z M32,32 H52 V52 H32 Z",
    "shred": "M14,10 H50 V30 H14 Z M8,30 H56 M18,36 V54 M26,36 V48 M34,36 V56 M42,36 V50 M50,36 V54",
    # documents
    "doc": "M16,8 H40 L50,18 V56 H16 Z M40,8 V18 H50",
    "doc-text": "M16,8 H40 L50,18 V56 H16 Z M40,8 V18 H50 M24,30 H42 M24,38 H42 M24,46 H34",
    "docs": "M22,6 H44 L52,14 V48 H22 Z M14,16 V58 H44",
    "open": "M8,50 V14 H24 L28,20 H48 V28 M8,50 L16,28 H58 L50,50 Z",
    "save": "M10,10 H46 L54,18 V54 H10 Z M20,10 V24 H42 V10 M18,54 V36 H46 V54",
    "save-all": "M18,6 H48 L56,14 V46 M10,14 H40 L48,22 V56 H10 Z M18,14 V24 H36 V14 M16,56 V40 H42 V56",
    "print": "M18,22 V10 H46 V22 M18,44 H10 V22 H54 V44 H46 M18,36 H46 V54 H18 Z",
    "properties": "M12,10 H52 V54 H12 Z M20,20 H24 M30,20 H44 M20,32 H24 M30,32 H44 M20,44 H24 M30,44 H44",
    "page-setup": "M16,8 H48 V56 H16 Z M22,14 H42 V50 H22 Z",
    "send": "M8,30 L56,10 L40,54 L30,36 Z M30,36 L56,10",
    "scan": "M10,24 V10 H24 M40,10 H54 V24 M54,40 V54 H40 M24,54 H10 V40 M8,32 H56",
    "compare": "M8,12 H28 V52 H8 Z M36,12 H56 V52 H36 Z M14,22 H22 M14,30 H22 M42,22 H50 M42,38 H50",
    "template": "M16,8 H48 V56 H16 Z M16,20 H48 M28,20 V56",
    # view
    "list": "M10,16 H14 M22,16 H54 M10,32 H14 M22,32 H54 M10,48 H14 M22,48 H54",
    "list-ordered": "M10,12 L14,10 V22 M10,22 H18 M24,16 H54 M24,32 H54 M24,48 H54 M10,38 H16 V44 H10 V50 H18",
    "details": "M10,12 H54 V52 H10 Z M10,24 H54 M10,38 H54 M24,12 V52",
    "icons": "M10,10 H26 V26 H10 Z M38,10 H54 V26 H38 Z M10,38 H26 V54 H10 Z M38,38 H54 V54 H38 Z",
    "tree": "M12,10 H24 V22 H12 Z M18,22 V48 H34 M18,34 H34 M34,28 H54 V40 H34 Z M34,42 H54 V54 H34 Z",
    "columns": "M8,12 H56 V52 H8 Z M24,12 V52 M40,12 V52",
    "split-h": "M8,12 H56 V52 H8 Z M32,12 V52",
    "split-v": "M8,12 H56 V52 H8 Z M8,32 H56",
    "fullscreen": "M10,24 V10 H24 M40,10 H54 V24 M54,40 V54 H40 M24,54 H10 V40",
    "restore": "M24,10 V24 H10 M40,10 V24 H54 M54,40 H40 V54 M10,40 H24 V54",
    "sidebar": "M8,12 H56 V52 H8 Z M24,12 V52 M13,20 H19 M13,28 H19",
    "preview": "M8,12 H56 V52 H8 Z M36,12 V52 M42,20 H50 M42,28 H50",
    "sort": "M18,10 V54 M8,44 L18,54 L28,44 M36,16 H56 M36,28 H52 M36,40 H46",
    "sort-up": "M18,54 V10 M8,20 L18,10 L28,20 M36,16 H46 M36,28 H52 M36,40 H56",
    "filter": "M8,12 H56 L38,34 V50 L26,56 V34 Z",
    "eye-off": "M6,32 L20,18 H44 L58,32 L44,46 H20 Z M32,25 A7,7 0 1 1 31.9,25 M10,54 L54,10",
    "zoom-in": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54 M20,28 H36 M28,20 V36",
    "zoom-out": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54 M20,28 H36",
    "zoom-fit": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54 M20,24 V20 H24 M32,20 H36 V24 M36,32 V36 H32 M24,36 H20 V32",
    "zoom-1": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54 M24,22 L28,20 V36",
    "grid-dots": "M14,14 H14.1 M32,14 H32.1 M50,14 H50.1 M14,32 H14.1 M32,32 H32.1 M50,32 H50.1 M14,50 H14.1 M32,50 H32.1 M50,50 H50.1",
    "ruler": "M8,22 H56 V42 H8 Z M16,22 V30 M24,22 V34 M32,22 V30 M40,22 V34 M48,22 V30",
    "guides": "M8,20 H56 M8,44 H56 M20,8 V56 M44,8 V56",
    "hidden": "M10,10 H18 M26,10 H38 M46,10 H54 M10,54 H18 M26,54 H38 M46,54 H54 M10,22 V42 M54,22 V42",
    "calendar-day": "M10,16 H54 V52 H10 Z M10,26 H54 M22,10 V20 M42,10 V20 M26,34 H38 V46 H26 Z",
    "timeline": "M8,32 H56 M16,24 V40 M32,20 V44 M48,26 V38",
    # media
    "pause": "M22,14 V50 M42,14 V50",
    "record": "M32,14 A18,18 0 1 1 31.9,14",
    "skip-next": "M14,14 L38,32 L14,50 Z M48,14 V50",
    "skip-prev": "M50,14 L26,32 L50,50 Z M16,14 V50",
    "seek-fwd": "M8,16 L30,32 L8,48 Z M32,16 L54,32 L32,48 Z",
    "seek-back": "M56,16 L34,32 L56,48 Z M32,16 L10,32 L32,48 Z",
    "eject": "M12,38 L32,14 L52,38 Z M12,50 H52",
    "repeat": "M14,34 V24 H48 M40,16 L48,24 L40,32 M50,30 V40 H16 M24,32 L16,40 L24,48",
    "repeat-one": "M14,34 V24 H48 M40,16 L48,24 L40,32 M50,30 V40 H16 M24,32 L16,40 L24,48 M30,30 L33,28 V36",
    "shuffle": "M8,20 H18 L40,44 H54 M46,36 L54,44 L46,52 M8,44 H18 L24,37 M32,28 L40,20 H54 M46,12 L54,20 L46,28",
    "playlist": "M8,14 H40 M8,26 H40 M8,38 H26 M40,38 V56 M34,50 H40 M40,38 L52,34",
    "album": "M10,10 H54 V54 H10 Z M32,22 A10,10 0 1 1 31.9,22 M32,31 H32.1",
    "track": "M24,46 V14 L46,10 V40 M24,46 H16 V38 H24 M46,40 H38 V32 H46",
    "equalizer": "M14,54 V34 M14,24 V10 M8,28 H20 M32,54 V44 M32,34 V10 M26,40 H38 M50,54 V28 M50,18 V10 M44,22 H56",
    "waveform": "M6,32 H12 M16,24 V40 M24,14 V50 M32,22 V42 M40,10 V54 M48,24 V40 M52,32 H58",
    # format
    "bold": "M18,10 H36 L44,18 V24 L38,30 H18 Z M18,30 H40 L48,38 V46 L40,54 H18 Z M18,10 V54",
    "italic": "M26,10 H48 M16,54 H38 M37,10 L27,54",
    "underline": "M18,10 V32 L26,42 H38 L46,32 V10 M14,54 H50",
    "strike": "M46,16 L40,10 H24 L16,18 V24 L22,30 M10,32 H54 M42,34 L48,40 V46 L40,54 H24 L18,48",
    "align-left": "M10,12 H54 M10,24 H38 M10,36 H54 M10,48 H38",
    "align-center": "M10,12 H54 M18,24 H46 M10,36 H54 M18,48 H46",
    "align-right": "M10,12 H54 M26,24 H54 M10,36 H54 M26,48 H54",
    "align-justify": "M10,12 H54 M10,24 H54 M10,36 H54 M10,48 H54",
    "indent-more": "M10,12 H54 M28,24 H54 M28,36 H54 M10,48 H54 M10,22 L18,30 L10,38",
    "indent-less": "M10,12 H54 M28,24 H54 M28,36 H54 M10,48 H54 M18,22 L10,30 L18,38",
    "text-size": "M8,54 L22,18 L36,54 M13,42 H31 M40,30 L48,10 L56,30 M43,22 H53",
    "case": "M6,48 L18,16 L30,48 M10,38 H26 M50,30 A8,9 0 1 0 50.1,48 M58,28 V48",
    "fill": "M14,30 L32,12 L50,30 L32,48 Z M50,40 L54,48 L50,54 L46,48 Z M8,56 H56",
    "stroke": "M10,14 H54 V50 H10 Z",
    "color": "M32,10 A22,22 0 1 1 31.9,10 M32,10 V54 M14,20 L50,44",
    "picker": "M44,8 L56,20 L48,28 L36,16 Z M42,22 L18,46 L12,52 L10,56 L14,54 L20,48 Z",
    "quote": "M12,22 H26 V34 L20,44 M38,22 H52 V34 L46,44",
    "symbol": "M44,12 A14,14 0 0 0 20,22 V42 L14,52 H50 M14,34 H38",
    "border": "M10,10 H54 V54 H10 Z M32,18 V22 M32,30 V34 M32,42 V46 M18,32 H22 M30,32 H34 M42,32 H46",
    "table-row": "M10,12 H54 V52 H10 Z M10,26 H54 M10,40 H54",
    "table-col": "M10,12 H54 V52 H10 Z M24,12 V52 M40,12 V52",
    "merge": "M10,12 H54 V52 H10 Z M24,32 H40 M30,26 L24,32 L30,38 M34,26 L40,32 L34,38",
    "percent": "M14,52 L50,12 M18,14 A5,5 0 1 1 17.9,14 M46,40 A5,5 0 1 1 45.9,40",
    "currency": "M32,8 V56 M44,18 L40,14 H24 L18,20 V26 L24,32 H40 L46,38 V44 L40,50 H22 L18,46",
    # drawing / objects
    "line": "M12,52 L52,12",
    "rect": "M10,14 H54 V50 H10 Z",
    "ellipse": "M32,12 A22,20 0 1 1 31.9,12",
    "polygon": "M32,8 L56,26 L46,54 H18 L8,26 Z",
    "polyline": "M8,50 L22,18 L38,40 L56,12",
    "curve": "M8,52 C14,10 50,54 56,12",
    "bezier": "M8,48 C20,10 44,10 56,48 M8,48 H8.1 M56,48 H56.1 M20,14 H44",
    "path": "M10,50 L24,24 L40,40 L54,14 M10,50 H10.1 M24,24 H24.1 M40,40 H40.1 M54,14 H54.1",
    "node": "M26,26 H38 V38 H26 Z M8,32 H26 M38,32 H56",
    "spiral": "M32,32 H38 V24 H24 V40 H46 V16 H16 V48 H54",
    "arrow-draw": "M10,54 L50,14 M30,14 H50 V34",
    "text-tool": "M12,12 H52 M32,12 V54 M24,54 H40",
    "brush-tool": "M44,10 L54,20 L30,44 L20,34 Z M20,34 L12,52 L30,44",
    "spray": "M24,22 H40 V54 H24 Z M28,22 V14 H36 V22 M44,12 H44.1 M50,8 H50.1 M50,18 H50.1 M56,12 H56.1",
    "bucket": "M12,30 L30,12 L52,34 L34,52 Z M12,30 H40 M54,42 L58,50 L54,56 L50,50 Z",
    "crop": "M18,8 V46 H56 M8,18 H46 V56",
    "resize": "M10,54 L54,10 M38,10 H54 V26 M26,54 H10 V38",
    "rotate": "M46,16 A20,20 0 1 0 52,36 M48,6 V18 H36",
    "shear": "M20,14 H56 L44,50 H8 Z",
    "perspective": "M20,14 H44 L56,50 H8 Z",
    "transform": "M14,14 H50 V50 H14 Z M10,10 H18 V18 H10 Z M46,10 H54 V18 H46 Z M10,46 H18 V54 H10 Z M46,46 H54 V54 H46 Z",
    "align-obj-left": "M10,8 V56 M18,16 H46 V28 H18 Z M18,36 H34 V48 H18 Z",
    "align-obj-right": "M54,8 V56 M18,16 H46 V28 H18 Z M30,36 H46 V48 H30 Z",
    "align-obj-top": "M8,10 H56 M16,18 H28 V46 H16 Z M36,18 H48 V34 H36 Z",
    "align-obj-bottom": "M8,54 H56 M16,18 H28 V46 H16 Z M36,30 H48 V46 H36 Z",
    "align-obj-hcenter": "M32,8 V56 M18,16 H46 V28 H18 Z M24,36 H40 V48 H24 Z",
    "align-obj-vcenter": "M8,32 H56 M16,18 H28 V46 H16 Z M36,24 H48 V40 H36 Z",
    "distribute-h": "M8,10 V54 M56,10 V54 M18,22 H26 V42 H18 Z M38,22 H46 V42 H38 Z",
    "distribute-v": "M10,8 H54 M10,56 H54 M22,18 H42 V26 H22 Z M22,38 H42 V46 H22 Z",
    "layer": "M32,10 L54,22 L32,34 L10,22 Z M10,32 L32,44 L54,32",
    "raise": "M12,26 H40 V54 H12 Z M24,10 H52 V38 M24,10 V26",
    "lower": "M24,10 H52 V38 H40 M12,26 H40 V54 H12 Z",
    "snap": "M14,10 V30 L22,38 H42 L50,30 V10 M14,10 H24 V28 H40 V10 H50 M14,20 H24 M40,20 H50",
    "magnet": "M14,10 V30 L22,38 H42 L50,30 V10 M14,10 H24 V28 H40 V10 H50 M14,20 H24 M40,20 H50 M32,46 V56",
    "image": "M12,16 H52 V48 H12 Z M12,42 L26,28 L36,38 L42,32 L52,42 M40,24 H44",
    "pixel": "M10,10 H22 V22 H10 Z M26,26 H38 V38 H26 Z M42,42 H54 V54 H42 Z M42,10 H54 V22 H42 Z M10,42 H22 V54 H10 Z",
    "contrast": "M32,10 A22,22 0 1 1 31.9,10 M32,10 V54",
    "mask": "M10,10 H54 V54 H10 Z M32,20 A12,12 0 1 1 31.9,20",
    "face": "M32,10 A22,22 0 1 1 31.9,10 M24,26 H24.1 M40,26 H40.1 M24,40 H40",
    # mail & people
    "mail": "M8,14 H56 V50 H8 Z M8,14 L32,34 L56,14",
    "mail-open": "M8,26 L32,10 L56,26 V54 H8 Z M8,26 L32,42 L56,26",
    "reply": "M24,14 L10,28 L24,42 M10,28 H38 L50,40 V52",
    "reply-all": "M30,14 L16,28 L30,42 M18,14 L4,28 L18,42 M16,28 H40 L52,40 V52",
    "forward": "M40,14 L54,28 L40,42 M54,28 H26 L14,40 V52",
    "inbox": "M8,36 L16,12 H48 L56,36 V52 H8 Z M8,36 H22 L26,42 H38 L42,36 H56",
    "outbox": "M8,36 V52 H56 V36 M32,40 V10 M22,20 L32,10 L42,20",
    "attach": "M42,22 L24,40 V46 L28,50 H34 L52,32 V22 L44,14 H36 L14,36 V46 L22,54",
    "flag": "M14,56 V8 M14,10 H50 L42,22 L50,34 H14",
    "junk": "M16,18 H48 M26,18 V12 H38 V18 M20,18 L23,52 H41 L44,18 M26,28 L38,44 M38,28 L26,44",
    "contact": "M10,10 H54 V54 H10 Z M32,18 A7,7 0 1 1 31.9,18 M18,46 V42 L24,36 H40 L46,42 V46",
    "users": "M24,12 A8,8 0 1 1 23.9,12 M6,52 V44 L14,36 H34 L42,44 V52 M44,14 A7,7 0 1 1 43.9,14 M46,34 H50 L58,42 V50",
    "chat": "M8,10 H44 V36 H22 L12,44 V36 H8 Z M50,22 H56 V48 H52 V56 L42,48 H26 V42",
    "phone-call": "M12,8 H24 L28,20 L22,26 L38,42 L44,36 L56,40 V52 L50,56 C28,56 8,36 8,14 Z",
    "presence": "M32,14 A18,18 0 1 1 31.9,14",
    "at": "M42,32 A10,10 0 1 1 41.9,32 M42,24 V38 L48,44 H52 L56,38 V30 A24,24 0 1 0 44,52",
    # system
    "close": "M14,14 L50,50 M50,14 L14,50",
    "plus": "M32,10 V54 M10,32 H54",
    "minus": "M10,32 H54",
    "ok": "M10,34 L24,48 L54,16",
    "cancel": "M32,8 A24,24 0 1 1 31.9,8 M15,15 L49,49",
    "help": "M32,8 A24,24 0 1 1 31.9,8 M24,24 V22 L28,18 H36 L40,22 V28 L32,34 V38 M32,46 H32.1",
    "info-circle": "M32,8 A24,24 0 1 1 31.9,8 M32,20 H32.1 M28,30 H32 V46 M26,46 H38",
    "hint": "M24,40 V34 L18,26 V18 L26,10 H38 L46,18 V26 L40,34 V40 Z M26,48 H38 M28,56 H36",
    "configure": "M32,20 A12,12 0 1 1 31.9,20 M32,8 V14 M32,50 V56 M8,32 H14 M50,32 H56 M15,15 L19,19 M45,45 L49,49 M49,15 L45,19 M15,49 L19,45",
    "run": "M14,10 L50,32 L14,54 Z",
    "debug-step": "M10,20 H40 L50,30 V44 M42,38 L50,46 L58,38 M14,48 H22",
    "breakpoint": "M32,14 A18,18 0 1 1 31.9,14 M32,22 A10,10 0 1 1 31.9,22",
    "branch": "M20,10 V54 M44,10 A6,6 0 1 1 43.9,10 M44,22 V28 L38,34 H26 L20,40",
    "commit": "M32,22 A10,10 0 1 1 31.9,22 M8,32 H22 M42,32 H56",
    "diff": "M20,10 V30 M10,20 H30 M34,44 H54 M12,56 L52,8",
    "bookmark": "M16,8 H48 V56 L32,44 L16,56 Z",
    "tag": "M8,8 H32 L56,32 L32,56 L8,32 Z M20,20 H20.1",
    "tab": "M8,52 V18 H28 V26 H56 V52 Z M8,26 H28",
    "notification": "M16,44 L20,38 V26 L26,16 H38 L44,26 V38 L48,44 Z M28,51 H36 M32,10 V16",
    "password": "M8,22 H56 V42 H8 Z M18,32 H18.1 M28,32 H28.1 M38,32 H38.1 M46,36 H50",
    "unlock": "M18,30 H46 V52 H18 Z M24,30 V20 L28,14 H36 L40,20 V22 M32,38 V44",
    "location": "M32,56 L16,32 V22 L24,10 H40 L48,22 V32 Z M32,20 A6,6 0 1 1 31.9,20",
    "map": "M8,14 L24,8 L40,14 L56,8 V50 L40,56 L24,50 L8,56 Z M24,8 V50 M40,14 V56",
    "globe": "M32,10 A22,22 0 1 1 31.9,10 M10,32 H54 M32,10 C22,20 22,44 32,54 M32,10 C42,20 42,44 32,54",
    "dots-h": "M14,32 H14.1 M32,32 H32.1 M50,32 H50.1",
    "dots-v": "M32,14 H32.1 M32,32 H32.1 M32,50 H32.1",
    "menu": "M10,16 H54 M10,32 H54 M10,48 H54",
    "pin-tool": "M24,8 H40 M28,8 V24 L18,34 H46 L36,24 V8 M32,34 V56",
    "unpin": "M24,8 H40 M28,8 V24 L18,34 H46 L36,24 V8 M32,34 V56 M10,54 L54,10",
    "drag": "M20,14 H20.1 M32,14 H32.1 M44,14 H44.1 M20,32 H20.1 M32,32 H32.1 M44,32 H44.1 M20,50 H20.1 M32,50 H32.1 M44,50 H44.1",
    "window-new": "M10,12 H54 V52 H10 Z M10,22 H54",
    "window-min": "M12,46 H52",
    "window-max": "M12,12 H52 V52 H12 Z",
    "window-restore": "M20,20 H50 V50 H20 Z M14,40 V14 H40",
    "window-dup": "M18,10 H54 V42 M10,18 H46 V54 H10 Z M10,26 H46",
    "keep-above": "M10,12 H54 V40 H10 Z M32,56 V46 M24,52 L32,44 L40,52",
    "keep-below": "M10,24 H54 V52 H10 Z M32,8 V18 M24,12 L32,20 L40,12",
    "shade": "M10,12 H54 V24 H10 Z M24,32 L32,40 L40,32",
    "desktop-all": "M8,8 H28 V28 H8 Z M36,8 H56 V28 H36 Z M8,36 H28 V56 H8 Z M36,36 H56 V56 H36 Z",
    "activity": "M8,32 H20 L26,18 L34,48 L40,28 L44,32 H56",
    "battery-act": "M8,20 H50 V44 H8 Z M50,27 H56 V37 H50 M16,28 V36 M24,28 V36",
    "cpu": "M20,20 H44 V44 H20 Z M26,20 V12 M38,20 V12 M26,44 V52 M38,44 V52 M20,26 H12 M20,38 H12 M44,26 H52 M44,38 H52",
    "trash-act": "M16,18 H48 M26,18 V12 H38 V18 M20,18 L23,52 H41 L44,18 M28,26 V44 M36,26 V44",
    "box-act": "M32,8 L54,20 V44 L32,56 L10,44 V20 Z M10,20 L32,32 L54,20 M32,32 V56",
    "folder-act": "M8,18 H24 L28,24 H56 V50 H8 Z",
    "home-act": "M12,32 L32,12 L52,32 M18,28 V52 H46 V28",
    "chart-bar": "M10,10 V54 H54 M20,44 V34 M30,44 V24 M40,44 V30 M50,44 V16",
    "chart-line": "M10,10 V54 H54 M16,44 L28,30 L38,38 L52,18",
    "chart-pie": "M32,10 A22,22 0 1 1 10,32 H32 Z M38,8 A20,20 0 0 1 56,26 H38 Z",
    "function": "M44,12 L38,10 L32,14 L26,54 L20,56 L14,54 M18,28 H40",
    "sum": "M48,12 H14 L32,32 L14,52 H48",
    "sqrt": "M8,36 L16,32 L26,54 L36,10 H56",
    "math": "M14,20 H30 M22,12 V28 M36,20 H52 M14,44 H30 M36,40 L52,52 M52,40 L36,52",
    "lightning": "M36,8 L16,36 H30 L26,56 L48,26 H34 Z",
    "star-act": "M32,10 L38,26 L55,26 L41,36 L46,53 L32,43 L18,53 L23,36 L9,26 L26,26 Z",
    "heart-act": "M32,54 L10,32 V22 L18,12 H26 L32,20 L38,12 H46 L54,22 V32 Z",
    "thumb": "M8,28 H18 V54 H8 Z M18,30 L30,10 H34 V26 H52 L56,32 L50,54 H18",
    "rss": "M12,52 H12.1 M12,36 A16,16 0 0 1 28,52 M12,20 A32,32 0 0 1 44,52",
    "share-act": "M10,28 H18 V36 H10 Z M44,10 H52 V18 H44 Z M44,46 H52 V54 H44 Z M18,30 L44,16 M18,34 L44,48",
    "qr": "M10,10 H26 V26 H10 Z M38,10 H54 V26 H38 Z M10,38 H26 V54 H10 Z M38,38 H44 V44 H38 Z M50,50 H54 V54 H50 Z M16,16 H20 V20 H16 Z M44,16 H48 V20 H44 Z M16,44 H20 V48 H16 Z",
    "barcode": "M10,12 V52 M16,12 V52 M20,12 V52 M28,12 V52 M34,12 V52 M38,12 V52 M46,12 V52 M54,12 V52",
    "key-act": "M14,32 L22,24 L30,32 L22,40 Z M30,32 H54 M46,32 V42 M54,32 V40",
    "terminal-act": "M8,12 H56 V52 H8 Z M16,24 L26,32 L16,40 M30,42 H44",
    "code-act": "M24,18 L10,32 L24,46 M40,18 L54,32 L40,46 M36,12 L28,52",
    "bug-act": "M22,22 H42 V46 L36,52 H28 L22,46 Z M26,22 V16 L22,10 M38,22 V16 L42,10 M22,30 H10 M22,40 H12 M42,30 H54 M42,40 H52 M32,28 V46",
    "translate-act": "M10,14 H34 M22,10 V14 M30,14 L14,34 M16,22 L30,34 M34,54 L44,28 L54,54 M38,46 H50",
    "spell": "M8,40 L18,12 L28,40 M11,32 H25 M34,12 V40 H44 L50,34 L44,26 H34 M34,26 H42 L46,20 L42,12 H34 M20,50 L28,56 L48,46",
    "keyboard-act": "M8,18 H56 V46 H8 Z M16,26 H16.1 M24,26 H24.1 M32,26 H32.1 M40,26 H40.1 M48,26 H48.1 M20,38 H44",
    "mouse-act": "M22,10 H42 L46,16 V46 L40,54 H24 L18,46 V16 Z M32,10 V26 M18,26 H46",
    "monitor": "M10,14 H54 V42 H10 Z M24,52 H40 M32,42 V52",
    "camera-act": "M8,20 H20 L24,14 H40 L44,20 H56 V50 H8 Z M32,27 A8,8 0 1 1 31.9,27",
    "speaker-act": "M10,24 H20 L32,12 V52 L20,40 H10 Z M40,24 L46,32 L40,40 M46,16 L56,32 L46,48",
    "mic-act": "M26,10 H38 V34 H26 Z M18,28 V36 L24,42 H40 L46,36 V28 M32,42 V54 M24,54 H40",
    "network-act": "M32,12 V26 M14,40 V32 H50 V40 M8,40 H20 V52 H8 Z M26,40 H38 V52 H26 Z M44,40 H56 V52 H44 Z",
    "cloud-act": "M18,46 H48 L54,40 V34 L48,28 H44 L38,18 H26 L20,26 H16 L10,32 V40 Z",
    "download-act": "M32,10 V40 M20,28 L32,40 L44,28 M12,52 H52",
    "upload-act": "M32,40 V10 M20,22 L32,10 L44,22 M12,52 H52",
    "clock-act": "M32,10 A22,22 0 1 1 31.9,10 M32,20 V32 L42,38",
    "history": "M14,20 A22,22 0 1 1 10,34 M8,12 V22 H18 M32,20 V32 L42,38",
    "timer": "M32,16 A20,20 0 1 1 31.9,16 M26,8 H38 M32,8 V16 M32,24 V36 M48,16 L52,20",
    "calendar-act": "M10,16 H54 V52 H10 Z M10,26 H54 M22,10 V20 M42,10 V20 M20,36 H20.1 M32,36 H32.1 M44,36 H44.1 M20,44 H20.1 M32,44 H32.1",
    "game": "M10,24 H54 L58,46 H46 L40,38 H24 L18,46 H6 Z M20,28 V36 M16,32 H24 M44,30 H44.1 M48,34 H48.1",
    "dice": "M10,10 H54 V54 H10 Z M22,22 H22.1 M42,22 H42.1 M32,32 H32.1 M22,42 H22.1 M42,42 H42.1",
    "trophy": "M20,10 H44 V26 L38,34 H26 L20,26 Z M20,14 H12 V22 L20,26 M44,14 H52 V22 L44,26 M32,34 V46 M22,54 H42 M26,46 H38 V54",
    "lightbulb": "M24,40 V34 L18,26 V18 L26,10 H38 L46,18 V26 L40,34 V40 Z M26,48 H38 M28,56 H36",
    "wizard": "M10,54 L40,24 M36,20 L44,28 M46,8 V16 M42,12 H50 M54,26 V32 M51,29 H57",
    "power-act": "M32,10 V30 M20,18 A20,20 0 1 0 44,18",
    "moon-act": "M40,10 A22,22 0 1 0 54,36 A16,16 0 0 1 40,10 Z",
    "lock-act": "M18,30 H46 V52 H18 Z M24,30 V20 L28,14 H36 L40,20 V30 M32,38 V44",
    "shield-act": "M32,8 L52,16 V34 L32,56 L12,34 V16 Z",
    "user-act": "M32,12 A9,9 0 1 1 31.9,12 M12,54 V46 L20,38 H44 L52,46 V54",
    "search-act": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54",
    "eye-act": "M6,32 L20,18 H44 L58,32 L44,46 H20 Z M32,25 A7,7 0 1 1 31.9,25",
    "pen-act": "M42,10 L54,22 L24,52 H12 V40 Z M36,16 L48,28",
    "info-act": "M32,12 H32.1 M26,26 H32 V50 M24,50 H40",
    "warning-act": "M32,8 L58,54 H6 Z M32,24 V40 M32,47 H32.1",
    "error-act": "M22,8 H42 L56,22 V42 L42,56 H22 L8,42 V22 Z M24,24 L40,40 M40,24 L24,40",
    "question-act": "M22,22 V16 L28,10 H38 L44,16 V24 L32,34 V40 M32,50 H32.1",
    "photo": "M8,20 H20 L24,14 H40 L44,20 H56 V50 H8 Z M32,27 A8,8 0 1 1 31.9,27",
    "video": "M8,20 H42 V44 H8 Z M42,28 L56,20 V44 L42,36",
    "film": "M10,8 H54 V56 H10 Z M18,8 V56 M46,8 V56 M18,20 H46 M18,44 H46 M10,16 H18 M10,26 H18 M10,38 H18 M10,48 H18 M46,16 H54 M46,26 H54 M46,38 H54 M46,48 H54",
    "keyframe": "M32,12 L52,32 L32,52 L12,32 Z",
    "scissors-clip": "M8,14 H56 V50 H8 Z M24,14 V50 M40,14 V50 M28,32 H36",
    "magic": "M10,54 L40,24 M36,20 L44,28 M46,8 V16 M42,12 H50 M54,26 V32 M51,29 H57",
    "atom": "M32,30 H32.1 M32,8 A8,24 0 1 1 31.9,8 M10,22 A24,8 60 1 1 54,42 M10,42 A24,8 -60 1 1 54,22",
    "spinner": "M32,8 V18 M32,46 V56 M8,32 H18 M46,32 H56 M15,15 L22,22 M42,42 L49,49 M49,15 L42,22 M15,49 L22,42",
}
GLYPHS.update({k: v for k, v in A.items() if k not in GLYPHS})

# Corner marks: drawn in the bottom right, 24 units across, at (44, 44).
MARKS = {
    "add": "M44,32 V56 M32,44 H56",
    "remove": "M32,44 H56",
    "delete": "M35,35 L53,53 M53,35 L35,53",
    "edit": "M50,30 L58,38 L40,56 H32 V48 Z",
    "ok": "M32,45 L40,53 L56,35",
    "find": "M42,32 A9,9 0 1 1 41.9,32 M48,48 L56,56",
    "lock": "M34,44 H54 V58 H34 Z M38,44 V38 L41,34 H47 L50,38 V44",
    "link": "M36,52 L52,36 M34,46 V56 H44 M54,42 V32 H44",
    "next": "M32,44 H56 M48,36 L56,44 L48,52",
    "prev": "M56,44 H32 M40,36 L32,44 L40,52",
    "up": "M44,56 V32 M36,40 L44,32 L52,40",
    "down": "M44,32 V56 M36,48 L44,56 L52,48",
    "export": "M34,54 L56,32 M44,32 H56 V44",
    "import": "M56,32 L34,54 M34,42 V54 H46",
    "sync": "M34,40 A10,10 0 0 1 54,40 M54,32 V40 H46 M54,48 A10,10 0 0 1 34,48 M34,56 V48 H42",
    "star": "M44,30 L47,40 H57 L49,46 L52,56 L44,50 L36,56 L39,46 L31,40 H41 Z",
    "clock": "M44,32 A12,12 0 1 1 43.9,32 M44,38 V44 L49,47",
    "warn": "M44,30 L58,56 H30 Z M44,40 V47",
    "user": "M44,30 A5,5 0 1 1 43.9,30 M33,56 V50 L37,46 H51 L55,50 V56",
    "settings": "M44,36 A8,8 0 1 1 43.9,36 M44,30 V33 M44,55 V58 M30,44 H33 M55,44 H58",
    "play": "M36,32 L56,44 L36,56 Z",
    "new": "M44,30 L47,41 L58,44 L47,47 L44,58 L41,47 L30,44 L41,41 Z",
}


# --- Which glyph a name gets -----------------------------------------------------
EXACT = {
    "go-next": "chev-right", "go-previous": "chev-left", "go-up": "chev-up", "go-down": "chev-down",
    "go-first": "to-start", "go-last": "to-end", "go-top": "to-top", "go-bottom": "to-bottom",
    "go-home": "home-act", "go-jump": "jump", "go-parent-folder": "arrow-up",
    "edit-copy": "copy", "edit-cut": "cut", "edit-paste": "paste", "edit-undo": "undo", "edit-redo": "redo",
    "edit-delete": "trash-act", "edit-clear": "clear", "edit-find": "search-act", "edit-rename": "rename",
    "edit-select-all": "select-all", "edit-select": "select", "edit-select-none": "select",
    "document-new": ("doc", "add"), "document-open": "open", "document-save": "save", "document-save-as": ("save", "edit"),
    "document-save-all": "save-all", "document-print": "print", "document-print-preview": ("print", "find"),
    "document-properties": "properties", "document-close": ("doc", "delete"), "document-revert": "undo",
    "document-export": "export", "document-import": "import", "document-send": "send", "document-share": "share-act",
    "document-open-recent": ("open", "clock"), "document-open-folder": "open", "document-page-setup": "page-setup",
    "document-preview": ("doc", "find"), "document-edit": ("doc-text", "edit"), "document-scan": "scan",
    "document-encrypt": ("doc", "lock"), "document-decrypt": ("doc", "lock"), "document-sign": ("doc", "edit"),
    "document-multiple": "docs", "document-duplicate": "docs", "document-replace": ("doc", "sync"),
    "list-add": "plus", "list-remove": "minus", "list-remove-all": "close", "list-add-user": ("user-act", "add"),
    "list-remove-user": ("user-act", "remove"),
    "dialog-ok": "ok", "dialog-ok-apply": "ok", "dialog-apply": "ok", "dialog-cancel": "cancel", "dialog-close": "close",
    "window-close": "close", "tab-close": "close", "application-exit": "exit", "system-log-out": "exit",
    "view-refresh": "refresh", "view-fullscreen": "fullscreen", "view-restore": "restore", "view-filter": "filter",
    "view-list-details": "details", "view-list-icons": "icons", "view-list-tree": "tree", "view-list-text": "list",
    "view-list-compact": "list", "view-sort": "sort", "view-sort-ascending": "sort-up", "view-sort-descending": "sort",
    "view-hidden": "eye-off", "view-visible": "eye-act", "view-preview": "preview", "view-split-left-right": "split-h",
    "view-split-top-bottom": "split-v", "view-left-close": "sidebar", "view-right-close": "preview",
    "zoom-in": "zoom-in", "zoom-out": "zoom-out", "zoom-fit-best": "zoom-fit", "zoom-original": "zoom-1",
    "zoom-fit-page": "zoom-fit", "zoom-fit-width": "zoom-fit", "zoom-fit-height": "zoom-fit",
    "media-playback-start": "run", "media-playback-pause": "pause", "media-playback-stop": "stop",
    "media-skip-forward": "skip-next", "media-skip-backward": "skip-prev", "media-seek-forward": "seek-fwd",
    "media-seek-backward": "seek-back", "media-record": "record", "media-eject": "eject",
    "media-playlist-shuffle": "shuffle", "media-playlist-repeat": "repeat", "media-playlist-repeat-song": "repeat-one",
    "format-text-bold": "bold", "format-text-italic": "italic", "format-text-underline": "underline",
    "format-text-strikethrough": "strike", "format-justify-left": "align-left", "format-justify-center": "align-center",
    "format-justify-right": "align-right", "format-justify-fill": "align-justify", "format-indent-more": "indent-more",
    "format-indent-less": "indent-less", "format-list-ordered": "list-ordered", "format-list-unordered": "list",
    "configure": "configure", "settings-configure": "configure", "help-about": "info-circle", "help-contents": "help",
    "help-hint": "hint", "help-whatsthis": "help", "help-feedback": "comment", "help-donate": "heart-act",
    "system-run": "run", "system-search": "search-act", "system-lock-screen": "lock-act", "system-shutdown": "power-act",
    "system-reboot": "refresh", "system-suspend": "moon-act", "system-hibernate": "moon-act", "system-switch-user": "users",
    "process-stop": "cancel", "mail-send": "send", "mail-reply-sender": "reply", "mail-reply-all": "reply-all",
    "mail-forward": "forward", "mail-attachment": "attach", "mail-mark-junk": "junk", "mail-mark-important": "flag",
    "mail-flag": "flag", "mail-message-new": ("mail", "add"), "mail-receive": "inbox", "mail-send-receive": "sync",
    "mail-read": "mail-open", "mail-unread": "mail", "mail-mark-read": "mail-open", "mail-mark-unread": "mail",
    "bookmark-new": ("bookmark", "add"), "bookmarks": "bookmark", "tag": "tag", "object-locked": "lock-act",
    "object-unlocked": "unlock", "object-rotate-right": "rotate-right", "object-rotate-left": "rotate-left",
    "object-flip-horizontal": "flip-h", "object-flip-vertical": "flip-v", "object-group": "group", "object-ungroup": "ungroup",
    "insert-link": "link", "insert-image": ("image", "add"), "insert-text": ("text-tool", "add"),
    "insert-table": ("table-row", "add"), "insert-horizontal-rule": "minus", "insert-more": "dots-h",
    "application-menu": "menu", "open-menu": "menu", "overflow-menu": "dots-v", "view-more": "dots-h",
    "window-new": "window-new", "window-minimize": "window-min", "window-maximize": "window-max",
    "window-restore": "window-restore", "window-duplicate": "window-dup", "window-pin": "pin-tool", "window-unpin": "unpin",
    "window-keep-above": "keep-above", "window-keep-below": "keep-below", "window-shade": "shade",
    "tab-new": ("tab", "add"), "tab-duplicate": "window-dup", "tab-detach": ("tab", "export"),
    "edit-find-replace": ("search-act", "sync"), "edit-clear-history": ("history", "delete"), "edit-clear-all": "clear",
    "edit-link": "link", "edit-comment": "comment", "edit-group": "group", "edit-move": "move", "edit-reset": "refresh",
    "edit-duplicate": "copy", "edit-clone": "copy", "edit-delete-shred": "shred", "edit-select-lasso": "lasso",
    "edit-select-invert": "select", "edit-guides": "guides", "edit-image": ("image", "edit"),
    "folder-new": ("folder-act", "add"), "folder-open": "open", "folder-sync": ("folder-act", "sync"),
    "user-trash": "trash-act", "trash-empty": ("trash-act", "delete"), "download": "download-act", "upload-media": "upload-act",
    "favorite": "star-act", "starred": "star-act", "non-starred": "star-act", "love": "heart-act",
    "draw-text": "text-tool", "draw-line": "line", "draw-rectangle": "rect", "draw-ellipse": "ellipse",
    "draw-circle": "ellipse", "draw-polygon": "polygon", "draw-polyline": "polyline", "draw-bezier-curves": "bezier",
    "draw-freehand": "curve", "draw-brush": "brush-tool", "draw-eraser": "eraser", "draw-arrow": "arrow-draw",
    "draw-path": "path", "draw-spiral": "spiral", "color-picker": "picker", "color-management": "color",
    "transform-crop": "crop", "transform-move": "move", "transform-rotate": "rotate", "transform-scale": "resize",
    "transform-shear-left": "shear", "transform-shear-right": "shear", "transform-shear-up": "shear",
    "transform-browse": "cursor", "tools-check-spelling": "spell", "tools-report-bug": "bug-act", "tools-wizard": "wizard",
    "games-highscores": "trophy", "games-hint": "lightbulb", "games-solve": "ok", "games-config-options": "configure",
    "run-build": "run", "debug-run": "run", "debug-step-over": "debug-step", "debug-step-into": "arrow-down",
    "debug-step-out": "arrow-up", "debug-execute-to-cursor": "run", "debug-execute-from-cursor": "run",
    "vcs-commit": "commit", "vcs-branch": "branch", "vcs-diff": "diff", "vcs-pull": "download-act", "vcs-push": "upload-act",
    "vcs-merge": "branch", "vcs-update": "sync", "vcs-stash": "box-act", "vcs-stash-pop": "box-act",
    "view-calendar": "calendar-act", "view-calendar-day": "calendar-day", "view-statistics": "chart-bar",
    "view-media-equalizer": "equalizer", "view-media-playlist": "playlist", "view-history": "history",
    "view-time-schedule": "clock-act", "view-pim-contacts": "contact", "view-pim-mail": "mail",
    "view-pim-calendar": "calendar-act", "view-pim-tasks": "list", "view-pim-notes": "comment", "view-pim-news": "rss",
    "view-process-tree": "tree", "view-process-all": "list", "view-process-own": "user-act", "view-process-users": "users",
    "view-grid": "grid-dots", "view-barcode": "barcode", "view-barcode-qr": "qr", "view-certificate": "shield-act",
    "view-presentation": "monitor", "view-financial-transfer": "swap", "view-conversation-balloon": "chat",
    "view-left-new": "sidebar", "view-right-new": "preview", "view-close": "close", "view-task": "ok",
    "dialog-messages": "chat", "dialog-xml-editor": "code-act", "address-book-new": ("contact", "add"),
    "appointment-new": ("calendar-act", "add"), "contact-new": ("contact", "add"), "call-start": "phone-call",
    "call-stop": ("phone-call", "delete"), "im-user": "user-act", "im-user-online": "presence", "im-user-away": "clock-act",
    "im-user-offline": "presence", "im-invisible-user": "eye-off", "im-kick-user": ("user-act", "delete"),
    "im-ban-user": ("user-act", "delete"), "help-keyboard-shortcuts": "keyboard-act", "input-keyboard": "keyboard-act",
    "input-mouse": "mouse-act", "system-switch-user-symbolic": "users", "speedometer": "activity",
    "process-working": "spinner", "gtk-yes": "ok", "gtk-no": "close", "gtk-floppy": "save", "gtk-cdrom": "disc",
    "gtk-convert": "swap", "gtk-authentication": "key-act", "gtk-index": "list", "donate": "heart-act", "pin": "pin-tool",
    "arrow": "arrow-right", "fork": "branch", "license": "certificate", "gradient": "color", "flash": "lightning",
    "compass": "location", "reverse": "swap", "convert": "swap", "contents": "list", "gpg": "key-act", "gpgsm": "key-act",
    "help-donate": "heart-act", "kmouth-phrase": "chat", "food": "heart-act", "itemize": "list", "enum": "list-ordered",
    "measure": "ruler", "modified": "pen-act", "services": "configure", "extension": "puzzle", "exception": "warning-act",
    "anchor": "pin-tool", "city": "location", "region": "select", "pattern": "grid-dots", "depth16to8": "swap", "depth8to16": "swap", "kt-magnet": "magnet", "network-connect": "link", "network-disconnect": "unlink",
    "irc-join-channel": "enter", "irc-close-channel": "close", "irc-voice": "speaker-act", "irc-unvoice": "speaker-act",
    "irc-operator": "shield-act", "irc-remove-operator": ("shield-act", "remove"),
    "media-optical-burn": "record", "media-mount": "disk", "media-repeat-all": "repeat", "media-repeat-none": "repeat",
    "media-repeat-single": "repeat-one", "media-random-tracks-amarok": "shuffle", "media-album-track": "track",
    "media-default-album": "album", "media-default-track": "track", "media-album-cover": "album",
}

RULES = [
    (r"chart|graph|plot|statistic|histogram|bar|pie|kmplot", "chart-line"),
    (r"snap|magnet", "snap"), (r"guide|grid|ruler|kruler", "guides"),
    # how-to-read rules: the name's leading word first, then the words anywhere
    (r"^go-.*(next|forward|right)", "chev-right"), (r"^go-.*(previous|back|left)", "chev-left"),
    (r"^go-.*(up|top)", "chev-up"), (r"^go-.*(down|bottom)", "chev-down"), (r"^go-.*(first|start)", "to-start"),
    (r"^go-.*(last|end)", "to-end"), (r"^go-home", "home-act"), (r"^go-jump", "jump"),
    (r"^arrow-.*(right|next)", "arrow-right"), (r"^arrow-.*(left|prev)", "arrow-left"), (r"^arrow-.*up", "arrow-up"),
    (r"^arrow-.*down", "arrow-down"),
    (r"zoom.*(in|more)$|zoom-in|zoom-select", "zoom-in"), (r"zoom.*(out|less)", "zoom-out"), (r"zoom.*fit|zoom-draw|sticky_zoom", "zoom-fit"),
    (r"zoom-(original|1|natural)|zoom-100", "zoom-1"), (r"^zoom", "zoom-fit"),
    (r"media-playback-(start|play)|media-playlist-play|^player-play|-play$|^run", "run"), (r"pause", "pause"),
    (r"media.*stop|playback-stop|^process-stop", "stop"), (r"skip-forward|skip-next|next-track", "skip-next"),
    (r"skip-backward|skip-prev|previous-track", "skip-prev"), (r"seek-forward|fast-forward", "seek-fwd"),
    (r"seek-backward|rewind", "seek-back"), (r"record", "record"), (r"eject", "eject"), (r"shuffle|random", "shuffle"),
    (r"repeat|loop", "repeat"), (r"playlist", "playlist"), (r"album|cover", "album"), (r"track|music|song|audio", "track"),
    (r"volume|speaker|voice|sound|audio-|irc-voice", "speaker-act"), (r"microphone|mic-|^audio-input", "mic-act"),
    (r"equaliz|mixer", "equalizer"), (r"waveform|^kdenlive-show-audio|audio-wave", "waveform"),
    (r"keyframe", "keyframe"), (r"timeline|kdenlive-.*(track|marker)", "timeline"),
    (r"video|movie|clip|kdenlive", "film"), (r"camera|photo|snapshot|^albumfolder", "photo"),
    (r"format-text-bold|bold|strong", "bold"), (r"italic|slanted|emphasis", "italic"),
    (r"underline", "underline"), (r"strikethrough|strike", "strike"),
    (r"justify-left|align-.*left|text-left", "align-left"), (r"justify-center|text-center", "align-center"),
    (r"justify-right|text-right", "align-right"), (r"justify-fill|justify", "align-justify"),
    (r"indent-more|increase-indent", "indent-more"), (r"indent-less|decrease-indent", "indent-less"),
    (r"list-ordered|numbered", "list-ordered"), (r"list-unordered|bullet", "list"),
    (r"(upper|lower|capital)", "case"), (r"font-size|font-scale|text-size|line-spacing|letter-spacing|word-spacing|kern", "text-size"),
    (r"font|format-text|text_|typewriter|text-|^format-.*text|verbatim", "text-tool"),
    (r"blockquote|quote", "quote"), (r"symbol|special-char|sigma", "symbol"),
    (r"border|cell-?format|tool_cellformatting", "border"), (r"(table|cell).*(row|line)|show_table_row|resizerow", "table-row"),
    (r"(table|cell).*col|show_table_column|resizecol", "table-col"), (r"merge(cell)?|mergecell|split", "merge"),
    (r"percent", "percent"), (r"currency|money|financial|skrooge|credit|account|taxes", "currency"),
    (r"fill-color|color-fill|flood|bucket|^fill", "bucket"), (r"stroke-color|stroke", "stroke"),
    (r"color-?picker|eyedropper|colorpicker", "picker"), (r"colou?r|palette|swatch|^colors", "color"),
    (r"align-vertical-top|align.*top", "align-obj-top"), (r"align-vertical-bottom|align.*bottom", "align-obj-bottom"),
    (r"align-vertical-center|align.*vcenter|align.*middle", "align-obj-vcenter"),
    (r"align-horizontal-center|align.*hcenter|align.*center", "align-obj-hcenter"),
    (r"align-horizontal-left|align.*left", "align-obj-left"), (r"align-horizontal-right|align.*right", "align-obj-right"),
    (r"^align", "align-obj-left"), (r"distribute.*(vertical|top|bottom|y)", "distribute-v"), (r"^distribute", "distribute-h"),
    (r"node", "node"), (r"spiral", "spiral"), (r"bezier|curve|smooth", "bezier"), (r"polyline|freehand|draw-line|line$|straight", "polyline"),
    (r"ellipse|circle|round|disk", "ellipse"), (r"polygon|pentagon|hexagon|star-shape|shapes?$|stateshape|pathshape", "polygon"),
    (r"rect|square|box", "rect"), (r"path|segment|convert-to-path", "path"),
    (r"eraser|erase", "eraser"), (r"brush|paint|draw|pen|pencil|ink|calligra|spray", "brush-tool"),
    (r"crop|trim|ratiocrop", "crop"), (r"resize|scale", "resize"), (r"perspective", "perspective"),
    (r"shear|skew", "shear"), (r"rotate.*(left|ccw|anticlock)|rotate-ccw", "rotate-left"), (r"rotat|roll", "rotate-right"),
    (r"flip.*(vert|v$)|mirror-v", "flip-v"), (r"flip|mirror", "flip-h"), (r"transform|handle", "transform"),
    (r"raise|bring-forward|bring-to-front|layer-.*up|order-front", "raise"),
    (r"lower|send-backward|send-to-back|layer-.*down|order-back", "lower"), (r"layer|stack|composite", "layer"),
    (r"selection|select|lasso|marquee|rect_selection|free_form_selection", "select"),
    (r"ungroup", "ungroup"), (r"group|association|relation|class|uml|umbr|diagram|entity|constraint|realization|structure", "group"),
    (r"mask|transparen|opacity|alpha", "mask"), (r"contrast|brightness|exposure|whitebalance|levels|curves|lighting|redeyes|sharpen|noise|blur|oilpaint|restoration|pixelate|texture|effect|filter-image|imageeffects", "contrast"),
    (r"pixel|pixelart", "pixel"), (r"face|smiley|emoti", "face"),
    (r"image|picture|photo|gwenview|bqm|thumbnail", "image"),
    (r"mail.*(reply-all|reply-list)", "reply-all"), (r"mail.*reply|answer", "reply"), (r"forward|retweet", "forward"),
    (r"attach", "attach"), (r"junk|spam", "junk"), (r"flag|important|mark-task", "flag"),
    (r"mail-(read|mark-read|open)|mail-replied", "mail-open"), (r"inbox|receive|mail-download|mail-queue", "inbox"),
    (r"outbox|mail-send|send|mail-sent|queued", "send"), (r"mail|message|envelope|newsletter|news", "mail"),
    (r"contact|address|vcard|addressbook", "contact"), (r"users|group-|meeting|people|social", "users"),
    (r"user|person|identity|username|im-|presence|kick|ban|usermenu|account", "user-act"),
    (r"chat|conversation|balloon|irc|talk|comment|note|annotat|sticker|sticky", "chat"),
    (r"call|phone|dialpad|dialer|hangup", "phone-call"),
    (r"undo|revert", "undo"), (r"redo", "redo"), (r"refresh|reload|rebuild|recalc|update|sync|restart", "refresh"),
    (r"copy|duplicate|clone", "copy"), (r"cut$|edit-cut|-cut-", "cut"), (r"paste", "paste"),
    (r"rename|filename|label", "rename"), (r"unlink|disconnect|break", "unlink"), (r"link|chain|connect|url|hyperlink|join", "link"),
    (r"clear|clean|wipe|cleanup|unmark", "clear"), (r"shred", "shred"),
    (r"save", "save"), (r"print", "print"), (r"export|ps2pdf|publish|external|output", "export"),
    (r"import|insert-file|input", "import"), (r"open|load|browse", "open"),
    (r"properties|info|details|metadata|inspect", "properties"), (r"page-setup|page|paper|tool_pagelayout|margin", "page-setup"),
    (r"template|wizard_|quickwizard|wizard", "wizard"), (r"compare|diff|equal|unequal|swap", "compare"),
    (r"scan", "scan"), (r"pdf|ps$|dvi|latex|tex|bib|viewps|viewpdf|viewdvi|viewhtml|viewbib|viewlog|viewimage", "doc-text"),
    (r"document|doc|file|text|report|story|script|source|log", "doc-text"),
    (r"folder|directory|place|project", "folder-act"), (r"archive|package|box|zip|stash|bundle|resource", "box-act"),
    (r"search|find|grep|lookup|quickopen|transsearch|query", "search-act"),
    (r"filter|funnel", "filter"), (r"sort", "sort"),
    (r"view-list-tree|tree|outline|hierarch|structure", "tree"), (r"list-details|details|table|sheet|spreadsheet", "details"),
    (r"view-list-icons|icons|thumbnails|gallery|grid", "icons"), (r"list|items|entries|tasks|todo|checklist|checkbox|choice", "list"),
    (r"columns?$|split-left-right|vsplit", "split-h"), (r"split|hsplit|top-bottom", "split-v"),
    (r"fullscreen|expand|maximi|enlarge|unfold", "fullscreen"), (r"restore|collapse|shrink|minimi|fold", "restore"),
    (r"sidebar|panel|dock|pane", "sidebar"), (r"preview|quickview|show|visible|reveal|visibility|eye|watch|look", "eye-act"),
    (r"hide|hidden|invisible|blind", "eye-off"),
    (r"sum|sigma|total", "sum"), (r"sqrt|root|nroot", "sqrt"), (r"function|formula|math|frac|matrix|integral|equation|calcul|minuet|kalgebra", "function"),
    (r"window-(new|open)|new-window", "window-new"), (r"window", "window-restore"), (r"tab", "tab"),
    (r"desktop|virtual|activity|activities", "desktop-all"),
    (r"bookmark", "bookmark"), (r"tag|label|categor", "tag"), (r"star|favou?rite|rating|rate|love|like|heart", "star-act"),
    (r"thumb|vote|approve", "thumb"), (r"notification|bell|alarm|remind", "notification"),
    (r"lock|secure|encrypt|private", "lock-act"), (r"unlock|decrypt|open-lock", "unlock"),
    (r"password|credential|pin-code|key|wallet|certificate|sign|verify|signature", "key-act"),
    (r"shield|security|protect|firewall|operator", "shield-act"),
    (r"location|map|route|gps|globe|world|country|postal|geo|marker", "location"),
    (r"network|lan|ethernet|server|host|remote|ftp|ssh|port|transport", "network-act"),
    (r"download|pull|fetch|get|torrent|kt-", "download-act"), (r"upload|push|put|share", "upload-act"),
    (r"cloud|online|offline|internet|web|browser|http|feed|rss|podcast|lastfm|similar", "globe"),
    (r"history|recent|clock|time|chrono|schedule|timer|smallclock|upcoming", "clock-act"),
    (r"calendar|date|day|week|month|year|appointment|event|today|journal", "calendar-act"),
    (r"configure|settings|preferences|options|setup|config|tweak|properties|tool_|tools|tool", "configure"),
    (r"help|question|faq|whatsthis", "help"), (r"hint|tip|idea|lightbulb|flashlight", "lightbulb"),
    (r"about|info|information", "info-circle"), (r"warn|warning|alert|caution", "warning-act"),
    (r"error|fail|critical|bomb", "error-act"), (r"ok|apply|accept|confirm|check|done|finish|success|complete|task", "ok"),
    (r"cancel|abort|deny|reject|close|exit|quit|escape|stop", "close"),
    (r"terminal|console|shell|konsole|command", "terminal-act"),
    (r"debug|bug|breakpoint|step", "bug-act"), (r"code|xml|html|class|method|function|variable|refactor|object|geany|kdevelop|texcompiler", "code-act"),
    (r"vcs|git|svn|branch|commit|merge|revision|cvs", "branch"),
    (r"games?|play|dice|card|chess|kpat|trophy|highscore|winner|board", "game"),
    (r"translat|language|locale|spell|dictionary|i18n|lang", "translate-act"),
    (r"keyboard|shortcut|key-|input-keyb", "keyboard-act"), (r"mouse|cursor|pointer|click", "mouse-act"),
    (r"monitor|display|screen|video-display|presentation|slideshow|projector", "monitor"),
    (r"battery|power|energy|charge|plug", "battery-act"), (r"cpu|processor|chip|memory|ram|hardware", "cpu"),
    (r"shutdown|power-off|halt", "power-act"), (r"suspend|sleep|hibernate|moon|night", "moon-act"),
    (r"move|drag|pan|grab|hand", "move"), (r"jump|goto|go-to", "jump"),
    (r"next|forward|right|later|after|redo", "chev-right"), (r"previous|prev|back|left|before|earlier", "chev-left"),
    (r"up|top|raise|increase|more|higher|incr", "chev-up"), (r"down|bottom|lower|decrease|less|decr", "chev-down"),
    (r"first|start|begin|home", "to-start"), (r"last|end|finish", "to-end"),
    (r"delete|remove|trash|discard|purge", "trash-act"),
    (r"new|add|create|plus|insert", "plus"), (r"remove|minus|subtract", "minus"),
    (r"menu|hamburger|overflow|more", "menu"), (r"magic|wizard|auto|smart|enhance|boost|ai", "magic"),
    (r"atom|particle|gas|charge|molecule|physic|step_object|spring|force|motor", "atom"),
    (r"edit|modify|change|write|annotate", "pen-act"),
    (r"camera|webcam", "camera-act"), (r"qr", "qr"), (r"barcode", "barcode"),
    (r"application|app|program|launch|exec|process|run|start", "run"),
    (r"view|zoom|look", "eye-act"), (r"donate", "heart-act"), (r"user|person", "user-act"), (r"home", "home-act"),
    (r"sound|music|audio", "speaker-act"), (r"rss|feed|news", "rss"), (r"spinner|working|busy|loading|process", "spinner"),
]

MODIFIERS = [  # matched on the name with "_" read as "-"
    (r"-(add|new|create|insert)(-|$)|^list-add|-new-|^new-|-plus$", "add"),
    (r"-(remove|minus)(-|$)|^list-remove", "remove"), (r"-(delete|close|discard|cancel)(-|$)", "delete"),
    (r"-(edit|rename|modify)(-|$)", "edit"), (r"-(ok|apply|accept|verified|checked|valid)(-|$)", "ok"),
    (r"-(find|search|preview)(-|$)", "find"), (r"-(lock|locked|encrypt|encrypted|secure|private)(-|$)", "lock"),
    (r"-(link|linked|chain)(-|$)", "link"), (r"-(export|send|share)(-|$)", "export"), (r"-(import|receive)(-|$)", "import"),
    (r"-(sync|synchronize|refresh|reload)(-|$)", "sync"), (r"-(favorite|star|starred)(-|$)", "star"),
    (r"-(recent|history|later|schedule)(-|$)", "clock"), (r"-(warning|error|important)(-|$)", "warn"),
    (r"-(user|person)(-|$)", "user"), (r"-(configure|settings|properties|options)(-|$)", "settings"),
]
# The base glyph already says what the mark would (no "plus" with a plus).
_SAYS = {"add": {"plus", "window-new"}, "remove": {"minus", "trash-act"}, "delete": {"close", "cancel", "trash-act", "shred"},
         "edit": {"pen-act", "rename", "brush-tool"}, "ok": {"ok"}, "find": {"search-act", "zoom-in", "zoom-out", "zoom-fit", "zoom-1", "eye-act"},
         "lock": {"lock-act", "key-act", "unlock"}, "link": {"link", "unlink"}, "export": {"export", "send", "upload-act", "share-act"},
         "import": {"import", "inbox", "download-act"}, "sync": {"refresh", "sync"}, "star": {"star-act"},
         "clock": {"clock-act", "history"}, "warn": {"warning-act", "error-act", "flag"}, "user": {"user-act", "users", "contact"},
         "settings": {"configure", "properties"}}


def _bound(pattern):
    """Short plain words match whole words only ("ok" is not in "amarok",
    "box" not in "inbox"); 4-5 letter ones must start a word ("lock" is not
    in "block", "rect" is in "rectangle")."""
    out = []
    for alt in pattern.split("|"):
        if re.fullmatch(r"[a-z0-9]+", alt):
            alt = (rf"(?<![a-z]){alt}(?![a-z])" if len(alt) <= 3 else rf"(?<![a-z]){alt}" if len(alt) <= 5 else alt)
        out.append(alt)
    return re.compile("|".join(out))


_RULES = [(_bound(p), g) for p, g in RULES]
_MODIFIERS = [(re.compile(p), m) for p, m in MODIFIERS]
# Applications' own prefixes say nothing about the picture.
_APP_PREFIX = re.compile(r"^(gnumeric|labplot|amarok|calligra|kt|bqm|step_object|kr|umbrello|kstars|lastfm|minuet|kmouth|"
                         r"skrooge|skg|geany|kdenlive|x)[-_]|[-_](amarok|calligra|cervisia|cvs)(?=$|[-_])")


def glyph_for(name):
    """(glyph, mark) for an action name, or (None, None) to keep Breeze's."""
    base = re.sub(r"(-symbolic)?(-rtl|-ltr)?$", "", re.sub(r"-symbolic-rtl$", "", name))
    base = re.sub(r"-(symbolic)$", "", base)
    if base in EXACT:
        v = EXACT[base]
        return (v, None) if isinstance(v, str) else v
    low = _APP_PREFIX.sub("", _APP_PREFIX.sub("", base.lower()))
    glyph = next((g for pat, g in _RULES if pat.search(low)), None)
    if glyph is None:
        return None, None
    mark = next((m for pat, m in _MODIFIERS if pat.search(low.replace("_", "-"))), None)
    if mark and glyph in _SAYS.get(mark, ()):
        mark = None
    return glyph, mark


def action_svg(glyph, mark=None, mirror=False, width=4.6):
    """One action icon in the colour scheme's text colour."""
    line = ('<path d="{}" class="ColorScheme-Text" stroke="currentColor" stroke-width="{:g}" fill="none" '
            'stroke-linecap="square" stroke-linejoin="miter"/>')
    body = ['<style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#E6EDF3;}</style>']
    inner = []
    if mark:
        # The base shrinks into the top left 40 units; the mark takes the corner.
        inner.append('<g transform="translate(1,1) scale(0.62)">' + line.format(GLYPHS[glyph], width / 0.62) + "</g>")
        inner.append(line.format(MARKS[mark], width * 0.92))
    else:
        inner.append(line.format(GLYPHS[glyph], width))
    if mirror:
        inner = ['<g transform="translate(64,0) scale(-1,1)">'] + inner + ["</g>"]
    return _svg(64, 64, body + inner)


# Emoji faces (`emotes`): the face plate with features per mood.
FACES = {
    "face-smile": "M22,38 L28,44 H36 L42,38", "face-smile-big": "M20,36 H44 L38,46 H26 Z",
    "face-smile-grin": "M20,36 H44 V42 L40,46 H24 L20,42 Z M20,40 H44", "face-laughing": "M18,34 H46 L40,46 H24 Z",
    "face-sad": "M22,46 L28,40 H36 L42,46", "face-crying": "M22,46 L28,40 H36 L42,46 M20,30 V36",
    "face-plain": "M22,42 H42", "face-uncertain": "M22,44 L42,38", "face-worried": "M22,46 L28,40 H36 L42,46 M18,20 L26,22 M46,20 L38,22",
    "face-surprise": "M28,36 H36 V46 H28 Z", "face-wink": "M22,38 L28,44 H36 L42,38 M36,26 H44",
    "face-kiss": "M30,38 L34,41 L30,44 L34,47", "face-raspberry": "M22,38 H42 M30,38 V46 H36 V38",
    "face-angry": "M22,46 L28,40 H36 L42,46 M18,18 L28,24 M46,18 L36,24", "face-cool": "M14,24 H50 M18,24 V30 H28 V24 M36,24 V30 H46 V24 M24,40 L30,44 H38",
    "face-glasses": "M16,26 H28 V32 H16 Z M36,26 H48 V32 H36 Z M28,28 H36 M24,40 L30,44 H38 L42,40",
    "face-angel": "M22,38 L28,44 H36 L42,38 M20,4 H44", "face-devilish": "M22,38 L28,44 H36 L42,38 M14,6 L18,14 M50,6 L46,14",
    "face-embarrassed": "M22,42 H42 M16,34 H22 M42,34 H48", "face-sick": "M22,42 L26,38 L32,42 L38,38 L42,42",
    "face-sleeping": "M20,26 H28 M36,26 H44 M28,40 H36 V44 H28 Z M48,8 H56 L48,16 H56", "face-yawn": "M26,36 H38 V48 H26 Z",
    "face-quiet": "M22,42 H42 M28,38 V46 M36,38 V46", "face-smirk": "M24,42 H36 L42,36",
    "face-confused": "M22,42 L28,38 L34,42 L40,38", "face-in-love": "M18,22 L22,26 L26,22 M38,22 L42,26 L46,22 M22,38 L28,44 H36 L42,38",
    "face-ninja": "M10,24 H54 V32 H10 Z", "face-pirate": "M36,22 H46 V30 H36 Z M10,18 L54,30 M22,40 L28,44 H36 L42,40",
    "face-clown": "M29,34 H35 V40 H29 Z M22,44 L28,48 H36 L42,44", "face-hug-left": "M22,38 L28,44 H36 L42,38 M4,40 L10,48",
    "face-hug-right": "M22,38 L28,44 H36 L42,38 M60,40 L54,48",
}
_EYES = "M24,26 H24.1 M40,26 H40.1"
_NO_EYES = {"face-cool", "face-glasses", "face-sleeping", "face-in-love", "face-ninja", "face-wink", "face-pirate"}
OTHER_EMOTES = {
    "drink-beer": "M14,18 H40 V54 H14 Z M40,24 H50 V44 H40 M20,26 V46 M28,26 V46 M14,12 H40",
    "drink-martini": "M10,10 H54 L32,34 Z M32,34 V54 M22,54 H42",
    "food-cake": "M10,30 H54 V54 H10 Z M10,40 H54 M22,30 V22 M32,30 V20 M42,30 V22",
}


def emote_svg(name):
    base = re.sub(r"-symbolic$", "", name)
    if base in OTHER_EMOTES:
        return action_svg_from(OTHER_EMOTES[base])
    feats = FACES.get(base, FACES["face-plain"])
    if base not in _NO_EYES:
        feats = _EYES + " " + feats
    return action_svg_from("M32,8 A24,24 0 1 1 31.9,8 " + feats)


def action_svg_from(d, width=4.6):
    GLYPHS["_tmp"] = d
    return action_svg("_tmp", width=width)


def names(path=None):
    """{context: [names]} from actions-names.txt (Breeze's list, every
    -symbolic and -rtl twin included)."""
    out = {}
    path = path or pathlib.Path(__file__).parent / "actions-names.txt"
    for line in path.read_text().splitlines():
        ctx, _, rest = line.partition(": ")
        out[ctx] = rest.split()
    return out


def icons():
    """({(context, name): svg}, [names left to Breeze])."""
    out, left = {}, []
    lists = names()
    for name in lists.get("actions", []):
        glyph, mark = glyph_for(name)
        if glyph is None:
            left.append(name)
            continue
        out["actions", name] = action_svg(glyph, mark, mirror=name.endswith("-rtl") and glyph.startswith(("chev", "arrow", "to-", "undo", "redo", "indent", "align-left", "align-right")))
    for name in lists.get("animations", []):
        out["animations", name] = action_svg("spinner")
    for name in lists.get("emotes", []):
        out["emotes", name] = emote_svg(name)
    return out, left
