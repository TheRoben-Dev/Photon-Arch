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
import kvantum_svg  # noqa: E402
import nightgrid_svg  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
LNF_ID = "org.photon.nightgrid.desktop"
SCHEME = "Photon{label}"          # PhotonNightgrid, PhotonIce, PhotonBloodline
WALLPAPER = "Photon{label}"
UI_FONT = "Noto Sans"             # body text; Nightgrid's own UI is mono, a desktop is not
PLASMA_THEME = "Photon"           # Plasma style, icon theme and window decoration share the name
AURORAE = "Photon"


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
    """Roles on the desktop: cyan leads (focus, links, selection), magenta is
    second (hover, the active item), red is for danger only. Nightgrid's
    yellow accent stays out of the chrome."""
    lead, second = c["cyan"], c["magenta"]

    def group(bg, alt, fg=c["text-0"]):
        return {
            "BackgroundAlternate": kde(alt),
            "BackgroundNormal": kde(bg),
            "DecorationFocus": kde(lead),
            "DecorationHover": kde(second),
            "ForegroundActive": kde(second),
            "ForegroundInactive": kde(c["text-1"]),
            "ForegroundLink": kde(lead),
            "ForegroundNegative": kde(c["danger"]),
            "ForegroundNeutral": kde(c["warn"]),
            "ForegroundNormal": kde(fg),
            "ForegroundPositive": kde(c["ok"]),
            "ForegroundVisited": kde(second),
        }

    # Selection: a cyan wash over the surface with normal text on it, as in
    # Nightgrid (::selection is cyan at 35 %), not a solid bright fill.
    selection = group(mix(c["bg-1"], lead, 0.34), mix(c["bg-1"], lead, 0.22))
    selection["ForegroundInactive"] = kde(mix(c["text-0"], lead, 0.35))
    selection["ForegroundLink"] = kde(c["mint"])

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
            "activeBackground": kde(c["bg-1"]), "activeBlend": kde(lead), "activeForeground": kde(c["text-0"]),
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
            "UseCustomCursorColor": "true", "CustomCursorColor": kde(c["cyan"]),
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


def wallpaper(c, width, height):
    """Nightgrid's backdrop with depth: the dot grid and major lines on bg-0,
    a cyan glow rising from the lower left and a magenta one from the upper
    right, a vignette, and the screen framed by the two corner brackets.

    Nightgrid draws dots every 16 px and lines every 128 px at 1x; the
    wallpaper is drawn at 2x for a 4K image, and scales down cleanly.
    """
    scale = max(1, round(width / 1920))
    dot, major = 16 * scale, 128 * scale
    bg, line = rgb(c["bg-0"]), rgb(c["line"])
    dotc = rgb(mix(c["bg-0"], c["line"], 0.75))
    tick = rgb(mix(c["line"], c["text-1"], 0.45))
    lead, second = rgb(c["cyan"]), rgb(c["magenta"])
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
    glows = [(0.16 * width, 0.92 * height, 0.42 * width, 0.20, lead),
             (0.90 * width, 0.04 * height, 0.36 * width, 0.15, second)]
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
            out[i] = min(255, int((r + lead[0] * a0 + second[0] * a1) * dark))
            out[i + 1] = min(255, int((g + lead[1] * a0 + second[1] * a1) * dark))
            out[i + 2] = min(255, int((b + lead[2] * a0 + second[2] * a1) * dark))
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
    leadb, secondb = bytes(lead), bytes(second)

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
            s.append((fx0 + cut + 6 * scale, fx0 + cut + 6 * scale + major // 2, secondb))
        # Bottom right bracket, mirrored.
        if fy1 - t < y <= fy1:
            s.append((fx1 - run, fx1 - cut, secondb))
        if fy1 - cut - t < y <= fy1:
            x = fx1 - cut + (fy1 - y)
            s.append((min(fx1, x + t // 2) - t - scale, min(fx1, x + t // 2), secondb))
        if fy1 - run < y <= fy1 - cut:
            s.append((fx1 - t, fx1, secondb))
        return s

    def rows():
        for y in range(height):
            key = (row_kind(y), gy(0, y), gy(1, y), vignette(y))
            if key not in cache:
                cache[key] = build(*key)
            row = cache[key]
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
// Photon's pinned applications.
loadTemplate("org.kde.plasma.desktop.defaultPanel")

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {{
    desktopsArray[j].wallpaperPlugin = 'org.kde.image';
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
        "interface_branding_colour": h(c["cyan"]),
        "interface_help_colour": h(c["text-1"]),
        "interface_help_colour_bright": h(c["cyan"]),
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
            Text {{ text: "//"; color: "{c['cyan']}"; font.family: "{display}"; font.pixelSize: 30; font.weight: Font.DemiBold }}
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
                    color: index < root.stage ? (index === root.stage - 1 ? "{c['magenta']}" : "{c['cyan']}") : "{c['bg-2']}"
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


# --- Everything --------------------------------------------------------------

def write(root, rel, data):
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    if isinstance(data, bytes):
        path.write_bytes(data)
    else:
        path.write_text(data if data.endswith("\n") else data + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", type=pathlib.Path)
    ap.add_argument("--tokens", type=pathlib.Path, default=HERE / "tokens.json")
    ap.add_argument("--theme", help="default theme (defaults to the one in tokens.json)")
    ap.add_argument("--version", default="0.1.0")
    ap.add_argument("--wallpaper-size", default="3840x2160")
    args = ap.parse_args()

    tokens = json.loads(args.tokens.read_text())
    default = args.theme or tokens["default"]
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
            "KPlugin": {"Id": wp, "Name": f"Photon {label}", "License": "MIT",
                        "Authors": [{"Name": "Photon Orchestrator"}]},
        }, indent=2))
        write(root, f"usr/share/wallpapers/{wp}/contents/images/{width}x{height}.png", wallpaper(c, width, height))

    theme = tokens["themes"][default]
    label, c = theme["label"].title(), theme["colors"]
    scheme, wp = SCHEME.format(label=label), WALLPAPER.format(label=label)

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
            "Category": "", "License": "MIT", "Version": args.version,
            "Website": "https://github.com/TheRoben-Dev/Photon-Arch",
        },
        "X-Plasma-APIVersion": "2",
    }, indent=2))
    write(root, f"{lnf}/contents/defaults", ini([
        ("kdeglobals][KDE", {"widgetStyle": "kvantum"}),
        ("kdeglobals][General", {"ColorScheme": scheme}),
        ("kdeglobals][Icons", {"Theme": PLASMA_THEME}),
        ("plasmarc][Theme", {"name": PLASMA_THEME}),
        ("Wallpaper", {"Image": wp}),
        ("kcminputrc][Mouse", {"cursorTheme": "breeze_cursors"}),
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
    write(root, "etc/xdg/kscreenlockerrc", ini([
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

    # Window decoration (Aurorae): cut top left corner, cyan lead line.
    deco = f"usr/share/aurorae/themes/{AURORAE}"
    write(root, f"{deco}/decoration.svg", nightgrid_svg.aurorae_decoration(c))
    for kind in nightgrid_svg.AURORAE_BUTTONS:
        write(root, f"{deco}/{kind}.svg", nightgrid_svg.aurorae_button(kind, c))
    write(root, f"{deco}/{AURORAE}rc", nightgrid_svg.aurorae_rc(c))
    write(root, f"{deco}/metadata.desktop", ini([("Desktop Entry", {
        "Name": "Photon", "Comment": "Nightgrid window frames: cut corner, hairline, cyan lead line",
        "X-KDE-PluginInfo-Name": AURORAE, "X-KDE-PluginInfo-Version": args.version,
        "X-KDE-PluginInfo-License": "MIT", "X-KDE-PluginInfo-EnabledByDefault": "true"})]))

    # Plasma style: panel, popups and tooltips as Nightgrid panels. Everything
    # it does not ship comes from Breeze, coloured by the colour scheme.
    style = f"usr/share/plasma/desktoptheme/{PLASMA_THEME}"
    write(root, f"{style}/metadata.json", json.dumps({
        "KPlugin": {"Id": PLASMA_THEME, "Name": "Photon", "License": "MIT", "Version": args.version,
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
    for rel, data in nightgrid_svg.icon_theme(c).items():
        write(root, f"usr/share/icons/{PLASMA_THEME}/{rel}", data)

    write(root, "usr/share/photon/theme/limine.conf", limine(c))
    write(root, "usr/share/photon/theme/boot-wallpaper.png", wallpaper(c, 1920, 1080))

    # For tests and for other packages that need the palette at run time.
    write(root, "usr/share/photon/theme/tokens.json", json.dumps(tokens, indent=2))
    write(root, "usr/share/photon/theme/default", f"{default}\n")


if __name__ == "__main__":
    main()
