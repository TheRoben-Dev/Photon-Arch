#!/usr/bin/env python3
"""Generate every theme artifact from tokens.json.

    ./generate.py <output root> [--theme nightgrid] [--version 0.1.0]

Writes a file tree rooted at <output root> that the PKGBUILD installs as is
(usr/share/..., etc/xdg/...). Standard library only, so it runs in the
package build without extra dependencies. Nothing generated is committed:
tokens.json is the single source, and extract-tokens.py refreshes it from
Nightgrid.
"""
import argparse
import json
import math
import pathlib
import struct
import sys
import zlib

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import grid_wallpaper  # noqa: E402
import curtain  # noqa: E402
import kvantum_svg  # noqa: E402
import nightgrid_icons  # noqa: E402
import nightgrid_svg  # noqa: E402
import sounds  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
LNF_ID = "org.photon.nightgrid.desktop"
SCHEME = "Photon{label}"          # PhotonNightgrid, PhotonIce, PhotonBloodline
WALLPAPER = "Photon{label}"
MARK_REST = 0.42   # how bright the name is in the wallpaper at rest (0 background, 1 text)
UI_FONT = "Noto Sans"             # body text; Nightgrid's own UI is mono, a desktop is not
PLASMA_THEME = "Photon"           # Plasma style, icon theme and window decoration share the name
AURORAE = "Photon"
CURSORS = "Photon-cursors"      # its own directory: a pointer theme inherits pointers, an icon theme icons
SOUNDS = "Photon"


def rgb(hexcolor):
    h = hexcolor.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def kde(hexcolor):
    return ",".join(str(c) for c in rgb(hexcolor))


def mix(a, b, t):
    """Blend hex colour a towards b by t (0..1)."""
    ra, rb = rgb(a), rgb(b)
    return "#%02X%02X%02X" % tuple(round(x + (y - x) * t) for x, y in zip(ra, rb))


def qfont(family, size, weight=400):
    # QFont::toString() as Qt 6 writes it.
    return f"{family},{size},-1,5,{weight},0,0,0,0,0,0,0,0,0,0,1"


def ini(sections):
    out = []
    for name, keys in sections:
        out.append(f"[{name}]" if not name.startswith("[") else name)
        out.extend(f"{k}={v}" for k, v in keys.items())
        out.append("")
    return "\n".join(out)


# --- KDE colour scheme -------------------------------------------------------

def color_scheme(name, label, c, on_accent):
    """Roles on the desktop (Roben, 2026-12-01): black, white and red, as in
    Nightgrid. Surfaces are the dark tokens, focus and hover are white and
    grey, and red (the `magenta` token) is the one accent, used sparingly:
    the accent colour, the active item. Cyan and yellow are not desktop roles."""
    red = c["magenta"]

    def group(bg, alt, fg=c["text-0"]):
        return {
            "BackgroundAlternate": kde(alt),
            "BackgroundNormal": kde(bg),
            "DecorationFocus": kde(c["text-0"]),
            "DecorationHover": kde(c["text-1"]),
            "ForegroundActive": kde(red),
            "ForegroundInactive": kde(c["text-1"]),
            "ForegroundLink": kde(c["mint"]),
            "ForegroundNegative": kde(c["danger"]),
            "ForegroundNeutral": kde(c["warn"]),
            "ForegroundNormal": kde(fg),
            "ForegroundPositive": kde(c["ok"]),
            "ForegroundVisited": kde(c["text-1"]),
        }

    # Selection: a grey lift of the surface with normal text on it, not a
    # coloured fill.
    selection = group(mix(c["bg-1"], c["text-1"], 0.34), mix(c["bg-1"], c["text-1"], 0.22))
    selection["ForegroundInactive"] = kde(mix(c["text-0"], c["text-1"], 0.35))
    lead = red

    return ini([
        ("ColorEffects:Disabled", {
            "Color": kde(c["bg-1"]), "ColorAmount": 0, "ColorEffect": 0,
            "ContrastAmount": 0.65, "ContrastEffect": 1, "IntensityAmount": 0.1, "IntensityEffect": 2,
        }),
        ("ColorEffects:Inactive", {
            "ChangeSelectionColor": "true", "Color": kde(c["text-1"]), "ColorAmount": 0.025, "ColorEffect": 2,
            "ContrastAmount": 0.1, "ContrastEffect": 2, "Enable": "false",
            "IntensityAmount": 0, "IntensityEffect": 0,
        }),
        ("Colors:Button", group(c["bg-2"], c["line"])),
        ("Colors:Complementary", group(c["bg-0"], c["bg-1"])),
        ("Colors:Header", group(c["bg-1"], c["bg-2"])),
        ("Colors:Header][Inactive", group(c["bg-0"], c["bg-1"], c["text-1"])),
        ("Colors:Selection", selection),
        ("Colors:Tooltip", group(c["bg-2"], c["line"])),
        ("Colors:View", group(c["bg-0"], c["bg-1"])),
        ("Colors:Window", group(c["bg-1"], c["bg-2"])),
        ("General", {"ColorScheme": name, "Name": f"Photon {label.title()}", "shadeSortColumn": "true",
                     "AccentColor": kde(lead)}),
        ("KDE", {"contrast": 4}),
        ("WM", {
            "activeBackground": kde(c["bg-1"]), "activeBlend": kde(c["line"]), "activeForeground": kde(c["text-0"]),
            "inactiveBackground": kde(c["bg-0"]), "inactiveBlend": kde(c["line"]), "inactiveForeground": kde(c["text-1"]),
        }),
    ])


# --- Konsole -----------------------------------------------------------------

def konsole_scheme(label, c):
    # Same mapping as Nightgrid's own terminal (ui/src/lib/term/theme.ts).
    normal = [c["bg-2"], c["danger"], c["ok"], c["accent"], c["cyan"], c["magenta"], c["mint"], c["text-1"]]
    bright = [c["text-1"], c["magenta"], c["ok"], c["accent"], c["cyan"], c["magenta"], c["mint"], c["text-0"]]
    sections = [
        ("Background", {"Color": kde(c["bg-0"])}),
        ("BackgroundFaint", {"Color": kde(c["bg-0"])}),
        ("BackgroundIntense", {"Color": kde(c["bg-0"])}),
        ("Foreground", {"Color": kde(c["text-0"])}),
        ("ForegroundFaint", {"Color": kde(c["text-1"])}),
        ("ForegroundIntense", {"Color": kde(c["text-0"])}),
    ]
    for i in range(8):
        sections.append((f"Color{i}", {"Color": kde(normal[i])}))
        sections.append((f"Color{i}Faint", {"Color": kde(mix(normal[i], c["bg-0"], 0.4))}))
        sections.append((f"Color{i}Intense", {"Color": kde(bright[i])}))
    sections.append(("General", {
        "Anchor": "0.5,0.5", "Blur": "false", "ColorRandomization": "false",
        "Description": f"Photon {label.title()}", "FillStyle": "Tile", "Opacity": 1,
        "Wallpaper": "", "WallpaperFlipType": "NoFlip", "WallpaperOpacity": 1,
    }))
    return ini(sections)


def konsole_profile(scheme, c, mono):
    return ini([
        ("Appearance", {
            "ColorScheme": scheme, "Font": qfont(mono, 11),
            "UseCustomCursorColor": "true", "CustomCursorColor": kde(c["text-0"]),
            "CustomCursorTextColor": kde(c["bg-0"]),
        }),
        ("General", {"Name": "Photon", "Parent": "FALLBACK/"}),
        ("Scrolling", {"HistorySize": 10000}),
    ])


# --- Wallpaper ---------------------------------------------------------------

def png(width, height, rows):
    """Encode an RGB image; rows yields `height` byte strings of width*3."""
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
    comp = zlib.compressobj(9)
    body = b"".join(comp.compress(b"\x00" + row) for row in rows) + comp.flush()
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", body) + chunk(b"IEND", b""))


def wordmark_mask(scale=2):
    """wordmark.bin as (width, height, split, coverage bytes). It is drawn
    for 4K (scale 2); for a 1920 wide picture it is halved."""
    raw = (HERE / "wordmark.bin").read_bytes()
    if raw[:4] != b"PHWM":
        raise SystemExit("wordmark.bin: not a wordmark mask")
    width, height, split = struct.unpack(">HHH", raw[4:10])
    mask = zlib.decompress(raw[10:])
    if len(mask) != width * height:
        raise SystemExit("wordmark.bin: size does not match its header")
    if scale >= 2:
        return width, height, split, mask
    w2, h2 = width // 2, height // 2
    half = bytearray(w2 * h2)
    for y in range(h2):
        r0, r1 = 2 * y * width, (2 * y + 1) * width
        for x in range(w2):
            half[y * w2 + x] = (mask[r0 + 2 * x] + mask[r0 + 2 * x + 1] + mask[r1 + 2 * x] + mask[r1 + 2 * x + 1]) // 4
    return w2, h2, split // 2, bytes(half)


def wordmark_place(width, height):
    """Where the name sits in a wallpaper of this size: (x, y, w, h, scale).
    Centred, standing on the major grid line one cell above the middle, the
    way text stands on a ruled line."""
    scale = max(1, round(width / 1920))
    w, h, _, _ = wordmark_mask(scale)
    line = height // 2 - 128 * scale
    return (width - w) // 2, line - 14 * scale - h, w, h, scale


def wallpaper(c, width, height):
    """Nightgrid's backdrop with depth: the dot grid and major lines on bg-0,
    a soft grey-blue lift from the lower left and the upper right, a
    vignette, and two grey corner brackets with one short red bar.

    Nightgrid draws dots every 16 px and lines every 128 px at 1x; the
    wallpaper is drawn at 2x for a 4K image, and scales down cleanly.
    """
    scale = max(1, round(width / 1920))
    dot, major = 16 * scale, 128 * scale
    bg, line = rgb(c["bg-0"]), rgb(c["line"])
    dotc = rgb(mix(c["bg-0"], c["line"], 0.75))
    tick = rgb(mix(c["line"], c["text-1"], 0.45))
    lead, second = rgb(c["magenta"]), rgb(c["magenta"])
    arm = 5 * scale                       # half length of the cross at each major crossing
    # Centre the pattern so a major crossing sits in the middle of the screen.
    ox, oy = (width // 2) % major, (height // 2) % major

    def row_kind(y):
        ry = (y - oy) % major
        if ry < scale:
            return "line"
        d = min(ry, major - ry)
        if d <= arm:
            return "arm"
        return "dot" if (y - oy) % dot < scale else "blank"

    def base(kind):
        px = []
        for x in range(width):
            rx = (x - ox) % major
            on_major_col = rx < scale
            near_major_col = min(rx, major - rx) <= arm
            if kind == "line":
                px.append(tick if near_major_col else line)
            elif kind == "arm":
                px.append(tick if on_major_col else bg)
            elif kind == "dot":
                px.append(line if on_major_col else dotc if (x - ox) % dot < scale else bg)
            else:
                px.append(line if on_major_col else bg)
        return px

    # Two Gaussian glows. A Gaussian separates into an x and a y factor, so
    # each row is the base row plus two per-column profiles scaled per row.
    LEVELS = 128
    # Both glows are a cool grey-blue lift of the surface, not the accents:
    # the backdrop stays neutral and the accents keep their meaning.
    glow = rgb(mix(c["line"], c["text-1"], 0.35))
    glows = [(0.16 * width, 0.92 * height, 0.42 * width, 0.22, glow),
             (0.90 * width, 0.04 * height, 0.36 * width, 0.14, glow)]
    gx = [[math.exp(-((x - cx) / sig) ** 2) * amp for x in range(width)] for cx, _, sig, amp, _ in glows]

    def gy(i, y):
        _, cy, sig, _, _ = glows[i]
        return round(math.exp(-((y - cy) / sig) ** 2) * LEVELS)

    def vignette(y):
        d = abs(y - height / 2) / (height / 2)
        return round(max(0.0, d - 0.55) / 0.45 * 16)       # 0..16 steps of darkening towards top and bottom

    bases, cache = {}, {}

    def build(kind, l0, l1, v):
        if kind not in bases:
            bases[kind] = base(kind)
        k0, k1, dark = l0 / LEVELS, l1 / LEVELS, 1.0 - v / 16 * 0.35
        g0, g1 = gx[0], gx[1]
        out = bytearray(width * 3)
        i = 0
        for x, (r, g, b) in enumerate(bases[kind]):
            a0, a1 = g0[x] * k0, g1[x] * k1
            out[i] = min(255, int((r + glow[0] * (a0 + a1)) * dark))
            out[i + 1] = min(255, int((g + glow[1] * (a0 + a1)) * dark))
            out[i + 2] = min(255, int((b + glow[2] * (a0 + a1)) * dark))
            i += 3
        return bytes(out)

    # The frame: short brackets in the top left corner (cyan) and the
    # bottom right (magenta), each with a cut corner, like a Nightgrid panel.
    t = 2 * scale                         # line thickness
    cut = 28 * scale
    run = major                           # length of each bracket arm
    inset = major // 2                    # short arms near the screen corners: a
    fx0, fy0 = inset, inset               # long outline reads as a window edge
    fx1 = width - inset
    fy1 = height - inset - major // 2     # clear of the panel
    # The brackets are hairline grey; one short red bar is the only colour.
    leadb, secondb = bytes(tick), bytes(tick)
    accentb = bytes(lead)

    def spans(y):
        """Solid spans on row y: (x0, x1, colour bytes)."""
        s = []
        # Top left bracket: horizontal arm, the cut, vertical arm.
        if fy0 <= y < fy0 + t:
            s.append((fx0 + cut, fx0 + run, leadb))
        if fy0 <= y < fy0 + cut + t:
            x = fx0 + cut - (y - fy0)
            s.append((max(fx0, x - t // 2), max(fx0, x - t // 2) + t + scale, leadb))
        if fy0 + cut <= y < fy0 + run:
            s.append((fx0, fx0 + t, leadb))
        # A short second bar under the horizontal arm, as on an active tab.
        if fy0 + 6 * scale <= y < fy0 + 6 * scale + t:
            s.append((fx0 + cut + 6 * scale, fx0 + cut + 6 * scale + major // 4, accentb))
        # Bottom right bracket, mirrored.
        if fy1 - t < y <= fy1:
            s.append((fx1 - run, fx1 - cut, secondb))
        if fy1 - cut - t < y <= fy1:
            x = fx1 - cut + (fy1 - y)
            s.append((min(fx1, x + t // 2) - t - scale, min(fx1, x + t // 2), secondb))
        if fy1 - run < y <= fy1 - cut:
            s.append((fx1 - t, fx1, secondb))
        return s

    mx, my, mw, mh, _ = wordmark_place(width, height)
    _, _, msplit, mask = wordmark_mask(scale)
    mark_text = rgb(mix(c["bg-0"], c["text-0"], MARK_REST))
    mark_lead = rgb(mix(c["bg-0"], c["magenta"], MARK_REST + 0.1))

    def rows():
        for y in range(height):
            key = (row_kind(y), gy(0, y), gy(1, y), vignette(y))
            if key not in cache:
                cache[key] = build(*key)
            row = cache[key]
            if my <= y < my + mh:
                # The name, at rest: grey letters, a dim red lead. The
                # animated backdrop lights it up from time to time.
                row = bytearray(row)
                line = mask[(y - my) * mw:(y - my + 1) * mw]
                for i, cover in enumerate(line):
                    if cover:
                        r, g, b = mark_lead if i < msplit else mark_text
                        k, o = cover / 255, (mx + i) * 3
                        row[o] = int(row[o] + (r - row[o]) * k)
                        row[o + 1] = int(row[o + 1] + (g - row[o + 1]) * k)
                        row[o + 2] = int(row[o + 2] + (b - row[o + 2]) * k)
                row = bytes(row)
            for x0, x1, col in spans(y):
                x0, x1 = max(0, x0), min(width, x1)
                if x1 > x0:
                    row = row[:x0 * 3] + col * (x1 - x0) + row[x1 * 3:]
            yield row

    return png(width, height, rows())


# --- Panel layout ------------------------------------------------------------

# Pinned in the task manager of a new user's panel, in this order.
LAUNCHERS = [
    "preferred://filemanager",
    "preferred://browser",
    "applications:org.kde.konsole.desktop",
    "applications:dev.nightgrid.Nightgrid.desktop",
    "applications:lightcone.desktop",
]


def layout():
    """Plasma's stock panel, with our pinned apps. Runs once per new user."""
    launchers = json.dumps(LAUNCHERS)
    return f"""// Generated by photon-theme. The stock Plasma panel and desktop, with
// Photon's launcher and pinned applications.
loadTemplate("org.kde.plasma.desktop.defaultPanel")

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {{
    desktopsArray[j].wallpaperPlugin = 'org.photon.grid';   // the picture with glow pulses (grid_wallpaper.py)
}}

// Photon Launcher (launcher/org.photon.launcher) in Kickoff's place.
try {{
    var panelsForLauncher = panels();
    for (var p = 0; p < panelsForLauncher.length; p++) {{
        var kickoffs = panelsForLauncher[p].widgets("org.kde.plasma.kickoff");
        for (var q = 0; q < kickoffs.length; q++) {{
            var at = kickoffs[q].index;
            var shortcut = kickoffs[q].globalShortcut;
            kickoffs[q].remove();
            var photonLauncher = panelsForLauncher[p].addWidget("org.photon.launcher");
            photonLauncher.index = at;
            if (shortcut) photonLauncher.globalShortcut = shortcut;
        }}
    }}
}} catch (e) {{
    print("photon-theme: could not put the Photon launcher on the panel: " + e);
}}

try {{
    var launchers = {launchers};
    var allPanels = panels();
    for (var i = 0; i < allPanels.length; i++) {{
        var widgets = allPanels[i].widgets();
        for (var k = 0; k < widgets.length; k++) {{
            if (widgets[k].type === "org.kde.plasma.icontasks" || widgets[k].type === "org.kde.plasma.taskmanager") {{
                widgets[k].currentConfigGroup = ["General"];
                widgets[k].writeConfig("launchers", launchers);
                widgets[k].reloadConfig();
            }}
        }}
    }}
}} catch (e) {{
    print("photon-theme: could not pin the default applications: " + e);
}}
"""


# --- Boot menu ---------------------------------------------------------------

def limine(c):
    """Global options for limine.conf; photon-limine-theme puts them in place."""
    def h(color):
        return color.lstrip("#")
    normal = [c["bg-2"], c["danger"], c["ok"], c["accent"], c["cyan"], c["magenta"], c["mint"], c["text-1"]]
    bright = [c["text-1"], c["magenta"], c["ok"], c["accent"], c["cyan"], c["magenta"], c["mint"], c["text-0"]]
    opts = {
        "interface_branding": "Photon Orchestrator",
        "interface_branding_colour": h(c["text-0"]),
        "interface_help_colour": h(c["text-1"]),
        "interface_help_colour_bright": h(c["text-0"]),
        "term_palette": ";".join(h(x) for x in normal),
        "term_palette_bright": ";".join(h(x) for x in bright),
        # TTRRGGBB: half transparent, so the grid shows behind the menu.
        "term_background": "80" + h(c["bg-0"]),
        "term_foreground": h(c["text-0"]),
        "term_background_bright": h(c["bg-2"]),
        "term_foreground_bright": h(c["text-0"]),
        "wallpaper": "boot():/photon/boot-wallpaper.png",
        "wallpaper_style": "stretched",
        "backdrop": h(c["bg-0"]),
    }
    return "\n".join(f"{k}: {v}" for k, v in opts.items())


# --- Splash screen ------------------------------------------------------------

def splash_qml(c, display, mono):
    """KSplash: the name, a hairline, and six segments that fill as the
    session comes up. Plain QtQuick, no imports beyond it."""
    return f"""// Generated by photon-theme.
import QtQuick

Rectangle {{
    id: root
    color: "{c['bg-0']}"
    property int stage
    Column {{
        anchors.centerIn: parent
        spacing: 18
        Row {{
            spacing: 10
            Text {{ text: "//"; color: "{c['magenta']}"; font.family: "{display}"; font.pixelSize: 30; font.weight: Font.DemiBold }}
            Text {{
                text: "PHOTON ORCHESTRATOR"; color: "{c['text-0']}"
                font.family: "{display}"; font.pixelSize: 30; font.weight: Font.DemiBold; font.letterSpacing: 6
            }}
        }}
        Rectangle {{ width: parent.width; height: 1; color: "{c['line']}" }}
        Row {{
            spacing: 6
            Repeater {{
                model: 6
                Rectangle {{
                    width: 54; height: 6
                    color: index < root.stage ? (index === root.stage - 1 ? "{c['magenta']}" : "{c['text-0']}") : "{c['bg-2']}"
                    Behavior on color {{ ColorAnimation {{ duration: 160 }} }}
                }}
            }}
        }}
        Text {{
            text: "> SESSION.START [" + root.stage + "/6]"; color: "{c['text-1']}"
            font.family: "{mono}"; font.pixelSize: 12
        }}
    }}
}}
"""


# --- Boot splash (Plymouth) --------------------------------------------------

def png_rgba(width, height, pixels):
    """Encode an RGBA image from `height` rows of width*4 bytes."""
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
    body = zlib.compress(b"".join(b"\x00" + row for row in pixels), 9)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", body) + chunk(b"IEND", b""))


def solid(width, height, color):
    return png_rgba(width, height, [(bytes(rgb(color)) + b"\xff") * width] * height)


def wordmark(c):
    """The name as an image: wordmark.bin (make-wordmark.py) is the coverage
    of the letters, coloured here. "//" in red, the name in the text colour."""
    width, height, split, mask = wordmark_mask()
    lead, text = bytes(rgb(c["magenta"])), bytes(rgb(c["text-0"]))
    rows = []
    for y in range(height):
        line = mask[y * width:(y + 1) * width]
        rows.append(b"".join((lead if x < split else text) + bytes((a,)) for x, a in enumerate(line)))
    return png_rgba(width, height, rows)


def plymouth_script(c):
    """The same picture as the session splash (splash_qml), so the hand-over
    from boot to login to desktop does not change the screen: the name, a
    hairline, six segments. Segments fill with boot progress; the one being
    worked on is red and pulses; the finished ones are white. Images are drawn for 4K and scaled down."""
    r, g, b = (v / 255 for v in rgb(c["bg-0"]))
    return f"""# Generated by photon-theme.
Window.SetBackgroundTopColor({r:.4f}, {g:.4f}, {b:.4f});
Window.SetBackgroundBottomColor({r:.4f}, {g:.4f}, {b:.4f});

k = Window.GetHeight() / 2160;
if (k > 1) {{ k = 1; }}
if (k < 0.5) {{ k = 0.5; }}

fun scaled(name) {{
    img = Image(name);
    return img.Scale(Math.Int(img.GetWidth() * global.k), Math.Int(img.GetHeight() * global.k));
}}

mark = scaled("wordmark.png");
line = Image("line.png").Scale(mark.GetWidth(), 1);
seg_off = scaled("segment-off.png");
seg_on = scaled("segment-on.png");
seg_lead = scaled("segment-lead.png");

gap = Math.Int(36 * k);
total = mark.GetHeight() + gap + 1 + gap + seg_off.GetHeight();
left = Window.GetX() + Math.Int((Window.GetWidth() - mark.GetWidth()) / 2);
top = Window.GetY() + Math.Int((Window.GetHeight() - total) / 2);

mark_sprite = Sprite(mark);
mark_sprite.SetPosition(left, top, 10);
line_sprite = Sprite(line);
line_sprite.SetPosition(left, top + mark.GetHeight() + gap, 10);

step = seg_off.GetWidth() + Math.Int(12 * k);
for (i = 0; i < 6; i++) {{
    bar[i] = Sprite(seg_off);
    bar[i].SetPosition(left + i * step, top + mark.GetHeight() + gap + 1 + gap, 10);
}}

lit = 0;
tick = 0;
booting = 0;
if (Plymouth.GetMode() == "boot") {{ booting = 1; }}

fun progress(duration, fraction) {{
    global.lit = Math.Int(fraction * 6);
    if (global.lit > 5) {{ global.lit = 5; }}
}}
Plymouth.SetBootProgressFunction(progress);

fun refresh() {{
    global.tick++;
    # Shutting down and the other modes have no progress: the lead walks.
    if (global.booting == 0) {{ global.lit = Math.Int(global.tick / 12) % 6; }}
    for (i = 0; i < 6; i++) {{
        if (i == global.lit) {{
            global.bar[i].SetImage(global.seg_lead);
            global.bar[i].SetOpacity(0.55 + 0.45 * Math.Cos(global.tick / 8));
        }} else {{
            if (i < global.lit && global.booting == 1) {{
                global.bar[i].SetImage(global.seg_on);
            }} else {{
                global.bar[i].SetImage(global.seg_off);
            }}
            global.bar[i].SetOpacity(1);
        }}
    }}
}}
Plymouth.SetRefreshFunction(refresh);
"""


def plymouth(c):
    base = "/usr/share/plymouth/themes/photon"
    return {
        "photon.plymouth": ini([
            ("Plymouth Theme", {"Name": "Photon", "ModuleName": "script",
                                "Description": "Photon Orchestrator: the name and six segments, Nightgrid colours"}),
            ("script", {"ImageDir": base, "ScriptFile": f"{base}/photon.script"}),
        ]),
        "photon.script": plymouth_script(c),
        "wordmark.png": wordmark(c),
        "line.png": solid(8, 1, c["line"]),
        "segment-off.png": solid(108, 12, c["bg-2"]),
        "segment-on.png": solid(108, 12, c["text-0"]),
        "segment-lead.png": solid(108, 12, c["magenta"]),
    }


# --- Mouse pointer ------------------------------------------------------------

# Photon's own pointers, drawn here on a 24 unit grid: black shapes with a
# white edge around them and a faint halo, so they read on any background.
# A shape is a list of parts: ("poly", points), ("bar", a, b, radius) for a
# rounded stroke, and ("cut", a, b) for a thin light line inside the fill.
# makepkg runs without xcursorgen in CI, so the files are written from Python.
CURSOR_SIZES = (24, 32, 48, 64, 96)
EDGE, HALO = 1.1, 1.3


def _rot(points, turns):
    """Points turned around the middle of the grid by `turns` eighths."""
    a = math.radians(45 * turns)
    return [(12 + (x - 12) * math.cos(a) - (y - 12) * math.sin(a),
             12 + (x - 12) * math.sin(a) + (y - 12) * math.cos(a)) for x, y in points]


_DOUBLE = [(2.4, 12), (7.2, 7.4), (7.2, 10.8), (16.8, 10.8), (16.8, 7.4), (21.6, 12),
           (16.8, 16.6), (16.8, 13.2), (7.2, 13.2), (7.2, 16.6)]
_CROSS = [(2.4, 12), (6.0, 8.8), (6.0, 10.9), (18.0, 10.9), (18.0, 8.8), (21.6, 12),
          (18.0, 15.2), (18.0, 13.1), (6.0, 13.1), (6.0, 15.2)]       # smaller heads, for the four-way one
_DIAG = [(12 + (x - 12) * 1.12, y) for x, y in _DOUBLE]      # a little longer on the diagonal

POINTERS = {
    "arrow": ((3.5, 2.0), [("poly", [(3.5, 2.0), (3.5, 18.6), (7.5, 14.9), (10.4, 21.4), (13.2, 20.1),
                                     (10.4, 13.8), (15.9, 13.8)])]),
    "hand": ((9.8, 2.6), [
        ("bar", (9.8, 4.4), (9.8, 13.0), 1.55), ("bar", (12.9, 9.6), (12.9, 13.0), 1.55),
        ("bar", (16.0, 10.2), (16.0, 13.4), 1.55), ("bar", (18.9, 11.2), (18.9, 14.0), 1.45),
        ("bar", (5.4, 12.6), (8.4, 16.4), 1.5),
        ("poly", [(8.25, 11.5), (20.35, 13.0), (20.35, 16.2), (18.4, 21.6), (10.2, 21.6), (6.6, 16.6)]),
        ("cut", (11.35, 11.0), (11.35, 13.6)), ("cut", (14.45, 11.4), (14.45, 13.8)),
        ("cut", (17.45, 12.0), (17.45, 14.2))]),
    "text": ((12, 12), [("poly", [(11.3, 4), (12.7, 4), (12.7, 20), (11.3, 20)]),
                        ("poly", [(8.6, 3.2), (15.4, 3.2), (15.4, 4.6), (8.6, 4.6)]),
                        ("poly", [(8.6, 19.4), (15.4, 19.4), (15.4, 20.8), (8.6, 20.8)])]),
    "ew": ((12, 12), [("poly", _DOUBLE)]),
    "ns": ((12, 12), [("poly", _rot(_DOUBLE, 2))]),
    "nwse": ((12, 12), [("poly", _rot(_DIAG, 1))]),
    "nesw": ((12, 12), [("poly", _rot(_DIAG, 3))]),
    "move": ((12, 12), [("poly", _CROSS), ("poly", _rot(_CROSS, 2))]),
}


# The rest of the set (2026-12-04, dossier: no stock pointer left). Small
# marks beside the arrow sit in its bottom right, as Breeze places them.
_ARROW = POINTERS["arrow"][1]
_SMALL_ARROW = [("poly", [(2.5, 1.5), (2.5, 14.0), (5.5, 11.2), (7.7, 16.1), (9.8, 15.1), (7.7, 10.4), (11.8, 10.4)])]


def _box(x0, y0, x1, y1, kind="poly"):
    return (kind, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _busy(step, centre=(12, 12), r=7.8, n=8, size=1.2):
    """The dossier ring of ticks (black squares); tick `step` is lit."""
    parts = []
    for i in range(n):
        a = 2 * math.pi * i / n - math.pi / 2
        cx, cy = centre[0] + r * math.cos(a), centre[1] + r * math.sin(a)
        h = size if i != step else size * 1.3
        pts = [(cx - h, cy - h), (cx + h, cy - h), (cx + h, cy + h), (cx - h, cy + h)]
        parts.append(("lit" if i == step else "poly", pts))
    return parts


BUSY_FRAMES = [_busy(i) for i in range(8)]
PROGRESS_FRAMES = [_SMALL_ARROW + _busy(i, centre=(16.8, 16.8), r=5.0, n=6, size=0.8) for i in range(6)]

POINTERS.update({
    "forbidden": ((12, 12), [("ring", (12, 12), 7.4, 1.5), ("bar", (7.0, 7.0), (17.0, 17.0), 1.5)]),
    "crosshair": ((12, 12), [("bar", (12, 3), (12, 9.4), 0.75), ("bar", (12, 14.6), (12, 21), 0.75),
                             ("bar", (3, 12), (9.4, 12), 0.75), ("bar", (14.6, 12), (21, 12), 0.75),
                             _box(11.25, 11.25, 12.75, 12.75, "lit")]),
    "cell": ((12, 12), [("poly", [(10, 3.5), (14, 3.5), (14, 10), (20.5, 10), (20.5, 14), (14, 14), (14, 20.5),
                                  (10, 20.5), (10, 14), (3.5, 14), (3.5, 10), (10, 10)])]),
    "openhand": ((12, 11), [
        ("bar", (8.2, 5.6), (8.2, 12.6), 1.45), ("bar", (11.2, 4.2), (11.2, 12.2), 1.45),
        ("bar", (14.2, 4.8), (14.2, 12.2), 1.45), ("bar", (17.0, 6.6), (17.0, 13.0), 1.35),
        ("bar", (4.6, 11.4), (7.4, 15.2), 1.4),
        ("poly", [(6.9, 11.0), (18.35, 11.6), (18.35, 15.6), (16.6, 20.4), (9.4, 20.4), (5.8, 15.6)]),
        ("cut", (9.7, 9.0), (9.7, 12.4)), ("cut", (12.7, 9.0), (12.7, 12.4)), ("cut", (15.6, 9.4), (15.6, 12.6))]),
    "closedhand": ((12, 12), [
        ("bar", (8.4, 9.4), (8.4, 12.6), 1.45), ("bar", (11.3, 8.6), (11.3, 12.4), 1.45),
        ("bar", (14.2, 8.8), (14.2, 12.4), 1.45), ("bar", (17.0, 9.8), (17.0, 13.0), 1.35),
        ("poly", [(6.9, 11.0), (18.35, 11.6), (18.35, 15.6), (16.6, 20.4), (9.4, 20.4), (5.8, 15.6)]),
        ("cut", (9.85, 10.4), (9.85, 12.4)), ("cut", (12.75, 10.4), (12.75, 12.4)), ("cut", (15.6, 10.6), (15.6, 12.6))]),
    "help": ((2.5, 1.5), _SMALL_ARROW + [
        ("bar", (14.4, 12.6), (14.4, 11.4), 1.1), ("bar", (14.4, 11.4), (16.2, 10.0), 1.1),
        ("bar", (16.2, 10.0), (19.2, 10.0), 1.1), ("bar", (19.2, 10.0), (20.6, 11.6), 1.1),
        ("bar", (20.6, 11.6), (20.6, 13.0), 1.1), ("bar", (20.6, 13.0), (17.6, 15.4), 1.1),
        ("bar", (17.6, 15.4), (17.6, 17.0), 1.1), ("bar", (17.6, 20.2), (17.6, 20.3), 1.2)]),
    "copy": ((2.5, 1.5), _SMALL_ARROW + [_box(12.2, 12.2, 21.6, 21.6),
                                         _box(16.25, 14.0, 17.55, 19.8, "lit"), _box(14.0, 16.25, 19.8, 17.55, "lit")]),
    "alias": ((2.5, 1.5), _SMALL_ARROW + [_box(12.2, 12.2, 21.6, 21.6),
                                          ("lit", [(14.2, 19.2), (18.0, 15.4), (16.0, 15.4), (16.0, 14.2), (19.6, 14.2),
                                                   (19.6, 17.8), (18.4, 17.8), (18.4, 16.2), (15.0, 20.0)])]),
    "no-drop": ((2.5, 1.5), _SMALL_ARROW + [("ring", (17, 17), 4.2, 1.2), ("bar", (14.2, 14.2), (19.8, 19.8), 1.2)]),
    "context-menu": ((2.5, 1.5), _SMALL_ARROW + [_box(12.2, 11.6, 21.6, 21.6),
                                                 _box(14.0, 13.8, 19.8, 14.9, "lit"), _box(14.0, 16.1, 19.8, 17.2, "lit"),
                                                 _box(14.0, 18.4, 18.0, 19.5, "lit")]),
    "pencil": ((3, 21), [("poly", [(15.6, 3.2), (20.8, 8.4), (8.6, 20.6), (3.0, 21.0), (3.4, 15.4)]),
                         ("cut", (13.2, 5.8), (18.2, 10.8))]),
    "zoom-in": ((9.5, 9.5), [("ring", (9.5, 9.5), 6.0, 1.3), ("bar", (14.0, 14.0), (20.4, 20.4), 1.6),
                             _box(6.6, 8.9, 12.4, 10.1, "lit"), _box(8.9, 6.6, 10.1, 12.4, "lit")]),
    "zoom-out": ((9.5, 9.5), [("ring", (9.5, 9.5), 6.0, 1.3), ("bar", (14.0, 14.0), (20.4, 20.4), 1.6),
                              _box(6.6, 8.9, 12.4, 10.1, "lit")]),
    "vtext": ((12, 12), [("poly", [(4, 11.3), (4, 12.7), (20, 12.7), (20, 11.3)]),
                         ("poly", [(3.2, 8.6), (3.2, 15.4), (4.6, 15.4), (4.6, 8.6)]),
                         ("poly", [(19.4, 8.6), (19.4, 15.4), (20.8, 15.4), (20.8, 8.6)])]),
    "col-resize": ((12, 12), [_box(10.9, 3.0, 13.1, 21.0), ("poly", [(2.6, 12), (7.2, 8.0), (7.2, 16.0)]),
                              ("poly", [(21.4, 12), (16.8, 8.0), (16.8, 16.0)])]),
    "row-resize": ((12, 12), [_box(3.0, 10.9, 21.0, 13.1), ("poly", [(12, 2.6), (8.0, 7.2), (16.0, 7.2)]),
                              ("poly", [(12, 21.4), (8.0, 16.8), (16.0, 16.8)])]),
    "up": ((12, 3), [("poly", [(12, 3), (19.5, 11), (14.2, 11), (14.2, 21), (9.8, 21), (9.8, 11), (4.5, 11)])]),
    "down": ((12, 21), [("poly", [(12, 21), (19.5, 13), (14.2, 13), (14.2, 3), (9.8, 3), (9.8, 13), (4.5, 13)])]),
    "right-arrow": ((20.5, 2.0), [("poly", [(24 - x, y) for x, y in _ARROW[0][1]])]),
    "center": ((12, 3), [("poly", [(12, 3), (19.0, 19.5), (12, 15.8), (5.0, 19.5)])]),
    "x": ((12, 12), [("bar", (6, 6), (18, 18), 1.6), ("bar", (18, 6), (6, 18), 1.6)]),
    "picker": ((3, 21), [("poly", [(17.6, 2.8), (21.2, 6.4), (18.6, 9.0), (15.0, 5.4)]),
                         ("poly", [(14.2, 7.6), (16.4, 9.8), (7.2, 19.0), (3.0, 21.0), (5.0, 16.8)])]),
})
ANIMATED = {"busy": (BUSY_FRAMES, (12, 12), 90), "progress": (PROGRESS_FRAMES, (2.5, 1.5), 90)}

# Every name a toolkit may ask for, by the shape that answers it. Breeze is
# only inherited as a safety net for names no toolkit is known to use.
POINTER_NAMES = {
    "arrow": "default left_ptr arrow top_left_arrow",
    "hand": "pointer hand1 hand2 pointing_hand e29285e634086352946a0e7090d73106 "
            "9d800788f1b08800ae810202380a0822",
    "text": "text xterm ibeam",
    "ew": "ew-resize size_hor h_double_arrow sb_h_double_arrow e-resize w-resize left_side right_side "
          "028006030e0e7ebffc7f7070c0600140",
    "ns": "ns-resize size_ver v_double_arrow sb_v_double_arrow n-resize s-resize top_side bottom_side "
          "00008160000006810000408080010102",
    "nwse": "nwse-resize size_fdiag nw-resize se-resize top_left_corner bottom_right_corner "
            "c7088f0f3e6c8088236ef8e1e3e70000",
    "nesw": "nesw-resize size_bdiag ne-resize sw-resize top_right_corner bottom_left_corner "
            "fcf1c3c7cd4491d801f1e1c78f100000",
    "move": "all-scroll size_all fleur move dnd-move closedhand_move",
    "forbidden": "not-allowed forbidden crossed_circle circle 03b6e0fcb3499374a867c041f52298f0 dnd-none",
    "crosshair": "crosshair cross tcross diamond_cross cross_reverse target dotbox",
    "cell": "cell plus",
    "openhand": "grab openhand fleur_open 9141b49c8149039304290b508d208c40 5aca4d189052212118709018842178c0",
    "closedhand": "grabbing closedhand dnd-none-grab 208530c400c041818281048008011002",
    "help": "help question_arrow whats_this left_ptr_help 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b",
    "copy": "copy dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 08ffe1cb5fe6fc01f906f1c063814ccf",
    "alias": "alias link dnd-link 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8",
    "no-drop": "no-drop dnd-no-drop 03b6e0fcb3499374a867c041f52298f1",
    "context-menu": "context-menu",
    "pencil": "pencil draft",
    "zoom-in": "zoom-in",
    "zoom-out": "zoom-out",
    "vtext": "vertical-text",
    "col-resize": "col-resize split_h 14fef782d02440884392942c11205230",
    "row-resize": "row-resize split_v 2870a09082c103050810ffdffffe0204",
    "up": "up-arrow sb_up_arrow",
    "down": "down-arrow sb_down_arrow",
    "right-arrow": "right_ptr draft_large draft_small",
    "center": "center_ptr",
    "x": "X_cursor pirate",
    "picker": "color-picker",
    "busy": "wait watch",
    "progress": "progress left_ptr_watch half-busy 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd "
                "3ecb610c1bf2410f44200f48c40d3599",
}


def _segment(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy)


def _inside(px, py, poly):
    hit = False
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        if (ay > py) != (by > py) and px < ax + (py - ay) * (bx - ax) / (by - ay):
            hit = not hit
    return hit


def _distance(px, py, parts):
    """(distance to the shape, negative inside it; distance to the nearest
    cut, 0 inside a lit part)."""
    best, cut = 1e9, 1e9
    for part in parts:
        kind = part[0]
        if kind in ("poly", "lit"):
            poly = part[1]
            d = min(_segment(px, py, a, b) for a, b in zip(poly, poly[1:] + poly[:1]))
            d = -d if _inside(px, py, poly) else d
            best = min(best, d)
            if kind == "lit" and d < 0:
                cut = 0.0
        elif kind == "bar":
            best = min(best, _segment(px, py, part[1], part[2]) - part[3])
        elif kind == "ring":              # ("ring", centre, radius, half width)
            best = min(best, abs(math.hypot(px - part[1][0], py - part[1][1]) - part[2]) - part[3])
        else:
            cut = min(cut, _segment(px, py, part[1], part[2]))
    return best, cut


def cursor_image(parts, size, fill, line, ss=3):
    """One pointer picture as premultiplied ARGB rows."""
    scale, out = size / 24, bytearray()
    for y in range(size):
        for x in range(size):
            n_fill = n_line = 0
            halo = 0.0
            for sy in range(ss):
                for sx in range(ss):
                    d, cut = _distance((x + (sx + 0.5) / ss) / scale, (y + (sy + 0.5) / ss) / scale, parts)
                    if d < 0:
                        if cut < 0.28:
                            n_line += 1
                        else:
                            n_fill += 1
                    elif d < EDGE:
                        n_line += 1
                    elif d < EDGE + HALO:
                        halo += 0.30 * (1 - (d - EDGE) / HALO)
            total = ss * ss
            alpha = (255 * (n_fill + n_line) + int(255 * halo)) // total
            r, g, b = ((fill[i] * n_fill + line[i] * n_line) // total for i in range(3))
            out += bytes((b, g, r, alpha))
    return bytes(out)


def xcursor(parts, hot, fill, line, frames=None, delay=0, sizes=CURSOR_SIZES):
    """An Xcursor file with one image per size in CURSOR_SIZES; with
    `frames` (a list of part lists) an animation, `delay` ms per frame."""
    images = []
    for size in sizes:
        hx, hy = (int(v * size / 24) for v in hot)
        for frame in (frames or [parts]):
            images.append((size, struct.pack("<9I", 36, 0xfffd0002, size, 1, size, size, hx, hy, delay)
                           + cursor_image(frame, size, fill, line)))
    toc, pos = b"", 16 + 12 * len(images)
    for size, chunk in images:
        toc += struct.pack("<3I", 0xfffd0002, size, pos)
        pos += len(chunk)
    return b"Xcur" + struct.pack("<3I", 16, 0x10000, len(images)) + toc + b"".join(c for _, c in images)


class Link(str):
    """A file that is a symbolic link to its neighbour of this name."""


def cursor_theme(c):
    """Photon's pointers; the shapes not drawn here come from Breeze."""
    files = {"index.theme": ini([("Icon Theme", {
        "Name": "Photon", "Comment": "Black pointers with a white edge, drawn for Photon",
        "Inherits": "breeze_cursors"})])}
    seen = set()
    for shape, names in POINTER_NAMES.items():
        first, *rest = names.split()
        assert not (set(names.split()) & seen), f"pointer name listed twice: {shape}"
        seen |= set(names.split())
        if shape in ANIMATED:
            frames, hot, delay = ANIMATED[shape]
            files[f"cursors/{first}"] = xcursor(None, hot, (0, 0, 0), rgb(c["text-0"]), frames, delay)
        else:
            hot, parts = POINTERS[shape]
            files[f"cursors/{first}"] = xcursor(parts, hot, (0, 0, 0), rgb(c["text-0"]))
        for name in rest:
            files[f"cursors/{name}"] = Link(first)
    return files


# --- Launcher ----------------------------------------------------------------

LAUNCHER = "org.photon.launcher"


def launcher_tokens(c, fonts):
    """The launcher's colours and fonts (launcher/.../tokens.js), so it is
    black, white and red whatever Plasma maps its theme roles to."""
    return (".pragma library\n// Generated by photon-theme from tokens.json. Do not edit.\n"
            f"var c = {json.dumps(c, sort_keys=True)};\n"
            f"var fonts = {json.dumps(fonts, sort_keys=True)};\n"
            "function mix(a, b, t) {\n"
            "    function ch(h, i) { return parseInt(String(h).substr(1 + 2 * i, 2), 16); }\n"
            "    var out = \"#\";\n"
            "    for (var i = 0; i < 3; i++) {\n"
            "        var v = Math.round(ch(a, i) + (ch(b, i) - ch(a, i)) * t);\n"
            "        out += (v < 16 ? \"0\" : \"\") + v.toString(16);\n"
            "    }\n"
            "    return out;\n"
            "}\n")


def launcher_files(c, fonts):
    """{path under the plasmoid: data}: the QML package from launcher/, and its tokens."""
    src = HERE / "launcher" / LAUNCHER
    out = {}
    if src.is_dir():
        for f in sorted(src.rglob("*")):
            if f.is_file() and f.name != "tokens.js":
                out[str(f.relative_to(src))] = f.read_bytes()
    out["contents/ui/tokens.js"] = launcher_tokens(c, fonts)
    return out


# --- Everything --------------------------------------------------------------

def write(root, rel, data):
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    if isinstance(data, Link):
        if path.is_symlink() or path.exists():
            path.unlink()
        path.symlink_to(str(data))
    elif isinstance(data, bytes):
        path.write_bytes(data)
    else:
        path.write_text(data if data.endswith("\n") else data + "\n")


def apply_dossier(tokens, default, path):
    """Photon's refinement of Nightgrid (the dossier style, Roben 2026-12-02):
    its palette replaces the default theme's colours everywhere, the extra
    neutrals join them, and the serif joins the fonts. tokens.json itself
    stays a plain copy of Nightgrid's tokens."""
    if not path or not path.exists():
        return
    d = json.loads(path.read_text())
    colors = tokens["themes"][default]["colors"]
    colors.update(d.get("colors", {}))
    colors.update(d.get("extra", {}))
    tokens["on-accent"] = d.get("on-accent", tokens["on-accent"])
    tokens["fonts"].update(d.get("fonts", {}))
    tokens["dossier"] = {"rules": d.get("rules", {}), "motion": d.get("motion", {})}


# --- Looks (D-46) -------------------------------------------------------------
# Control Center > Looks and photon-look switch between these. looks.json
# lists them; each starts from the dossier palette and replaces what it names.
# The default Look uses the names above (PhotonNightgrid, Photon, ...); every
# other Look gets its own copy of each colour-dependent piece, named
# Photon<Label>, and a manifest that photon-look reads.

def look_palette(base, look):
    c = dict(base)
    c.update(look.get("colors", {}))
    c.update(look.get("extra", {}))
    return c


def look_qml(c, on_accent):
    """The Look as photon-ui's Look.qml (the same file gen-tokens.py --look
    writes), which Tokens.qml loads from ~/.local/share/photon/look/."""
    keys = ("bg-0", "bg-1", "bg-2", "line", "rule-2", "text-0", "text-1", "text-2", "text-3", "magenta", "danger")
    body = "".join(f'    readonly property color {k.replace("-", "_")}: "{c[k]}"\n' for k in keys if k in c)
    body += f'    readonly property color on_accent: "{on_accent}"\n'
    return ("// A Photon Look, generated by photon-theme (generate.py). Do not edit.\n"
            "import QtQuick\n\nQtObject {\n" + body + "}\n")


def build_looks(root, looks_path, base, on_accent, mono, width, height, version, default_names):
    if not looks_path or not looks_path.exists():
        return
    spec = json.loads(looks_path.read_text())
    order = []
    for ident, look in spec["looks"].items():
        label = look["label"]
        c = look_palette(base, look)
        oa = look.get("on-accent", on_accent)
        light = bool(look.get("light"))
        if ident == spec["default"]:
            names = dict(default_names)
        else:
            n = f"Photon{label}"
            names = {"colorScheme": n, "konsole": n, "wallpaper": n, "wallpaperPlugin": f"{grid_wallpaper.PLUGIN}.{ident}",
                     "kvantum": n, "aurorae": n, "plasmaStyle": n, "icons": n,
                     "folders": {style: (n if theme == PLASMA_THEME else theme.replace(PLASMA_THEME, n, 1))
                                 for style, (theme, _, _) in nightgrid_svg.FOLDER_STYLES.items()}}
            write(root, f"usr/share/color-schemes/{n}.colors", color_scheme(n, label, c, oa))
            write(root, f"usr/share/konsole/{n}.colorscheme", konsole_scheme(label, c))
            write(root, f"usr/share/wallpapers/{n}/metadata.json", json.dumps({
                "KPlugin": {"Id": n, "Name": f"Photon {label}", "License": "GPL-3.0-or-later",
                            "Authors": [{"Name": "Photon Orchestrator"}]}}, indent=2))
            picture = f"/usr/share/wallpapers/{n}/contents/images/{width}x{height}.png"
            write(root, picture.lstrip("/"), wallpaper(c, width, height))
            plugin = names["wallpaperPlugin"]
            for rel, data in grid_wallpaper.files(c, picture, width, height, version, wordmark_place(width, height)).items():
                if rel == "metadata.json":
                    data = data.replace(f'"{grid_wallpaper.PLUGIN}"', f'"{plugin}"').replace("Photon Grid", f"Photon Grid ({label})")
                write(root, f"usr/share/plasma/wallpapers/{plugin}/{rel}", data)
            write(root, f"usr/share/plasma/wallpapers/{plugin}/contents/images/wordmark.png", wordmark(c))
            write(root, f"usr/share/Kvantum/{n}/{n}.svg", kvantum_svg.kvantum_svg(c))
            write(root, f"usr/share/Kvantum/{n}/{n}.kvconfig", kvantum_svg.kvantum_config(c))
            deco = f"usr/share/aurorae/themes/{n}"
            write(root, f"{deco}/decoration.svg", nightgrid_svg.aurorae_decoration(c))
            for kind in nightgrid_svg.AURORAE_BUTTONS:
                write(root, f"{deco}/{kind}.svg", nightgrid_svg.aurorae_button(kind, c))
            write(root, f"{deco}/{n}rc", nightgrid_svg.aurorae_rc(c))
            write(root, f"{deco}/metadata.desktop", ini([("Desktop Entry", {
                "Name": f"Photon {label}", "Comment": f"Nightgrid window frames, {label} Look",
                "X-KDE-PluginInfo-Name": n, "X-KDE-PluginInfo-Version": version,
                "X-KDE-PluginInfo-License": "GPL-3.0-or-later", "X-KDE-PluginInfo-EnabledByDefault": "true"})]))
            style = f"usr/share/plasma/desktoptheme/{n}"
            write(root, f"{style}/metadata.json", json.dumps({
                "KPlugin": {"Id": n, "Name": f"Photon {label}", "License": "GPL-3.0-or-later", "Version": version,
                            "Description": f"Nightgrid panels, {label} Look", "Authors": [{"Name": "Photon Orchestrator"}]},
                "X-Plasma-API": "5.0"}, indent=2))
            write(root, f"{style}/plasmarc", ini([("ContrastEffect", {"enabled": "true", "contrast": 0.2,
                                                                      "intensity": 0.6, "saturation": 1.4})]))
            panel = nightgrid_svg.plasma_frame(c, alpha=0.92)
            popup = nightgrid_svg.plasma_frame(c, alpha=0.96)
            tip = nightgrid_svg.plasma_frame(c, alpha=1.0, cs=8, cut=6, surface="bg-2")
            for sub in ("", "translucent/", "opaque/", "solid/"):
                write(root, f"{style}/{sub}widgets/panel-background.svg", panel)
                write(root, f"{style}/{sub}dialogs/background.svg", popup)
                write(root, f"{style}/{sub}widgets/tooltip.svg", tip)
                write(root, f"{style}/{sub}widgets/background.svg", popup)
            inherit = "breeze,breeze-dark,hicolor" if light else "breeze-dark,breeze,hicolor"
            icon_files, icon_links = nightgrid_svg.icon_theme(c)
            for rel, data in icon_files.items():
                if rel == "index.theme":
                    data = (data.replace("Name=Photon", f"Name=Photon {label}", 1)
                                .replace("Inherits=breeze-dark,breeze,hicolor", f"Inherits={inherit}"))
                write(root, f"usr/share/icons/{n}/{rel}", data)
            for rel, target in icon_links.items():
                write(root, f"usr/share/icons/{n}/{rel}", Link(target))
            for theme, files in nightgrid_svg.folder_themes(c).items():
                own = theme.replace(PLASMA_THEME, n, 1)
                for rel, data in files.items():
                    if rel == "index.theme":
                        data = (data.replace("Name=Photon", f"Name=Photon {label}", 1)
                                    .replace("Inherits=Photon,breeze-dark,breeze,hicolor", f"Inherits={n},{inherit}"))
                    write(root, f"usr/share/icons/{own}/{rel}", data)
            write(root, f"usr/share/photon/theme/looks/{ident}/boot-wallpaper.png", wallpaper(c, 1920, 1080))
        # photon-limine-theme --look puts these in the boot menu (the default
        # Look's picture is the one in usr/share/photon/theme).
        write(root, f"usr/share/photon/theme/looks/{ident}/limine.conf", limine(c))
        manifest = {"id": ident, "label": label, "caption": look.get("caption", ""), "light": light,
                    "swatch": {"bg": c["bg-0"], "surface": c["bg-1"], "line": c["rule-2"] if "rule-2" in c else c["line"],
                               "text": c["text-0"], "mid": c["text-1"], "signal": c["magenta"]},
                    **names}
        write(root, f"usr/share/photon/theme/looks/{ident}/look.json", json.dumps(manifest, indent=2))
        write(root, f"usr/share/photon/theme/looks/{ident}/Look.qml", look_qml(c, oa))
        order.append(ident)
    write(root, "usr/share/photon/theme/looks/index.json",
          json.dumps({"default": spec["default"], "order": order}, indent=2))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", type=pathlib.Path)
    ap.add_argument("--tokens", type=pathlib.Path, default=HERE / "tokens.json")
    ap.add_argument("--theme", help="default theme (defaults to the one in tokens.json)")
    ap.add_argument("--dossier", type=pathlib.Path, default=HERE / "dossier.json")
    ap.add_argument("--looks", type=pathlib.Path, default=HERE / "looks.json")
    ap.add_argument("--version", default="0.1.0")
    ap.add_argument("--wallpaper-size", default="3840x2160")
    args = ap.parse_args()

    tokens = json.loads(args.tokens.read_text())
    default = args.theme or tokens["default"]
    apply_dossier(tokens, default, args.dossier)
    mono, display = tokens["fonts"]["mono"], tokens["fonts"]["display"]
    on_accent = tokens["on-accent"]
    width, height = (int(v) for v in args.wallpaper_size.split("x"))
    root = args.root

    for ident, theme in tokens["themes"].items():
        label, c = theme["label"].title(), theme["colors"]
        scheme = SCHEME.format(label=label)
        write(root, f"usr/share/color-schemes/{scheme}.colors", color_scheme(scheme, label, c, on_accent))
        write(root, f"usr/share/konsole/{scheme}.colorscheme", konsole_scheme(label, c))
        wp = WALLPAPER.format(label=label)
        write(root, f"usr/share/wallpapers/{wp}/metadata.json", json.dumps({
            "KPlugin": {"Id": wp, "Name": f"Photon {label}", "License": "GPL-3.0-or-later",
                        "Authors": [{"Name": "Photon Orchestrator"}]},
        }, indent=2))
        write(root, f"usr/share/wallpapers/{wp}/contents/images/{width}x{height}.png", wallpaper(c, width, height))

    theme = tokens["themes"][default]
    label, c = theme["label"].title(), theme["colors"]
    scheme, wp = SCHEME.format(label=label), WALLPAPER.format(label=label)

    # The animated backdrop (D-36): the default theme's picture, with pulses.
    picture = f"/usr/share/wallpapers/{wp}/contents/images/{width}x{height}.png"
    for rel, data in grid_wallpaper.files(c, picture, width, height, args.version, wordmark_place(width, height)).items():
        write(root, f"usr/share/plasma/wallpapers/{grid_wallpaper.PLUGIN}/{rel}", data)
    write(root, f"usr/share/plasma/wallpapers/{grid_wallpaper.PLUGIN}/contents/images/wordmark.png", wordmark(c))

    # The power animations (D-40): the same picture's measures, and the name.
    write(root, "usr/share/photon/curtain/Curtain.qml",
          curtain.qml(c, width, height, wordmark_place(width, height), "wordmark.png"))
    write(root, "usr/share/photon/curtain/wordmark.png", wordmark(c))

    write(root, "usr/share/konsole/Photon.profile", konsole_profile(scheme, c, mono))
    write(root, "etc/xdg/konsolerc", ini([("Desktop Entry", {"DefaultProfile": "Photon.profile"})]))

    # Look-and-feel package: the login greeter and the session both read
    # LookAndFeelPackage from kdeglobals and take their defaults from here.
    # Whatever it does not ship (splash, lock screen, layouts) falls back to
    # Breeze.
    lnf = f"usr/share/plasma/look-and-feel/{LNF_ID}"
    write(root, f"{lnf}/metadata.json", json.dumps({
        "KPackageStructure": "Plasma/LookAndFeel",
        "KPlugin": {
            "Id": LNF_ID, "Name": "Photon Nightgrid",
            "Description": "Photon Orchestrator's default look, generated from the Nightgrid design tokens",
            "Authors": [{"Name": "Photon Orchestrator"}],
            "Category": "", "License": "GPL-3.0-or-later", "Version": args.version,
            "Website": "https://github.com/TheRoben-Dev/Photon-Arch",
        },
        "X-Plasma-APIVersion": "2",
    }, indent=2))
    write(root, f"{lnf}/contents/defaults", ini([
        ("kdeglobals][KDE", {"widgetStyle": "kvantum"}),
        ("kdeglobals][General", {"ColorScheme": scheme}),
        ("kdeglobals][Icons", {"Theme": PLASMA_THEME}),
        ("kdeglobals][Sounds", {"Theme": SOUNDS}),
        ("plasmarc][Theme", {"name": PLASMA_THEME}),
        ("Wallpaper", {"Image": wp}),
        ("kcminputrc][Mouse", {"cursorTheme": CURSORS}),
        ("kwinrc][org.kde.kdecoration2", {"library": "org.kde.kwin.aurorae", "theme": f"__aurorae__svg__{AURORAE}"}),
        ("KSplash", {"Theme": LNF_ID}),
    ]))

    write(root, f"{lnf}/contents/layouts/org.kde.plasma.desktop-layout.js", layout())

    # System-wide defaults. A user's own choice in System Settings is written
    # to ~/.config and wins over these.
    write(root, "etc/xdg/kdeglobals", ini([
        ("KDE", {"LookAndFeelPackage": LNF_ID, "widgetStyle": "kvantum"}),
        ("General", {
            "ColorScheme": scheme,
            "font": qfont(UI_FONT, 10), "menuFont": qfont(UI_FONT, 10), "toolBarFont": qfont(UI_FONT, 10),
            "smallestReadableFont": qfont(UI_FONT, 8), "fixed": qfont(mono, 10),
        }),
        ("Icons", {"Theme": PLASMA_THEME}),
        ("Sounds", {"Theme": SOUNDS}),
        ("WM", {"activeFont": qfont(display, 12, 600)}),
    ]))
    write(root, "etc/xdg/ksplashrc", ini([("KSplash", {"Engine": "KSplashQML", "Theme": LNF_ID})]))
    write(root, f"{lnf}/contents/splash/Splash.qml", splash_qml(c, display, mono))
    # The same defaults as system files: the look-and-feel defaults are only a
    # fallback, and these three are what makes the desktop look like Nightgrid.
    write(root, "etc/xdg/plasmarc", ini([("Theme", {"name": PLASMA_THEME})]))
    write(root, "etc/xdg/kwinrc", ini([
        ("org.kde.kdecoration2", {"library": "org.kde.kwin.aurorae", "theme": f"__aurorae__svg__{AURORAE}",
                                  "ButtonsOnLeft": "", "ButtonsOnRight": "IAX", "BorderSize": "Normal"}),
    ]))
    # Lock screen: photon-ui's dossier plate (org.photon.dossier) carries the
    # clock, so Plasma's own clock stays hidden until a key is pressed. The
    # image stays configured for when that plugin is missing.
    write(root, "etc/xdg/kscreenlockerrc", ini([
        ("Greeter", {"WallpaperPlugin": "org.photon.dossier"}),
        ("Greeter][LnF][General", {"alwaysShowClock": "false"}),
        ("Greeter][Wallpaper][org.kde.image][General", {
            "Image": f"/usr/share/wallpapers/{wp}/", "PreviewImage": f"/usr/share/wallpapers/{wp}/"}),
    ]))

    # Login screen: the same wallpaper (the greeter reads it from the login
    # manager's own configuration).
    write(root, "usr/lib/plasmalogin/plasmalogin.conf.d/50-photon-theme.conf", ini([
        ("Greeter", {"WallpaperPluginId": "org.kde.image"}),
        ("Greeter][Wallpaper][org.kde.image][General", {
            "Image": f"/usr/share/wallpapers/{wp}/", "PreviewImage": f"/usr/share/wallpapers/{wp}/"}),
    ]))

    # Controls inside applications (Kvantum): the same shapes on buttons, inputs, tabs.
    write(root, "usr/share/Kvantum/Photon/Photon.svg", kvantum_svg.kvantum_svg(c))
    write(root, "usr/share/Kvantum/Photon/Photon.kvconfig", kvantum_svg.kvantum_config(c))
    write(root, "etc/xdg/Kvantum/kvantum.kvconfig", "[General]\ntheme=Photon\n")

    # Window decoration (Aurorae): cut top left corner, red bracket on the active window.
    deco = f"usr/share/aurorae/themes/{AURORAE}"
    write(root, f"{deco}/decoration.svg", nightgrid_svg.aurorae_decoration(c))
    for kind in nightgrid_svg.AURORAE_BUTTONS:
        write(root, f"{deco}/{kind}.svg", nightgrid_svg.aurorae_button(kind, c))
    write(root, f"{deco}/{AURORAE}rc", nightgrid_svg.aurorae_rc(c))
    write(root, f"{deco}/metadata.desktop", ini([("Desktop Entry", {
        "Name": "Photon", "Comment": "Nightgrid window frames: cut corner, hairline, a red bracket on the active window",
        "X-KDE-PluginInfo-Name": AURORAE, "X-KDE-PluginInfo-Version": args.version,
        "X-KDE-PluginInfo-License": "GPL-3.0-or-later", "X-KDE-PluginInfo-EnabledByDefault": "true"})]))

    # Plasma style: panel, popups and tooltips as Nightgrid panels. Everything
    # it does not ship comes from Breeze, coloured by the colour scheme.
    style = f"usr/share/plasma/desktoptheme/{PLASMA_THEME}"
    write(root, f"{style}/metadata.json", json.dumps({
        "KPlugin": {"Id": PLASMA_THEME, "Name": "Photon", "License": "GPL-3.0-or-later", "Version": args.version,
                    "Description": "Nightgrid panels: cut corners, hairlines, brackets",
                    "Authors": [{"Name": "Photon Orchestrator"}],
                    "Website": "https://github.com/TheRoben-Dev/Photon-Arch"},
        "X-Plasma-API": "5.0",
    }, indent=2))
    write(root, f"{style}/plasmarc", ini([("ContrastEffect", {"enabled": "true", "contrast": 0.2,
                                                              "intensity": 0.6, "saturation": 1.4})]))
    panel = nightgrid_svg.plasma_frame(c, alpha=0.92)
    popup = nightgrid_svg.plasma_frame(c, alpha=0.96)
    tip = nightgrid_svg.plasma_frame(c, alpha=1.0, cs=8, cut=6, surface="bg-2")
    for sub in ("", "translucent/", "opaque/", "solid/"):
        write(root, f"{style}/{sub}widgets/panel-background.svg", panel)
        write(root, f"{style}/{sub}dialogs/background.svg", popup)
        write(root, f"{style}/{sub}widgets/tooltip.svg", tip)
        write(root, f"{style}/{sub}widgets/background.svg", popup)

    # Icon theme: folders and the main applications redrawn; the rest is
    # Breeze, which follows the colour scheme.
    icon_files, icon_links = nightgrid_svg.icon_theme(c)
    for rel, data in icon_files.items():
        write(root, f"usr/share/icons/{PLASMA_THEME}/{rel}", data)
    for rel, target in icon_links.items():
        write(root, f"usr/share/icons/{PLASMA_THEME}/{rel}", Link(target))
    # Photon's own applications keep their icon under any other icon theme.
    for name, svg in nightgrid_icons.hicolor(c).items():
        write(root, f"usr/share/icons/hicolor/scalable/apps/{name}.svg", svg)

    # The application launcher (replaces Kickoff on the default panel).
    for rel, data in launcher_files(c, tokens["fonts"]).items():
        write(root, f"usr/share/plasma/plasmoids/{LAUNCHER}/{rel}", data)

    # Sound theme, and the default.
    for rel, data in sounds.theme().items():
        write(root, f"usr/share/sounds/{SOUNDS}/{rel}", data)
    # The dossier variant (print head, stamp, paper), chosen in System
    # Settings, Notifications, Sound theme; inherits the one above.
    for rel, data in sounds.dossier_theme().items():
        write(root, f"usr/share/sounds/{SOUNDS}-Dossier/{rel}", data)
    # The other folder finishes, each an icon theme that inherits the one above.
    for theme, files in nightgrid_svg.folder_themes(c).items():
        for rel, data in files.items():
            write(root, f"usr/share/icons/{theme}/{rel}", data)

    write(root, "usr/share/photon/theme/limine.conf", limine(c))
    write(root, "usr/share/photon/theme/boot-wallpaper.png", wallpaper(c, 1920, 1080))

    # Mouse pointer.
    for rel, data in cursor_theme(c).items():
        write(root, f"usr/share/icons/{CURSORS}/{rel}", data)
    write(root, "etc/xdg/kcminputrc", ini([("Mouse", {"cursorTheme": CURSORS})]))

    # Boot splash. Installed everywhere, shown where "photon-boot-splash on" was run.
    for rel, data in plymouth(c).items():
        write(root, f"usr/share/plymouth/themes/photon/{rel}", data)

    # The Looks (D-46): the default one under the names above, and the others.
    folders = {style: theme for style, (theme, _, _) in nightgrid_svg.FOLDER_STYLES.items()}
    build_looks(root, args.looks, c, on_accent, mono, width, height, args.version, {
        "colorScheme": scheme, "konsole": scheme, "wallpaper": wp, "wallpaperPlugin": grid_wallpaper.PLUGIN,
        "kvantum": "Photon", "aurorae": AURORAE, "plasmaStyle": PLASMA_THEME, "icons": PLASMA_THEME,
        "folders": folders})

    # For tests and for other packages that need the palette at run time.
    write(root, "usr/share/photon/theme/tokens.json", json.dumps(tokens, indent=2))
    write(root, "usr/share/photon/theme/default", f"{default}\n")


if __name__ == "__main__":
    main()
