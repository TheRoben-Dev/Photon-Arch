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
import pathlib
import struct
import zlib

HERE = pathlib.Path(__file__).resolve().parent
LNF_ID = "org.photon.nightgrid.desktop"
SCHEME = "Photon{label}"          # PhotonNightgrid, PhotonIce, PhotonBloodline
WALLPAPER = "Photon{label}"
UI_FONT = "Noto Sans"             # body text; Nightgrid's own UI is mono, a desktop is not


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
    def group(bg, alt, fg=c["text-0"]):
        return {
            "BackgroundAlternate": kde(alt),
            "BackgroundNormal": kde(bg),
            "DecorationFocus": kde(c["accent"]),
            "DecorationHover": kde(c["cyan"]),
            "ForegroundActive": kde(c["cyan"]),
            "ForegroundInactive": kde(c["text-1"]),
            "ForegroundLink": kde(c["cyan"]),
            "ForegroundNegative": kde(c["danger"]),
            "ForegroundNeutral": kde(c["warn"]),
            "ForegroundNormal": kde(fg),
            "ForegroundPositive": kde(c["ok"]),
            "ForegroundVisited": kde(c["magenta"]),
        }

    selection = group(c["accent"], mix(c["accent"], c["bg-0"], 0.25), on_accent)
    # On the accent every foreground role has to stay readable.
    for key in ("ForegroundActive", "ForegroundInactive", "ForegroundLink", "ForegroundNegative",
                "ForegroundNeutral", "ForegroundPositive", "ForegroundVisited"):
        selection[key] = kde(mix(on_accent, c["accent"], 0.25) if key == "ForegroundInactive" else on_accent)
    selection["DecorationFocus"] = kde(c["accent"])
    selection["DecorationHover"] = kde(c["cyan"])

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
        ("General", {"ColorScheme": name, "Name": f"Photon {label.title()}", "shadeSortColumn": "true"}),
        ("KDE", {"contrast": 4}),
        ("WM", {
            "activeBackground": kde(c["bg-1"]), "activeBlend": kde(c["accent"]), "activeForeground": kde(c["text-0"]),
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
            "UseCustomCursorColor": "true", "CustomCursorColor": kde(c["magenta"]),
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
    """Nightgrid's backdrop: a dot grid with wider lines, on bg-0.

    Nightgrid draws dots every 16 px and lines every 128 px at 1x; the
    wallpaper is drawn at 2x for a 4K image, and scales down cleanly.
    """
    scale = max(1, round(width / 1920))
    dot, major = 16 * scale, 128 * scale
    bg, line = bytes(rgb(c["bg-0"])), bytes(rgb(c["line"]))
    dotc = bytes(rgb(mix(c["bg-0"], c["line"], 0.75)))
    tick = bytes(rgb(mix(c["line"], c["text-1"], 0.45)))
    accent = bytes(rgb(c["accent"]))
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

    cache = {}

    def build(kind):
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
        return b"".join(px)

    # One accent mark: a short bar on the major line left of centre, like the
    # active edge of a Nightgrid panel.
    ay = (height // 2) - ((height // 2 - oy) % major) + major
    ax0 = (width // 2) - 3 * major
    ax1 = ax0 + major // 2

    def rows():
        for y in range(height):
            kind = row_kind(y)
            if kind not in cache:
                cache[kind] = build(kind)
            row = cache[kind]
            if ay <= y < ay + scale * 2:
                row = row[:ax0 * 3] + accent * (ax1 - ax0) + row[ax1 * 3:]
            yield row

    return png(width, height, rows())


# --- Panel layout ------------------------------------------------------------

# Pinned in the task manager of a new user's panel, in this order.
LAUNCHERS = [
    "preferred://filemanager",
    "preferred://browser",
    "applications:org.kde.konsole.desktop",
    "applications:Nightgrid.desktop",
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
        "interface_branding_colour": h(c["accent"]),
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
        ("kdeglobals][KDE", {"widgetStyle": "Breeze"}),
        ("kdeglobals][General", {"ColorScheme": scheme}),
        ("kdeglobals][Icons", {"Theme": "breeze-dark"}),
        ("plasmarc][Theme", {"name": "default"}),
        ("Wallpaper", {"Image": wp}),
        ("kcminputrc][Mouse", {"cursorTheme": "breeze_cursors"}),
        ("kwinrc][org.kde.kdecoration2", {"library": "org.kde.breeze", "theme": "Breeze"}),
        ("KSplash", {"Theme": "org.kde.breeze.desktop"}),
    ]))

    write(root, f"{lnf}/contents/layouts/org.kde.plasma.desktop-layout.js", layout())

    # System-wide defaults. A user's own choice in System Settings is written
    # to ~/.config and wins over these.
    write(root, "etc/xdg/kdeglobals", ini([
        ("KDE", {"LookAndFeelPackage": LNF_ID, "widgetStyle": "Breeze"}),
        ("General", {
            "ColorScheme": scheme,
            "font": qfont(UI_FONT, 10), "menuFont": qfont(UI_FONT, 10), "toolBarFont": qfont(UI_FONT, 10),
            "smallestReadableFont": qfont(UI_FONT, 8), "fixed": qfont(mono, 10),
        }),
        ("Icons", {"Theme": "breeze-dark"}),
        ("WM", {"activeFont": qfont(display, 12, 600)}),
    ]))
    write(root, "etc/xdg/ksplashrc", ini([("KSplash", {"Engine": "KSplashQML", "Theme": "org.kde.breeze.desktop"})]))

    write(root, "usr/share/photon/theme/limine.conf", limine(c))
    write(root, "usr/share/photon/theme/boot-wallpaper.png", wallpaper(c, 1920, 1080))

    # For tests and for other packages that need the palette at run time.
    write(root, "usr/share/photon/theme/tokens.json", json.dumps(tokens, indent=2))
    write(root, "usr/share/photon/theme/default", f"{default}\n")


if __name__ == "__main__":
    main()
