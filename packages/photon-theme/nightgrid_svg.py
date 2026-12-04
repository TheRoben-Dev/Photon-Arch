"""Nightgrid's shapes as SVG: window decoration, Plasma style and icons.

Nightgrid draws everything as a hairline box with two cut corners (top left
and bottom right), a bracket in the lead colour on the cut, and a short tick
in the second colour opposite it. The functions here return file contents;
generate.py decides where they go. Standard library only.
"""

SVG_HEAD = '<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'


def _svg(w, h, body):
    return SVG_HEAD.format(w=w, h=h) + "\n" + "\n".join(body) + "\n</svg>\n"


def _rect(x, y, w, h, fill, opacity=1.0):
    op = "" if opacity >= 1 else f' fill-opacity="{opacity:g}"'
    return f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" fill="{fill}"{op}/>'


def _poly(points, fill, opacity=1.0):
    op = "" if opacity >= 1 else f' fill-opacity="{opacity:g}"'
    pts = " ".join(f"{x:g},{y:g}" for x, y in points)
    return f'<polygon points="{pts}" fill="{fill}"{op}/>'


def _group(ident, items):
    return f'<g id="{ident}">' + "".join(items) + "</g>"


def _blend(a, b, t):
    """Colour a moved t of the way to b."""
    pa, pb = (tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for h in (a, b))
    return "#%02X%02X%02X" % tuple(round(x + (y - x) * t) for x, y in zip(pa, pb))


# --- Nine-slice frames (Plasma FrameSvg and Aurorae use the same layout) -----

def frame(prefix, x0, y0, fill, line, lead, second, *, cs=12, cut=8, mid=32, alpha=1.0,
          edge=1, top=None, cut_br=True, bracket=True, cut_tl=True, ticks=None, tick=6):
    """One frame as nine touching elements, drawn at (x0, y0).

    prefix   element id prefix ("" or "decoration-", "mask-", ...)
    fill     surface colour, line the hairline, lead the colour of the top left
             bracket, second the colour of a tick on the bottom right cut (None: no tick)
    cs       corner element size, cut the chamfer length, mid the edge length
    top      (height, colour) of an extra bar along the top edge, or None
    cut_tl   False draws the top left corner square (the dossier panels)
    ticks    colour of short corner marks on the square corners (dossier), or None
    """
    out = []
    x1, x2 = x0 + cs, x0 + cs + mid          # column starts: left, centre, right
    y1, y2 = y0 + cs, y0 + cs + mid
    e = edge

    def bbox(x, y, w, h):
        # Keeps the element's bounding box exact where the corner is cut away.
        return _rect(x, y, w, h, "#000000", 0)

    def mark(x, y, dx, dy):
        # a corner tick: an L of length `tick` from (x, y) inwards along dx, dy
        return [_rect(x if dx > 0 else x - tick, y if dy > 0 else y - e, tick, e, ticks),
                _rect(x if dx > 0 else x - e, y if dy > 0 else y - tick, e, tick, ticks)]

    # Top left: cut corner with the lead-colour bracket, or square with a tick.
    if not cut_tl:
        tl = [_rect(x0, y0, cs, cs, fill, alpha)]
        if e:
            tl += [_rect(x0, y0, cs, e, line), _rect(x0, y0, e, cs, line)]
            if ticks:
                tl += mark(x0, y0, 1, 1)
        out.append(_group(prefix + "topleft", tl))
    else:
        tl = [bbox(x0, y0, cs, cs),
              _poly([(x0 + cut, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0 + cut)], fill, alpha)]
    if cut_tl and e:
        c = lead if bracket else line
        w = 2 * e if bracket else e
        tl.append(_poly([(x0 + cut, y0), (x1, y0), (x1, y0 + w), (x0 + cut + w * 0.42, y0 + w),
                         (x0 + w, y0 + cut + w * 0.42), (x0 + w, y1), (x0, y1), (x0, y0 + cut)], c))
    if cut_tl:
        out.append(_group(prefix + "topleft", tl))

    # Top edge.
    t = [_rect(x1, y0, mid, cs, fill, alpha)]
    if e:
        t.append(_rect(x1, y0, mid, e, line))
    if top:
        t.append(_rect(x1, y0, mid, top[0], top[1]))
    out.append(_group(prefix + "top", t))

    tr = [_rect(x2, y0, cs, cs, fill, alpha)]
    if e:
        tr += [_rect(x2, y0, cs, e, line), _rect(x2 + cs - e, y0, e, cs, line)]
        if ticks:
            tr += mark(x2 + cs, y0, -1, 1)
    out.append(_group(prefix + "topright", tr))

    left = [_rect(x0, y1, cs, mid, fill, alpha)] + ([_rect(x0, y1, e, mid, line)] if e else [])
    out.append(_group(prefix + "left", left))
    out.append(_group(prefix + "center", [_rect(x1, y1, mid, mid, fill, alpha)]))
    right = [_rect(x2, y1, cs, mid, fill, alpha)] + ([_rect(x2 + cs - e, y1, e, mid, line)] if e else [])
    out.append(_group(prefix + "right", right))

    bl = [_rect(x0, y2, cs, cs, fill, alpha)]
    if e:
        bl += [_rect(x0, y2, e, cs, line), _rect(x0, y2 + cs - e, cs, e, line)]
        if ticks:
            bl += mark(x0, y2 + cs, 1, -1)
    out.append(_group(prefix + "bottomleft", bl))
    b = [_rect(x1, y2, mid, cs, fill, alpha)] + ([_rect(x1, y2 + cs - e, mid, e, line)] if e else [])
    out.append(_group(prefix + "bottom", b))

    # Bottom right: the second cut, with a tick in the second colour.
    if cut_br:
        xe, ye = x2 + cs, y2 + cs
        br = [bbox(x2, y2, cs, cs),
              _poly([(x2, y2), (xe, y2), (xe, ye - cut), (xe - cut, ye), (x2, ye)], fill, alpha)]
        if e:
            w = 2 * e
            br.append(_poly([(xe, y2), (xe, ye - cut), (xe - cut, ye), (x2, ye), (x2, ye - e),
                             (xe - cut - e * 0.42, ye - e), (xe - e, ye - cut - e * 0.42), (xe - e, y2)], line))
            if second:
                br.append(_poly([(xe, ye - cut), (xe - cut, ye), (xe - cut - w * 1.42, ye),
                                 (xe, ye - cut - w * 1.42)], second))
    else:
        br = [_rect(x2, y2, cs, cs, fill, alpha)]
        if e:
            br += [_rect(x2 + cs - e, y2, e, cs, line), _rect(x2, y2 + cs - e, cs, e, line)]
    out.append(_group(prefix + "bottomright", br))
    return out


def plasma_frame(c, *, alpha=0.96, cs=12, cut=8, surface="bg-1"):
    """A Plasma FrameSvg background: panel, popup or tooltip.

    The dossier plate (after Ryoku's panels, photon-meridian, GPL-3.0): square
    with one cut at the bottom right, a hairline, and brighter ticks on the
    three square corners. Neutral all round: panels are furniture, not signals.
    """
    size = 2 * cs + 32
    rule = c.get("rule-2", c["line"])
    tick = _blend(c["line"], c["text-0"], 0.55)
    body = frame("", 0, 0, c[surface], rule, rule, None, cs=cs, cut=cut, alpha=alpha,
                 cut_tl=False, ticks=tick, tick=min(6, cs - 2))
    # The same outline, opaque, tells the compositor where to blur.
    body += frame("mask-", size + 8, 0, "#000000", "#000000", "#000000", "#000000", cs=cs, cut=cut, edge=0, cut_tl=False)
    return _svg(2 * size + 8, size, body)


# --- Aurorae window decoration -----------------------------------------------

AURORAE_TITLE_H = 30


def aurorae_decoration(c):
    cs, size, gap = 12, 2 * 12 + 32, 8
    body = []
    # The active window is told apart by its lighter surface, brighter title
    # and the red bracket on its cut corner: no coloured line across the top.
    states = [
        ("decoration-", c["bg-1"], c["line"], c["magenta"], None, True, True),
        ("decoration-inactive-", c["bg-0"], c["line"], c["line"], None, True, False),
        ("decoration-maximized-", c["bg-1"], c["line"], c["magenta"], None, False, True),
        ("decoration-maximized-inactive-", c["bg-0"], c["line"], c["line"], None, False, False),
    ]
    for i, (prefix, fill, line, lead, top, cut, bracket) in enumerate(states):
        x0 = i * (size + gap)
        body += frame(prefix, x0, 0, fill, line, lead, None, cs=cs, cut=10 if cut else 0,
                      top=top, cut_br=False, bracket=bracket and cut, edge=1 if cut else 0)
        if not cut and top:
            # Maximized: no border, but keep the lead line across the top.
            body.append(_rect(x0, 0, cs, top[0], top[1]))
            body.append(_rect(x0 + cs + 32, 0, cs, top[0], top[1]))
    return _svg(len(states) * (size + gap), size, body)


def _glyph(kind, x, y, s, col, w=1.6):
    """Title bar glyphs on an s x s box at (x, y)."""
    a, b = x + s * 0.28, x + s * 0.72
    t, u = y + s * 0.28, y + s * 0.72
    line = lambda p: f'<path d="{p}" stroke="{col}" stroke-width="{w}" fill="none" stroke-linecap="square"/>'
    if kind == "close":
        return line(f"M{a:g},{t:g} L{b:g},{u:g} M{b:g},{t:g} L{a:g},{u:g}")
    if kind == "minimize":
        return line(f"M{a:g},{u:g} L{b:g},{u:g}")
    if kind == "maximize":
        k = s * 0.12                                  # a box with the top left corner cut
        return line(f"M{a + k:g},{t:g} L{b:g},{t:g} L{b:g},{u:g} L{a:g},{u:g} L{a:g},{t + k:g} Z")
    if kind == "restore":
        k, o = s * 0.1, s * 0.1
        return line(f"M{a + k:g},{t + o:g} L{b - o:g},{t + o:g} L{b - o:g},{u:g} L{a:g},{u:g} L{a:g},{t + o + k:g} Z "
                    f"M{a + o + k:g},{t:g} L{b:g},{t:g} L{b:g},{u - o:g}")
    if kind == "alldesktops":
        m = (a + b) / 2
        return line(f"M{m:g},{t:g} L{b:g},{(t + u) / 2:g} L{m:g},{u:g} L{a:g},{(t + u) / 2:g} Z")
    if kind == "keepabove":
        m = (a + b) / 2
        return line(f"M{a:g},{u:g} L{m:g},{t + s * 0.1:g} L{b:g},{u:g} M{a:g},{t:g} L{b:g},{t:g}")
    if kind == "keepbelow":
        m = (a + b) / 2
        return line(f"M{a:g},{t:g} L{m:g},{u - s * 0.1:g} L{b:g},{t:g} M{a:g},{u:g} L{b:g},{u:g}")
    if kind == "shade":
        return line(f"M{a:g},{t:g} L{b:g},{t:g} M{a:g},{(t + u) / 2:g} L{b:g},{(t + u) / 2:g}")
    if kind == "help":
        m = (a + b) / 2
        return line(f"M{a:g},{t + s * 0.1:g} L{m:g},{t:g} L{b:g},{t + s * 0.1:g} L{m:g},{(t + u) / 2:g} "
                    f"M{m:g},{u:g} L{m:g},{u:g}")
    raise ValueError(kind)


AURORAE_BUTTONS = ["close", "minimize", "maximize", "restore", "alldesktops", "keepabove", "keepbelow", "shade", "help"]


def aurorae_button(kind, c, w=30, h=22):
    hot = c["danger"] if kind == "close" else c["text-0"]
    # prefix, glyph colour, background (colour, opacity) or None, underline colour or None
    states = [
        ("active", c["text-1"], None, None),
        ("hover", c["text-0"], (hot, 0.18), hot),
        ("pressed", c["bg-0"], (hot, 1.0), None),
        ("deactivated", c["line"], None, None),
        ("inactive", c["line"], None, None),
        ("hover-inactive", c["text-0"], (hot, 0.18), hot),
        ("pressed-inactive", c["bg-0"], (hot, 1.0), None),
        ("deactivated-inactive", c["line"], None, None),
    ]
    body = []
    for i, (prefix, col, bg, under) in enumerate(states):
        x = i * (w + 4)
        items = [_rect(x, 0, w, h, "#000000", 0)]
        if bg:
            items.append(_poly([(x + 5, 0), (x + w, 0), (x + w, h - 5), (x + w - 5, h), (x, h), (x, 5)], bg[0], bg[1]))
        if under:
            items.append(_rect(x, h - 2, w - 5, 2, under))
        s = min(w, h)
        items.append(_glyph(kind, x + (w - s) / 2, (h - s) / 2, s, col))
        body.append(_group(prefix + "-center", items))
    return _svg(len(states) * (w + 4), h, body)


def aurorae_rc(c):
    def q(hexcolor, a=255):
        h = hexcolor.lstrip("#")
        return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4)) + f",{a}"
    return "\n".join([
        "[General]",
        f"ActiveTextColor={q(c['text-0'])}", f"InactiveTextColor={q(c['text-1'])}",
        "UseTextShadow=false", "HaloActive=false", "HaloInactive=false",
        "TitleAlignment=Left", "TitleVerticalAlignment=Center", "Animation=120", "Shadow=false",
        "DecorationPosition=0", "",
        "[Layout]",
        "BorderLeft=1", "BorderRight=1", "BorderBottom=1", "BorderTop=0",
        "TitleEdgeTop=2", "TitleEdgeBottom=0", "TitleEdgeLeft=14", "TitleEdgeRight=3",
        "TitleEdgeTopMaximized=2", "TitleEdgeBottomMaximized=0", "TitleEdgeLeftMaximized=8",
        "TitleEdgeRightMaximized=0", "TitleBorderLeft=8", "TitleBorderRight=8",
        f"TitleHeight={AURORAE_TITLE_H - 2}",
        "ButtonWidth=30", "ButtonHeight=22", "ButtonSpacing=2", "ButtonMarginTop=3",
        "ButtonMarginTopMaximized=3", "ExplicitButtonSpacer=8",
        "PaddingLeft=0", "PaddingRight=0", "PaddingTop=0", "PaddingBottom=0", "",
    ])


# --- Icons -------------------------------------------------------------------

def _stroke(d, col, w=3.0, fill="none"):
    return (f'<path d="{d}" stroke="{col}" stroke-width="{w:g}" fill="{fill}" '
            'stroke-linecap="square" stroke-linejoin="miter"/>')


# Glyphs are drawn on a 64 box; they sit inside folders and app tiles scaled down.
GLYPHS = {
    "documents": "M20,14 H38 L46,22 V50 H20 Z M26,30 H40 M26,38 H40",
    "download": "M32,12 V38 M21,29 L32,40 L43,29 M16,50 H48",
    "music": "M24,46 V18 L46,14 V42 M24,46 H18 V40 H24 M46,42 H40 V36 H46",
    "pictures": "M12,16 H52 V48 H12 Z M12,42 L26,28 L36,38 L42,32 L52,42 M40,24 H44",
    "videos": "M14,16 H50 V48 H14 Z M27,24 L41,32 L27,40 Z",
    "desktop": "M10,14 H54 V42 H10 Z M24,52 H40 M32,42 V52",
    "home": "M12,32 L32,12 L52,32 M18,28 V52 H46 V28 M28,52 V38 H36 V52",
    "trash": "M16,18 H48 M26,18 V12 H38 V18 M20,18 L23,52 H41 L44,18 M28,26 V44 M36,26 V44",
    "network": "M32,12 V26 M14,40 V32 H50 V40 M8,40 H20 V52 H8 Z M26,40 H38 V52 H26 Z M44,40 H56 V52 H44 Z",
    "star": "M32,10 L38,26 L55,26 L41,36 L46,53 L32,43 L18,53 L23,36 L9,26 L26,26 Z",
    "cloud": "M18,46 H48 L54,40 V34 L48,28 H44 L38,18 H26 L20,26 H16 L10,32 V40 Z",
    "public": "M22,24 A6,6 0 1 1 22.1,24 M42,24 A6,6 0 1 1 42.1,24 M10,50 V40 L16,34 H28 L34,40 V50 "
              "M34,40 L38,34 H48 L54,40 V50",
    "templates": "M14,12 H50 V52 H14 Z M14,24 H50 M26,24 V52",
    "games": "M10,24 H54 L58,46 H46 L40,38 H24 L18,46 H6 Z M20,28 V36 M16,32 H24 M44,30 H44.1 M48,34 H48.1",
    "git": "M22,14 V50 M22,26 H36 L42,32 V38 M22,14 H22.1 M22,50 H22.1 M42,42 H42.1",
    "terminal": "M14,22 L26,32 L14,42 M30,44 H50",
    "sliders": "M12,20 H52 M12,32 H52 M12,44 H52 M22,15 V25 M40,27 V37 M28,39 V49",
    "bag": "M14,24 H50 L46,54 H18 Z M24,24 V18 L28,12 H36 L40,18 V24 M32,32 V44 M26,38 L32,44 L38,38",
    "text": "M16,12 H40 L48,20 V52 H16 Z M24,26 H40 M24,34 H40 M24,42 H34",
    "capture": "M10,22 V12 H20 M44,12 H54 V22 M54,42 V52 H44 M20,52 H10 V42 M26,26 H38 V38 H26 Z",
    "archive": "M12,14 H52 V26 H12 Z M16,26 V52 H48 V26 M26,36 H38",
    "pulse": "M8,34 H20 L26,18 L34,48 L40,28 L44,34 H56",
    "info": "M32,12 H32.1 M26,26 H32 V50 M24,50 H40",
    "calc": "M14,10 H50 V54 H14 Z M20,18 H44 V26 H20 Z M22,36 H22.1 M32,36 H32.1 M42,36 H42.1 "
            "M22,46 H22.1 M32,46 H32.1 M42,46 H42.1",
    "play": "M22,14 L48,32 L22,50 Z",
    "cast": "M10,46 A8,8 0 0 1 18,54 M10,36 A18,18 0 0 1 28,54 M10,26 V14 H54 V50 H36",
    "window": "M10,12 H54 V52 H10 Z M10,24 H54 M32,24 V52 M10,38 H54",
    "install": "M32,10 V36 M22,27 L32,37 L42,27 M10,40 V52 H54 V40",
    "photon": "M32,8 L54,20 V44 L32,56 L10,44 V20 Z M32,22 V42 M22,27 L32,22 L42,27",
    "search": "M28,12 A16,16 0 1 1 27.9,12 M40,40 L54,54",
    "folder": "M14,24 H26 L30,18 H50 V46 H14 Z",
    # Zen's mark (rings round a point), drawn as Nightgrid lines.
    "zen": "M32,9 A23,23 0 1 1 31.9,9 M32,20 A12,12 0 1 1 31.9,20 M32,31 H32.1",
    "browser": "M32,10 A22,22 0 1 1 31.9,10 M10,32 H54 M32,10 C22,20 22,44 32,54 M32,10 C42,20 42,44 32,54",
    "mail": "M10,16 H54 V48 H10 Z M10,18 L32,36 L54,18",
    "disk": "M12,14 H52 V50 H12 Z M12,38 H52 M42,44 H44.1 M20,44 H30",
    "lock": "M18,30 H46 V52 H18 Z M24,30 V20 L28,14 H36 L40,20 V30 M32,38 V44",
    "user": "M32,12 A9,9 0 1 1 31.9,12 M12,54 V46 L20,38 H44 L52,46 V54",
    "power": "M32,10 V30 M20,18 A20,20 0 1 0 44,18",
    "clock": "M32,10 A22,22 0 1 1 31.9,10 M32,20 V32 L42,38",
}


def _glyph_at(name, cx, cy, size, col, w=3.0):
    k = size / 64.0
    return (f'<g transform="translate({cx - size / 2:g},{cy - size / 2:g}) scale({k:g})">'
            + _stroke(GLYPHS[name], col, w / k) + "</g>")


# One folder shape, four finishes. "graphite" is the default icon theme; the
# others are small icon themes of their own that inherit it, so the choice is
# made where icon themes are chosen (System Settings, Colours & Themes, Icons).
_FOLDER_BACK = "M6,19 L11,14 H25 L31,20 H58 V50 H6 Z"
_FOLDER_FRONT = "M6,27 H58 V46 L50,54 H6 Z"
_FOLDER_TAB = "M11,14 H25 L27.5,16.5 H8.5 Z"
FOLDER_STYLES = {                     # style -> (icon theme, name shown, comment)
    "graphite": ("Photon", "Photon", "Nightgrid shapes for folders and the main applications"),
    "red-tab": ("Photon-RedTab", "Photon (red tab folders)", "Graphite folders with a red stripe on the tab"),
    "outline": ("Photon-Outline", "Photon (outline folders)", "Black folders drawn with a white line"),
    "light": ("Photon-Light", "Photon (light folders)", "Light grey folders with a dark glyph"),
}


def icon_folder(c, glyph=None, style="graphite"):
    """A folder: a back plate with a tab, a front plate with one cut corner."""
    if style == "outline":
        fill = _blend(c["bg-2"], c["text-1"], 0.08)
        body = [f'<path d="{_FOLDER_BACK}" fill="{fill}"/>',
                _stroke(_FOLDER_BACK, _blend(c["line"], c["text-1"], 0.8), 2),
                f'<path d="{_FOLDER_FRONT}" fill="{fill}"/>', _stroke(_FOLDER_FRONT, c["text-0"], 2.4)]
        mark = (c["text-0"], 40.5, 2.2)
    elif style == "light":
        body = [f'<path d="{_FOLDER_BACK}" fill="{_blend(c["bg-2"], c["text-1"], 0.75)}"/>',
                f'<path d="M10,23 H54 V30 H10 Z" fill="{c["text-0"]}" opacity="0.55"/>',
                f'<path d="{_FOLDER_FRONT}" fill="{_blend(c["text-1"], c["text-0"], 0.75)}"/>',
                '<path d="M6,27 H58 V29 H6 Z" fill="#FFFFFF" opacity="0.5"/>']
        mark = (c["bg-0"], 41, 2.4)
    else:
        # Dossier: flat ink plates, a paper hairline on the front's top edge.
        body = [f'<path d="{_FOLDER_BACK}" fill="{_blend(c["bg-2"], c["text-1"], 0.26)}"/>']
        if style == "red-tab":
            body.append(f'<path d="{_FOLDER_TAB}" fill="{c["magenta"]}"/>')
        body += [f'<path d="{_FOLDER_FRONT}" fill="{_blend(c["bg-2"], c["text-1"], 0.46)}"/>',
                 f'<path d="M6,27 H58 V28.2 H6 Z" fill="{c["text-0"]}" opacity="0.55"/>']
        mark = (c["text-0"], 41, 2.3)
    if glyph:
        body.append(_glyph_at(glyph, 30, mark[1], 19, mark[0], mark[2]))
    return _svg(64, 64, body)


# --- Dossier icon language (Roben, 2026-12-04: "redesign them to fit Dossier") --
# Square plates with one chamfer (bottom right), flat ink, a 1.5 unit rule,
# a registration cross on the top left corner, one paper-white line glyph.
# Red is a 2 unit line along the chamfer, on Photon's own apps only.
TILE = "M6,6 H58 V47 L47,58 H6 Z"
CHAMFER = "M58,47 L47,58"


def _ink(c, key, fallback):
    return c.get(key) or fallback


def tile_ground(c):
    return _blend(c["bg-2"], c["text-1"], 0.05)


def tile_rule(c):
    return _ink(c, "rule-2", _blend(c["line"], c["text-1"], 0.35))


def registration(c, x=6, y=6, arm=3.2):
    col = _ink(c, "text-2", c["text-1"])
    return (f'<path d="M{x - arm:g},{y:g} H{x + arm:g} M{x:g},{y - arm:g} V{y + arm:g}" stroke="{col}" '
            'stroke-width="1.2" fill="none"/>')


def plate(c, mark=None):
    """The dossier plate every application, settings page and dialog sits on."""
    body = [f'<path d="{TILE}" fill="{tile_ground(c)}"/>', _stroke(TILE, tile_rule(c), 1.5),
            registration(c)]
    if mark:
        body.append(_stroke(CHAMFER, c[mark], 2.6))
    return body


def icon_app(c, glyph, mark=None):
    """An application: the dossier plate and one paper-white line glyph.
    `mark` names a colour for the line on the chamfer; few icons get one."""
    body = plate(c, mark)
    body.append(_glyph_at(glyph, 32, 32, 34, c["text-0"], 2.4))
    return _svg(64, 64, body)


# name in the icon theme -> glyph. Folder names follow the freedesktop naming
# spec plus the names Breeze and Dolphin ask for.
FOLDERS = {
    "folder": None, "folder-open": None, "inode-directory": None, "folder-root": None,
    "folder-documents": "documents", "folder-download": "download", "folder-downloads": "download",
    "folder-music": "music", "folder-sound": "music", "folder-pictures": "pictures", "folder-image": "pictures",
    "folder-images": "pictures", "folder-videos": "videos", "folder-video": "videos",
    "user-desktop": "desktop", "folder-desktop": "desktop", "user-home": "home", "folder-home": "home",
    "folder-favorites": "star", "folder-bookmark": "star", "folder-cloud": "cloud", "folder-network": "network",
    "folder-remote": "network", "network-workgroup": "network", "folder-publicshare": "public",
    "folder-public": "public", "folder-templates": "templates", "folder-games": "games", "folder-git": "git",
    "folder-locked": "lock", "folder-temp": "clock", "folder-recent": "clock",
}

APPS = {
    "terminal": ["utilities-terminal", "org.kde.konsole", "konsole", "terminal"],
    "folder": ["system-file-manager", "org.kde.dolphin", "dolphin", "file-manager"],
    "sliders": ["systemsettings", "org.kde.systemsettings"],
    "bag": ["plasmadiscover", "org.kde.discover", "system-software-install", "system-software-update"],
    "text": ["kate", "org.kde.kate", "kwrite", "org.kde.kwrite", "accessories-text-editor", "text-editor"],
    "capture": ["spectacle", "org.kde.spectacle", "applets-screenshooter"],
    "archive": ["ark", "org.kde.ark", "utilities-file-archiver"],
    "pictures": ["gwenview", "org.kde.gwenview", "image-viewer"],
    "documents": ["okular", "org.kde.okular", "document-viewer"],
    "pulse": ["utilities-system-monitor", "org.kde.plasma-systemmonitor", "ksysguard", "plasma-systemmonitor"],
    "info": ["kinfocenter", "org.kde.kinfocenter", "hwinfo", "help-about"],
    "calc": ["accessories-calculator", "org.kde.kcalc", "kcalc"],
    "play": ["haruna", "org.kde.haruna", "multimedia-video-player", "applications-multimedia"],
    "music": ["elisa", "org.kde.elisa", "multimedia-audio-player"],
    "cast": ["photon-airplay"],
    "games": ["photon-gamemode", "applications-games", "input-gaming"],
    "window": ["photon-winapps", "wine", "application-x-ms-dos-executable"],
    "install": ["photon-installer", "system-installer"],
    "photon": ["start-here-kde", "start-here-kde-plasma", "start-here", "start-here-symbolic",
               "start-here-kde-symbolic", "photon-orchestrator", "distributor-logo"],
    "search": ["system-search", "kfind", "org.kde.kfind", "krunner", "plasma-search"],
    "zen": ["zen-browser", "zen", "app.zen_browser.zen", "zen-browser-bin"],
    "browser": ["internet-web-browser", "web-browser", "applications-internet"],
    "mail": ["internet-mail", "mail-client", "kmail"],
    "disk": ["partitionmanager", "org.kde.partitionmanager", "drive-harddisk", "filelight", "org.kde.filelight"],
    "lock": ["kwalletmanager", "kwalletmanager5", "preferences-desktop-user-password"],
    "user": ["preferences-desktop-user", "system-users", "user-identity"],
    "power": ["system-shutdown"],      # restart, sleep and log out have their own (nightgrid_icons)
    "clock": ["kclock", "org.kde.kclock", "preferences-system-time"],
    "trash": [],
}

# The few icons with the red tick: Photon's own mark, and the one that ends the session.
MARKED_APPS = {"photon", "power"}


_SIZES = ["DesktopDefault=48", "DesktopSizes=16,22,32,48,64,128,256",
          "ToolbarDefault=22", "ToolbarSizes=16,22,32,48", "MainToolbarDefault=22", "MainToolbarSizes=16,22,32,48",
          "SmallDefault=16", "SmallSizes=16,22,32,48", "PanelDefault=48", "PanelSizes=16,22,32,48,64,128,256",
          "DialogDefault=32", "DialogSizes=16,22,32,48,64,128,256"]
_PLACES = ["[places/scalable]", "Size=64", "Context=Places", "Type=Scalable", "MinSize=16", "MaxSize=512", ""]


# Everything but folders comes in two drawings: one for 25 pixels and up, one
# for the small sizes of lists, menus and the panel. Each directory is listed
# again at 2x and 3x (links to the same files) for scaled screens.
_ICON_DIRS = (("apps", "Applications"), ("preferences", "Applications"), ("categories", "Categories"),
              ("devices", "Devices"), ("mimetypes", "MimeTypes"), ("status", "Status"))


def icon_theme(c):
    """Every icon as {relative path: svg or the name of the directory a link
    points to}, plus index.theme."""
    import nightgrid_icons          # it builds on this module
    files, links = {}, {}
    for name, glyph in FOLDERS.items():
        files[f"places/scalable/{name}.svg"] = icon_folder(c, glyph)
    pairs = nightgrid_icons.icons(c)
    elsewhere = {name for ctx, name in pairs if ctx != "apps"}
    pairs["apps", "user-trash"] = (icon_app(c, "trash"), nightgrid_icons.bare("trash"))
    pairs["apps", "user-trash-full"] = (icon_app(c, "trash", "magenta"), nightgrid_icons.bare("trash"))
    for glyph, names in APPS.items():
        pair = (icon_app(c, glyph, "magenta" if glyph in MARKED_APPS else None), nightgrid_icons.bare(glyph))
        for name in names:
            if name not in elsewhere:
                pairs["apps", name] = pair
    for (ctx, name), (large, small) in pairs.items():
        files[f"{ctx}/scalable/{name}.svg"] = large
        files[f"{ctx}/small/{name}.svg"] = small
    dirs, sections = ["places/scalable"], list(_PLACES)
    # Menus, toolbars, the busy spinner and emoji (dossier_actions): one
    # drawing for every size, in the colour scheme's text colour.
    import dossier_actions
    singles, _left = dossier_actions.icons()
    for (ctx, name), svg in singles.items():
        files[f"{ctx}/scalable/{name}.svg"] = svg
    for ctx, context in (("actions", "Actions"), ("animations", "Animations"), ("emotes", "Emotes")):
        for scale in (1, 2, 3):
            d = f"{ctx}/scalable" + (f"@{scale}x" if scale > 1 else "")
            dirs.append(d)
            sections += [f"[{d}]", "Size=22", f"Context={context}", "Type=Scalable", "MinSize=8", "MaxSize=512"] \
                + ([f"Scale={scale}"] if scale > 1 else []) + [""]
            if scale > 1:
                links[d] = "scalable"
    for ctx, context in _ICON_DIRS:
        for sub, size, low, high in (("scalable", 64, 25, 512), ("small", 22, 8, 24)):
            for scale in (1, 2, 3):
                d = f"{ctx}/{sub}" + (f"@{scale}x" if scale > 1 else "")
                dirs.append(d)
                sections += [f"[{d}]", f"Size={size}", f"Context={context}", "Type=Scalable",
                             f"MinSize={low}", f"MaxSize={high}"] + ([f"Scale={scale}"] if scale > 1 else []) + [""]
                if scale > 1:
                    links[d] = sub
    _, shown, comment = FOLDER_STYLES["graphite"]
    files["index.theme"] = "\n".join([
        "[Icon Theme]", f"Name={shown}", f"Comment={comment}",
        "Inherits=breeze-dark,breeze,hicolor", "Example=folder", "FollowsColorScheme=true", *_SIZES,
        "Directories=" + ",".join(dirs), "", *sections])
    return files, links


def folder_themes(c):
    """The other folder finishes as {icon theme: {relative path: svg}}: each
    holds only the folders and inherits everything else from Photon."""
    themes = {}
    for style, (theme, shown, comment) in FOLDER_STYLES.items():
        if style == "graphite":
            continue
        files = {f"places/scalable/{name}.svg": icon_folder(c, glyph, style) for name, glyph in FOLDERS.items()}
        files["index.theme"] = "\n".join([
            "[Icon Theme]", f"Name={shown}", f"Comment={comment}",
            "Inherits=Photon,breeze-dark,breeze,hicolor", "Example=folder", "FollowsColorScheme=true", *_SIZES,
            "Directories=places/scalable", "", *_PLACES])
        themes[theme] = files
    return themes
