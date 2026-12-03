"""Nightgrid's controls as a Kvantum theme: buttons, inputs, tabs, menus.

Kvantum draws every control from named SVG elements: "<element>-<state>" is
the interior and the same name with -top, -topleft and so on are the frame.
A state that is missing falls back to "normal" of this theme; an element
that is missing altogether falls back to Kvantum's own grey default, so every
element the configuration names has at least a "normal" here.

Returns file contents; generate.py decides where they go. Standard library only.
"""

from nightgrid_svg import _group, _poly, _rect


def _mix(a, b, t):
    a, b = a.lstrip("#"), b.lstrip("#")
    return "#" + "".join(f"{round(int(a[i:i+2], 16) * (1 - t) + int(b[i:i+2], 16) * t):02X}" for i in (0, 2, 4))


class _Sheet:
    """Places elements on a grid so that none overlap."""

    def __init__(self):
        self.items, self.x, self.y, self.row_h = [], 0, 0, 0

    def place(self, w, h):
        if self.x + w > 900:
            self.x, self.y, self.row_h = 0, self.y + self.row_h + 6, 0
        pos = (self.x, self.y)
        self.x += w + 6
        self.row_h = max(self.row_h, h)
        return pos

    def add(self, ident, w, h, draw):
        """draw(x, y) -> list of shapes; a transparent box fixes the bounds."""
        x, y = self.place(w, h)
        self.items.append(_group(ident, [_rect(x, y, w, h, "#000000", 0)] + draw(x, y)))

    def svg(self):
        w, h = 906, self.y + self.row_h + 6
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'
                + "\n".join(self.items) + "\n</svg>\n")


def _frame(sheet, name, fs, fill, line, *, alpha=1.0, cut_tl=0, cut_br=0, tl=None, br=None,
           bottom=None, left=None, lw=1):
    """A nine-part frame of thickness fs with a hairline and optional cut corners.

    tl, br   colour of the bracket on a cut corner (default: the hairline)
    bottom   (height, colour) of a bar along the bottom edge (tabs)
    left     (width, colour) of a bar along the left edge (selected rows)
    """
    mid = 16
    x0, y0 = sheet.place(2 * fs + mid, 2 * fs + mid)
    x1, x2, y1, y2 = x0 + fs, x0 + fs + mid, y0 + fs, y0 + fs + mid
    xe, ye = x2 + fs, y2 + fs
    box = lambda x, y, w, h: _rect(x, y, w, h, "#000000", 0)
    f = (lambda *a: _rect(*a, fill, alpha)) if fill else (lambda *a: box(*a))
    hl = (lambda x, y, w, h: [_rect(x, y, w, h, line)]) if line else (lambda *a: [])
    add = lambda part, shapes: sheet.items.append(_group(name + part, shapes))

    add("", [f(x1, y1, mid, mid)])
    add("-top", [f(x1, y0, mid, fs)] + hl(x1, y0, mid, lw))
    add("-left", [f(x0, y1, fs, mid)] + hl(x0, y1, lw, mid)
        + ([_rect(x0, y1, left[0], mid, left[1])] if left else []))
    add("-right", [f(x2, y1, fs, mid)] + hl(xe - lw, y1, lw, mid))
    bot = [f(x1, y2, mid, fs)] + hl(x1, ye - lw, mid, lw)
    if bottom:
        bot.append(_rect(x1, ye - bottom[0], mid, bottom[0], bottom[1]))
    add("-bottom", bot)

    if cut_tl:
        c, col = cut_tl, tl or line
        s = [box(x0, y0, fs, fs)]
        if fill:
            s.append(_poly([(x0 + c, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0 + c)], fill, alpha))
        if col:
            w = lw * (2 if tl else 1)
            s.append(_poly([(x0, y0 + c), (x0 + c, y0), (x0 + c + w * 1.42, y0), (x0, y0 + c + w * 1.42)], col))
            s.append(_rect(x0 + c, y0, fs - c, lw, col))
            s.append(_rect(x0, y0 + c, lw, fs - c, col))
    else:
        s = [f(x0, y0, fs, fs)] + hl(x0, y0, fs, lw) + hl(x0, y0, lw, fs)
        if left:
            s.append(_rect(x0, y0, left[0], fs, left[1]))
    add("-topleft", s)

    add("-topright", [f(x2, y0, fs, fs)] + hl(x2, y0, fs, lw) + hl(xe - lw, y0, lw, fs))

    s = [f(x0, y2, fs, fs)] + hl(x0, y2, lw, fs) + hl(x0, ye - lw, fs, lw)
    if bottom:
        s.append(_rect(x0, ye - bottom[0], fs, bottom[0], bottom[1]))
    if left:
        s.append(_rect(x0, y2, left[0], fs, left[1]))
    add("-bottomleft", s)

    if cut_br:
        c, col = cut_br, br or line
        s = [box(x2, y2, fs, fs)]
        if fill:
            s.append(_poly([(x2, y2), (xe, y2), (xe, ye - c), (xe - c, ye), (x2, ye)], fill, alpha))
        if col:
            w = lw * (2 if br else 1)
            s.append(_poly([(xe, ye - c), (xe - c, ye), (xe - c - w * 1.42, ye), (xe, ye - c - w * 1.42)], col))
            s.append(_rect(xe - lw, y2, lw, fs - c, col))
            s.append(_rect(x2, ye - lw, fs - c, lw, col))
    else:
        s = [f(x2, y2, fs, fs)] + hl(xe - lw, y2, lw, fs) + hl(x2, ye - lw, fs, lw)
        if bottom:
            s.append(_rect(x2, ye - bottom[0], fs, bottom[0], bottom[1]))
    add("-bottomright", s)


def _arrow(direction, col, s=18, w=2.0):
    """A chevron, drawn as a stroke like Nightgrid's icons."""
    a, b, m = s * 0.25, s * 0.75, s * 0.5
    pts = {"down": [(a, s * 0.38), (m, s * 0.66), (b, s * 0.38)],
           "up": [(a, s * 0.62), (m, s * 0.34), (b, s * 0.62)],
           "right": [(s * 0.38, a), (s * 0.66, m), (s * 0.38, b)],
           "left": [(s * 0.62, a), (s * 0.34, m), (s * 0.62, b)]}[direction]
    return lambda x, y: [
        '<polyline points="{}" fill="none" stroke="{}" stroke-width="{:g}" stroke-linecap="square"/>'.format(
            " ".join(f"{x + px:g},{y + py:g}" for px, py in pts), col, w)]


def _line(x1, y1, x2, y2, col, w=2.0):
    return (f'<line x1="{x1:g}" y1="{y1:g}" x2="{x2:g}" y2="{y2:g}" stroke="{col}" '
            f'stroke-width="{w:g}" stroke-linecap="square"/>')


def kvantum_svg(c):
    bg0, bg1, bg2, line = c["bg-0"], c["bg-1"], c["bg-2"], c["line"]
    red, t0, t1 = c["magenta"], c["text-0"], c["text-1"]
    hi = t0                             # focus and hover: white, not a colour
    wash = _mix(bg1, t1, 0.30)        # pressed / selected: a grey lift
    wash_lo = _mix(bg1, t1, 0.14)     # hover
    base_hi = _mix(bg2, t1, 0.14)       # hover on a filled control: lighter, not coloured
    line_hi = _mix(line, t1, 0.45)      # a hairline that reads on bg-2
    dim = _mix(bg1, t1, 0.55)
    sh = _Sheet()

    # Push buttons: cut top left and bottom right, bracket lights up on hover.
    for el, base in (("button", bg2), ("tbutton", None)):
        _frame(sh, f"{el}-normal", 6, base, line_hi if base else None, cut_tl=5, cut_br=5)
        # Hover lights the top left bracket only; the outline stays neutral.
        _frame(sh, f"{el}-focused", 6, base_hi if base else wash_lo, line_hi, cut_tl=5, cut_br=5, tl=hi)
        _frame(sh, f"{el}-pressed", 6, wash, hi, cut_tl=5, cut_br=5)
        _frame(sh, f"{el}-toggled", 6, wash, line_hi, cut_tl=5, cut_br=5, tl=hi)
    _frame(sh, "button-default", 6, None, line_hi, cut_tl=5, cut_br=5, tl=hi)

    # Inputs: darker than the window, one cut, a white outline when focused.
    _frame(sh, "lineedit-normal", 5, bg0, line_hi, cut_br=4)
    _frame(sh, "lineedit-focused", 5, bg0, hi, cut_br=4)
    for el in ("spin",):
        _frame(sh, f"{el}-normal", 5, bg2, line_hi)
        _frame(sh, f"{el}-focused", 5, base_hi, line_hi)
        _frame(sh, f"{el}-pressed", 5, wash, hi)

    # Plain frames, group boxes, tab pages.
    _frame(sh, "common-normal", 4, None, line)
    _frame(sh, "common-focused", 4, None, _mix(line, hi, 0.5))
    _frame(sh, "group-normal", 6, None, line, cut_tl=5, cut_br=5)
    _frame(sh, "tabframe-normal", 4, None, line)
    _frame(sh, "focus", 3, None, _mix(bg1, hi, 0.6))

    # Tabs: flat, the active one underlined in the second colour.
    for el in ("tab", "floating-tab"):
        _frame(sh, f"{el}-normal", 4, None, None, bottom=(1, line))
        _frame(sh, f"{el}-focused", 4, wash_lo, None, bottom=(2, hi))
        _frame(sh, f"{el}-toggled", 4, bg2, None, bottom=(2, red))
    sh.add("tab-separator", 4, 16, lambda x, y: [])
    sh.add("tab-tear", 6, 16, lambda x, y: [_rect(x + 2, y, 1, 16, line_hi)])

    # Headers of lists and tables.
    _frame(sh, "header-normal", 3, bg1, None, bottom=(1, line))
    _frame(sh, "header-focused", 3, wash_lo, None, bottom=(1, hi))
    _frame(sh, "header-pressed", 3, wash, None, bottom=(1, hi))
    _frame(sh, "header-toggled", 3, bg2, None, bottom=(2, hi))
    sh.add("header-separator", 3, 16, lambda x, y: [_rect(x + 1, y + 3, 1, 10, line_hi)])

    # Rows in lists and trees: a red bar on the left marks the selection.
    _frame(sh, "itemview-normal", 2, None, None)
    _frame(sh, "itemview-focused", 2, wash_lo, None)
    _frame(sh, "itemview-pressed", 2, wash, None, left=(2, red))
    _frame(sh, "itemview-toggled", 2, wash, None, left=(2, red))

    # Menus and tooltips.
    _frame(sh, "menu-normal", 4, bg1, line_hi)
    _frame(sh, "tooltip-normal", 4, bg0, _mix(line, hi, 0.6))
    _frame(sh, "menuitem-normal", 2, None, None)
    _frame(sh, "menuitem-focused", 2, wash, None, left=(2, red))
    _frame(sh, "menuitem-pressed", 2, wash, None, left=(2, red))
    _frame(sh, "menuitem-toggled", 2, wash, None, left=(2, red))
    sh.add("menuitem-separator", 16, 5, lambda x, y: [_rect(x, y + 2, 16, 1, line_hi)])
    sh.add("menuitem-tearoff-normal", 16, 5, lambda x, y: [_rect(x, y + 2, 16, 1, line_hi)])
    sh.add("menuitem-tearoff-focused", 16, 5, lambda x, y: [_rect(x, y + 2, 16, 1, hi)])
    _frame(sh, "menubaritem-normal", 2, None, None)
    _frame(sh, "menubaritem-focused", 2, wash_lo, None, bottom=(2, hi))
    _frame(sh, "menubaritem-pressed", 2, wash, None, bottom=(2, hi))
    _frame(sh, "menubaritem-toggled", 2, wash, None, bottom=(2, hi))

    # Toolbars, docks, status parts: flat.
    _frame(sh, "toolbar-normal", 2, None, None)
    sh.add("toolbar-handle", 6, 16, lambda x, y: [_rect(x + 1, y + 2, 1, 12, line_hi), _rect(x + 4, y + 2, 1, 12, line_hi)])
    sh.add("toolbar-separator", 6, 16, lambda x, y: [_rect(x + 2, y + 2, 1, 12, line_hi)])
    _frame(sh, "dock-normal", 2, bg1, None)
    _frame(sh, "titlebar-normal", 2, bg1, None)
    _frame(sh, "titlebar-focused", 2, bg2, None)
    _frame(sh, "splitter-normal", 1, None, None)
    for st, col in (("normal", line_hi), ("focused", hi), ("pressed", hi)):
        sh.add(f"splitter-grip-{st}", 16, 16, lambda x, y, col=col: [_rect(x + 7, y + 3, 1, 10, col)])
        sh.add(f"grip-{st}", 13, 13, lambda x, y: [])
    for st, col in (("normal", line_hi), ("focused", hi)):
        sh.add(f"resize-grip-{st}", 13, 13,
               lambda x, y, col=col: [_poly([(x + 12, y + 4), (x + 12, y + 12), (x + 4, y + 12)], col)])
        sh.add(f"sizegrip-{st}", 13, 13,
               lambda x, y, col=col: [_poly([(x + 12, y + 4), (x + 12, y + 12), (x + 4, y + 12)], col)])

    # Check boxes are squares, radio buttons diamonds.
    def check(border, fill, mark):
        def draw(x, y):
            s = [_rect(x + 1, y + 1, 16, 16, fill or bg0), _rect(x + 1, y + 1, 16, 1, border),
                 _rect(x + 1, y + 16, 16, 1, border), _rect(x + 1, y + 1, 1, 16, border), _rect(x + 16, y + 1, 1, 16, border)]
            if mark == "check":
                s.append('<polyline points="{:g},{:g} {:g},{:g} {:g},{:g}" fill="none" stroke="{}" stroke-width="2.2" '
                         'stroke-linecap="square"/>'.format(x + 5, y + 9.5, x + 8, y + 12.5, x + 13, y + 6, c["bg-0"]))
            elif mark == "dash":
                s.append(_rect(x + 5, y + 8, 8, 2, hi))
            return s
        return draw

    def radio(border, fill, dot):
        def draw(x, y):
            m = 9
            s = [_poly([(x + m, y + 0.5), (x + 17.5, y + m), (x + m, y + 17.5), (x + 0.5, y + m)], border),
                 _poly([(x + m, y + 2), (x + 16, y + m), (x + m, y + 16), (x + 2, y + m)], fill)]
            if dot:
                s.append(_poly([(x + m, y + 5), (x + 13, y + m), (x + m, y + 13), (x + 5, y + m)], dot))
            return s
        return draw

    for st, border in (("normal", line_hi), ("focused", hi)):
        sh.add(f"checkbox-{st}", 18, 18, check(border, None, None))
        sh.add(f"checkbox-checked-{st}", 18, 18, check(hi, hi if st == "normal" else _mix(hi, "#FFFFFF", 0.35), "check"))
        sh.add(f"checkbox-tristate-{st}", 18, 18, check(hi, None, "dash"))
        sh.add(f"radio-{st}", 18, 18, radio(border, bg0, None))
        sh.add(f"radio-checked-{st}", 18, 18, radio(hi, bg0, hi))

    # Sliders: a hairline, the filled part white, a diamond to drag.
    _frame(sh, "slider-normal", 1, line_hi, None)
    _frame(sh, "slider-toggled", 1, hi, None)
    for st, col, core in (("normal", t1, bg0), ("focused", hi, bg0), ("pressed", hi, hi), ("disabled", dim, bg0)):
        for el in ("slidercursor", "slidercursor-tickless"):
            sh.add(f"{el}-{st}", 18, 18, radio(col, core, None))
    sh.add("slider-tick-normal", 3, 5, lambda x, y: [_rect(x + 1, y, 1, 5, line_hi)])

    # Progress: dark groove, red fill.
    _frame(sh, "progress-normal", 2, bg0, line_hi)
    sh.items.insert(0, '<defs><linearGradient id="ng-run" x1="0" x2="1" y1="0" y2="0">'
                       f'<stop offset="0" stop-color="{red}"/><stop offset="1" stop-color="{red}"/></linearGradient></defs>')
    for st, fill in (("normal", "url(#ng-run)"), ("disabled", dim)):
        x, y = sh.place(40, 12)
        name = f"progress-pattern-{st}"
        sh.items.append(_group(name, [f'<rect x="{x + 2}" y="{y + 2}" width="36" height="8" fill="{fill}"/>']))
        for part, (px, py, pw, ph) in {"-top": (2, 0, 36, 2), "-bottom": (2, 10, 36, 2), "-left": (0, 2, 2, 8),
                                       "-right": (38, 2, 2, 8), "-topleft": (0, 0, 2, 2), "-topright": (38, 0, 2, 2),
                                       "-bottomleft": (0, 10, 2, 2), "-bottomright": (38, 10, 2, 2)}.items():
            sh.items.append(_group(name + part, [_rect(x + px, y + py, pw, ph, "#000000", 0)]))

    # Scroll bars: a thin bar, white under the pointer.
    _frame(sh, "scrollbargroove-normal", 2, None, None)
    for st, col in (("normal", line_hi), ("focused", _mix(line_hi, hi, 0.6)), ("pressed", hi)):
        _frame(sh, f"scrollbarslider-{st}", 3, col, None)
        _frame(sh, f"ss-{st}", 4, col, None)

    # Arrows and the close cross on tabs.
    for st, col in (("normal", t1), ("focused", hi), ("pressed", hi), ("toggled", hi), ("disabled", dim)):
        for d in ("up", "down", "left", "right"):
            sh.add(f"arrow-{d}-{st}", 18, 18, _arrow(d, col))
            sh.add(f"flat-arrow-{d}-{st}", 18, 18, _arrow(d, col))
        sh.add(f"arrow-plus-{st}", 18, 18, lambda x, y, col=col: [_line(x + 4, y + 9, x + 14, y + 9, col), _line(x + 9, y + 4, x + 9, y + 14, col)])
        sh.add(f"arrow-minus-{st}", 18, 18, lambda x, y, col=col: [_line(x + 4, y + 9, x + 14, y + 9, col)])
        sh.add(f"menuitem-right-{st}", 18, 18, _arrow("right", t0 if st != "normal" else t1))
        sh.add(f"menuitem-left-{st}", 18, 18, _arrow("left", t0 if st != "normal" else t1))
    for st, col in (("normal", t1), ("focused", c["danger"]), ("pressed", c["danger"]), ("disabled", dim)):
        for el in ("tab-close", "mdi-close", "dock-close"):
            sh.add(f"{el}-{st}", 18, 18, lambda x, y, col=col: [_line(x + 5, y + 5, x + 13, y + 13, col, 1.8),
                                                                 _line(x + 13, y + 5, x + 5, y + 13, col, 1.8)])
    return sh.svg()


def kvantum_config(c, fonts=None):
    bg0, bg1, bg2, line = c["bg-0"], c["bg-1"], c["bg-2"], c["line"]
    red, t0, t1 = c["magenta"], c["text-0"], c["text-1"]
    hi = t0                             # focus and hover: white, not a colour
    wash = _mix(bg1, t1, 0.34)
    dim = _mix(bg1, t1, 0.55)
    text = {"text.normal.color": t0, "text.focus.color": hi, "text.press.color": t0, "text.toggle.color": t0}

    def frame(el, n, **extra):
        d = {"frame": "true", "frame.element": el, "interior": "true", "interior.element": el,
             "frame.top": n, "frame.bottom": n, "frame.left": n, "frame.right": n}
        d.update(extra)
        return d

    btn = {"inherits": "PanelButtonCommand"}
    sections = [
        ("%General", {
            "author": "Photon Orchestrator", "comment": "Nightgrid controls: hairlines and cut corners in black and white, red marks the selection",
            "x11drag": "menubar_and_primary_toolbar", "alt_mnemonic": "true", "left_tabs": "true",
            "attach_active_tab": "false", "mirror_doc_tabs": "true", "group_toolbar_buttons": "false",
            "toolbar_item_spacing": 1, "toolbar_interior_spacing": 2, "spread_progressbar": "true",
            "progressbar_thickness": 8, "composite": "true", "menu_shadow_depth": 0, "tooltip_shadow_depth": 0,
            "spread_menuitems": "true", "splitter_width": 5, "scroll_width": 10, "scroll_min_extent": 48,
            "scroll_arrows": "false", "transient_scrollbar": "false", "transient_groove": "false",
            "combo_as_lineedit": "false", "inline_spin_indicators": "false", "vertical_spin_indicators": "false",
            "slider_width": 2, "slider_handle_width": 16, "slider_handle_length": 16, "tickless_slider_handle_size": 16,
            "check_size": 18, "toolbar_icon_size": 22, "small_icon_size": 16, "large_icon_size": 32,
            "button_icon_size": 16, "layout_spacing": 6, "layout_margin": 8, "submenu_overlap": 0,
            "animate_states": "false", "translucent_windows": "false", "blurring": "false", "popup_blurring": "false",
            "tree_branch_line": "true", "no_window_pattern": "true", "fill_rubberband": "false",
            "menubar_mouse_tracking": "true", "tooltip_delay": -1, "click_behavior": 0,
            "button_contents_shift": "false", "combo_menu": "true", "scrollable_menu": "true",
            "center_toolbar_handle": "true", "dark_titlebar": "true",
        }),
        ("GeneralColors", {
            "window.color": bg1, "base.color": bg0, "alt.base.color": _mix(bg0, bg1, 0.6), "button.color": bg2,
            "light.color": _mix(bg2, t1, 0.3), "mid.light.color": _mix(bg2, t1, 0.15), "dark.color": "#000000",
            "mid.color": line, "highlight.color": wash, "inactive.highlight.color": _mix(bg1, t1, 0.18),
            "text.color": t0, "window.text.color": t0, "button.text.color": t0, "disabled.text.color": dim,
            "tooltip.text.color": t0, "highlight.text.color": t0, "link.color": c["mint"], "link.visited.color": t1,
            "progress.indicator.text.color": t0,
        }),
        ("Hacks", {
            "respect_darkness": "true", "transparent_ktitle_label": "true", "transparent_dolphin_view": "false",
            "transparent_pcmanfm_sidepane": "false", "blur_translucent": "false", "normal_default_pushbutton": "true",
            "iconless_pushbutton": "false", "iconless_menu": "false", "single_top_toolbar": "false",
            "tint_on_mouseover": 0, "no_selection_tint": "true", "disabled_icon_opacity": 55,
            "kcapacitybar_as_progressbar": "true", "middle_click_scroll": "false", "scroll_jump_workaround": "true",
        }),
        ("PanelButtonCommand", dict(frame("button", 6), **text, **{
            "indicator.size": 9, "indicator.element": "arrow", "text.shadow": 0, "text.margin": 1,
            "text.iconspacing": 6, "text.margin.top": 1, "text.margin.bottom": 1, "text.margin.left": 6,
            "text.margin.right": 6, "min_width": "+0.3font", "min_height": "+0.3font"})),
        ("PanelButtonTool", dict(btn, **{"frame.element": "tbutton", "interior.element": "tbutton",
                                         "text.margin.left": 2, "text.margin.right": 2})),
        ("Dock", dict(btn, **frame("dock", 2), **{"text.normal.color": t0})),
        ("DockTitle", dict(btn, frame="false", interior="false", **{"text.focus.color": t0, "text.bold": "false"})),
        ("IndicatorSpinBox", dict(btn, **frame("spin", 5), **{"indicator.element": "arrow", "indicator.size": 9,
                                                              "text.margin.left": 2, "text.margin.right": 2})),
        ("RadioButton", dict(btn, frame="false", **{"interior.element": "radio", "text.focus.color": t0})),
        ("CheckBox", dict(btn, frame="false", **{"interior.element": "checkbox", "text.focus.color": t0})),
        ("Focus", dict(btn, **frame("focus", 3, interior="false"))),
        ("GenericFrame", dict(btn, **frame("common", 4, interior="false"))),
        ("LineEdit", dict(btn, **frame("lineedit", 5), **{"text.margin.left": 3, "text.margin.right": 3,
                                                          "text.margin.top": 1, "text.margin.bottom": 1})),
        ("DropDownButton", dict(btn, **{"indicator.element": "arrow-down"})),
        ("IndicatorArrow", {"indicator.element": "arrow", "indicator.size": 9}),
        ("ToolboxTab", dict(btn, **{"text.focus.color": hi, "text.press.color": t0})),
        ("Tab", dict(btn, **frame("tab", 4), **{"indicator.element": "tab", "indicator.size": 16,
                                                "text.margin.left": 10, "text.margin.right": 10, "text.margin.top": 3,
                                                "text.margin.bottom": 3, "text.normal.color": t1,
                                                "text.focus.color": hi, "text.toggle.color": t0,
                                                "text.press.color": t0, "min_width": "+2", "min_height": "2.0font"})),
        ("TabFrame", dict(btn, **frame("tabframe", 4, interior="false"))),
        ("TabBarFrame", dict({"inherits": "GenericFrame"}, frame="false", interior="false")),
        ("TreeExpander", dict(btn, frame="false", interior="false", **{"indicator.size": 9})),
        ("HeaderSection", dict(btn, **frame("header", 3), **{"text.normal.color": t1, "text.focus.color": hi,
                                                             "text.margin.top": 2, "text.margin.bottom": 2,
                                                             "text.margin.left": 4, "text.margin.right": 4})),
        ("SizeGrip", {"indicator.element": "resize-grip", "indicator.size": 13}),
        ("Toolbar", dict(btn, **frame("toolbar", 2), **{"indicator.element": "toolbar", "indicator.size": 6,
                                                        "text.margin": 0, "text.normal.color": t0,
                                                        "text.focus.color": hi})),
        ("Slider", dict(btn, **frame("slider", 1))),
        ("SliderCursor", dict(btn, frame="false", **{"interior.element": "slidercursor"})),
        ("Progressbar", dict(btn, **frame("progress", 2), **{"text.margin": 0, "text.normal.color": t0,
                                                             "text.focus.color": t0, "text.press.color": t0,
                                                             "text.toggle.color": t0, "text.bold": "false"})),
        ("ProgressbarContents", dict(btn, **frame("progress-pattern", 2))),
        ("ItemView", dict(btn, **frame("itemview", 2), **{"text.margin": 0, "text.margin.top": 2,
                                                          "text.margin.bottom": 2, "text.margin.left": 3,
                                                          "text.margin.right": 3, "text.focus.color": t0,
                                                          "text.toggle.color": t0, "text.press.color": t0})),
        ("Splitter", dict(btn, **frame("splitter", 1), **{"indicator.element": "splitter-grip",
                                                          "indicator.size": 16})),
        ("Scrollbar", dict(btn, **{"indicator.element": "arrow", "indicator.size": 9})),
        ("ScrollbarSlider", dict(btn, **frame("scrollbarslider", 3), **{"indicator.element": "grip",
                                                                         "indicator.size": 0})),
        ("ScrollbarGroove", dict(btn, **frame("scrollbargroove", 2))),
        ("MenuItem", dict(btn, **frame("menuitem", 2), **{"indicator.element": "menuitem", "indicator.size": 9,
                                                          "text.focus.color": t0, "text.press.color": t0,
                                                          "text.margin.top": 2, "text.margin.bottom": 2,
                                                          "text.margin.left": 6, "text.margin.right": 6})),
        ("MenuBarItem", dict(btn, **frame("menubaritem", 2), **{"text.focus.color": hi, "text.margin.left": 5,
                                                                "text.margin.right": 5, "text.margin.top": 2,
                                                                "text.margin.bottom": 2})),
        ("MenuBar", dict(btn, **frame("toolbar", 2), **{"text.normal.color": t0})),
        ("TitleBar", dict(btn, frame="false", **{"interior.element": "titlebar", "indicator.size": 12,
                                                 "indicator.element": "mdi", "text.normal.color": t1,
                                                 "text.focus.color": t0, "text.bold": "false",
                                                 "text.italic": "false"})),
        ("ComboBox", dict(btn, **{"text.margin.left": 4, "text.margin.right": 4})),
        ("Menu", dict(btn, **frame("menu", 4))),
        ("GroupBox", dict({"inherits": "GenericFrame"}, **frame("group", 6, interior="false"),
                          **{"text.shadow": 0, "text.margin": 0, "text.normal.color": t0})),
        ("ToolTip", dict({"inherits": "GenericFrame"}, **frame("tooltip", 4), **{"text.shadow": 0,
                                                                                  "text.margin": 0})),
        ("StatusBar", dict({"inherits": "GenericFrame"}, frame="false", interior="false")),
        ("Window", {"interior": "false"}),
    ]
    out = []
    for name, keys in sections:
        out.append(f"[{name}]")
        out += [f"{k}={v}" for k, v in keys.items()]
        out.append("")
    return "\n".join(out)
