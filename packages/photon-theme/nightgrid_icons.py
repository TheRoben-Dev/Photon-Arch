"""The rest of Photon's icon theme: applications, settings pages, categories,
devices, file types and the status icons of the panel.

Every icon is one line glyph from GLYPHS, shown one of three ways:
  tile   a black tile with a grey hairline (applications, settings, dialogs)
  page   a sheet with a folded corner (file types)
  bare   the glyph alone, in the text colour of the colour scheme (devices,
         status, and every icon at 24 pixels and below, where a tile is noise)

Breeze has several hundred names per context. Rather than draw each, RULES
maps a name to a glyph by what the name says, and every name Breeze has in a
context gets an icon (breeze-names.txt, read from Arch's breeze-icons by
ci/probe.sh), so nothing in these contexts falls through to a stock picture.
Breeze's action icons (4350 one-colour line glyphs for menus and toolbars)
are left as they are: they already take the scheme's text colour.
"""
import json
import pathlib
import re

from nightgrid_svg import GLYPHS, _blend, _glyph_at, _stroke, _svg, icon_app, plate, tile_ground, tile_rule

GLYPHS.update({
    "swatches": "M12,12 H36 V36 H12 Z M28,28 H52 V52 H28 Z",
    "cursor": "M18,10 V46 L28,37 L35,52 L41,49 L34,35 H47 Z",
    "font": "M14,52 L32,12 L50,52 M21,38 H43",
    "keyboard": "M8,18 H56 V46 H8 Z M16,26 H16.1 M24,26 H24.1 M32,26 H32.1 M40,26 H40.1 M48,26 H48.1 M20,38 H44",
    "mouse": "M22,10 H42 L46,16 V46 L40,54 H24 L18,46 V16 Z M32,10 V26 M18,26 H46",
    "touchpad": "M10,12 H54 V52 H10 Z M10,40 H54 M32,40 V52",
    "speaker": "M10,24 H20 L32,12 V52 L20,40 H10 Z M40,24 L46,32 L40,40 M46,16 L56,32 L46,48",
    "speaker-low": "M10,24 H20 L32,12 V52 L20,40 H10 Z M40,24 L46,32 L40,40",
    "speaker-none": "M10,24 H20 L32,12 V52 L20,40 H10 Z",
    "speaker-mute": "M10,24 H20 L32,12 V52 L20,40 H10 Z M40,24 L54,40 M54,24 L40,40",
    "wifi": "M8,26 L32,10 L56,26 M16,36 L32,24 L48,36 M24,46 L32,40 L40,46 M32,53 H32.1",
    "wifi-3": "M16,36 L32,24 L48,36 M24,46 L32,40 L40,46 M32,53 H32.1",
    "wifi-2": "M24,46 L32,40 L40,46 M32,53 H32.1",
    "wifi-1": "M32,53 H32.1",
    "wifi-off": "M8,26 L32,10 L56,26 M16,36 L32,24 L48,36 M24,46 L32,40 L40,46 M32,53 H32.1 M10,54 L54,10",
    "bluetooth": "M20,22 L44,42 L32,54 V10 L44,22 L20,42",
    "bluetooth-off": "M20,22 L44,42 L32,54 V10 L44,22 L20,42 M10,54 L54,10",
    "battery": "M8,20 H50 V44 H8 Z M50,27 H56 V37 H50",
    "bell": "M16,44 L20,38 V26 L26,16 H38 L44,26 V38 L48,44 Z M28,51 H36 M32,10 V16",
    "bell-off": "M16,44 L20,38 V26 L26,16 H38 L44,26 V38 L48,44 Z M28,51 H36 M32,10 V16 M10,54 L54,10",
    "shield": "M32,8 L52,16 V34 L32,56 L12,34 V16 Z",
    "shield-check": "M32,8 L52,16 V34 L32,56 L12,34 V16 Z M23,29 L30,36 L42,22",
    "firewall": "M10,14 H54 V50 H10 Z M10,26 H54 M10,38 H54 M32,14 V26 M22,26 V38 M42,26 V38 M32,38 V50",
    "key": "M14,32 L22,24 L30,32 L22,40 Z M30,32 H54 M46,32 V42 M54,32 V40",
    "printer": "M18,22 V10 H46 V22 M18,44 H10 V22 H54 V44 H46 M18,36 H46 V54 H18 Z",
    "usb": "M22,24 H42 V54 H22 Z M26,24 V10 H38 V24 M30,17 H30.1 M34,17 H34.1",
    "phone": "M20,8 H44 V56 H20 Z M28,48 H36",
    "tablet": "M12,10 H52 V54 H12 Z M28,46 H36",
    "laptop": "M14,14 H50 V40 H14 Z M8,50 H56 M14,40 L8,50 M50,40 L56,50",
    "chip": "M20,20 H44 V44 H20 Z M27,27 H37 V37 H27 Z M26,20 V12 M38,20 V12 M26,44 V52 M38,44 V52 "
            "M20,26 H12 M20,38 H12 M44,26 H52 M44,38 H52",
    "memory": "M8,20 H56 V42 H8 Z M16,42 V50 M24,42 V50 M32,42 V50 M40,42 V50 M48,42 V50 M16,27 H24 V34 H16 Z M32,30 H48",
    "camera": "M8,20 H20 L24,14 H40 L44,20 H56 V50 H8 Z M32,27 A8,8 0 1 1 31.9,27",
    "camcorder": "M8,20 H42 V44 H8 Z M42,28 L56,20 V44 L42,36",
    "mic": "M26,10 H38 V34 H26 Z M18,28 V36 L24,42 H40 L46,36 V28 M32,42 V54 M24,54 H40",
    "mic-off": "M26,10 H38 V34 H26 Z M18,28 V36 L24,42 H40 L46,36 V28 M32,42 V54 M24,54 H40 M10,54 L54,10",
    "headphones": "M14,40 V28 L22,14 H42 L50,28 V40 M10,36 H20 V52 H10 Z M44,36 H54 V52 H44 Z",
    "puzzle": "M12,22 H26 V14 H38 V22 H52 V52 H12 Z",
    # Tailscale (D-44): three linked nodes, a private network of your own devices.
    "mesh": "M10,12 H22 V24 H10 Z M42,12 H54 V24 H42 Z M26,42 H38 V54 H26 Z M22,18 H42 M18,24 L29,42 M46,24 L35,42",
    "rocket": "M32,8 L42,22 V42 H22 V22 Z M22,34 L12,46 H22 M42,34 L52,46 H42 M28,48 V56 M36,48 V56",
    "eye": "M6,32 L20,18 H44 L58,32 L44,46 H20 Z M32,25 A7,7 0 1 1 31.9,25",
    "touch": "M32,54 V26 M22,26 A10,10 0 1 1 42,26 M14,26 A18,18 0 1 1 50,26",
    "layers": "M32,10 L54,22 L32,34 L10,22 Z M10,32 L32,44 L54,32 M10,42 L32,54 L54,42",
    "grid": "M12,12 H28 V28 H12 Z M36,12 H52 V28 H36 Z M12,36 H28 V52 H12 Z M36,36 H52 V52 H36 Z",
    "brush": "M44,10 L54,20 L30,44 L20,34 Z M20,34 L12,52 L30,44",
    "calendar": "M10,16 H54 V52 H10 Z M10,26 H54 M22,10 V20 M42,10 V20 M20,36 H20.1 M32,36 H32.1 M44,36 H44.1 "
                "M20,44 H20.1 M32,44 H32.1",
    "code": "M24,18 L10,32 L24,46 M40,18 L54,32 L40,46 M36,12 L28,52",
    "gear": "M32,20 A12,12 0 1 1 31.9,20 M32,8 V14 M32,50 V56 M8,32 H14 M50,32 H56 M15,15 L19,19 M45,45 L49,49 "
            "M49,15 L45,19 M15,49 L19,45 M32,29 A3,3 0 1 1 31.9,29",
    "sun": "M32,23 A9,9 0 1 1 31.9,23 M32,8 V15 M32,49 V56 M8,32 H15 M49,32 H56 M15,15 L20,20 M44,44 L49,49 "
           "M49,15 L44,20 M15,49 L20,44",
    "moon": "M40,10 A22,22 0 1 0 54,36 A16,16 0 0 1 40,10 Z",
    "wrench": "M42,10 L36,16 V24 L12,48 V54 H18 L42,30 H50 L56,24 H46 L42,20 Z",
    "share": "M10,28 H18 V36 H10 Z M44,10 H52 V18 H44 Z M44,46 H52 V54 H44 Z M18,30 L44,16 M18,34 L44,48",
    "server": "M10,10 H54 V28 H10 Z M10,36 H54 V54 H10 Z M18,19 H18.1 M18,45 H18.1 M28,19 H46 M28,45 H46",
    "table": "M10,12 H54 V52 H10 Z M10,24 H54 M10,38 H54 M26,12 V52 M40,12 V52",
    "chart": "M10,10 V54 H54 M20,44 V34 M30,44 V24 M40,44 V30 M50,44 V16",
    "slides": "M8,12 H56 M12,12 V42 H52 V12 M32,42 V54 M22,54 H42 M22,32 L30,24 L36,30 L44,20",
    "book": "M12,12 H30 L32,16 L34,12 H52 V50 H34 L32,54 L30,50 H12 Z M32,16 V54",
    "bug": "M22,22 H42 V46 L36,52 H28 L22,46 Z M26,22 V16 L22,10 M38,22 V16 L42,10 M22,30 H10 M22,40 H12 "
           "M42,30 H54 M42,40 H52 M32,28 V46",
    "box": "M32,8 L54,20 V44 L32,56 L10,44 V20 Z M10,20 L32,32 L54,20 M32,32 V56",
    "exe": "M10,12 H54 V52 H10 Z M10,22 H54 M20,31 L28,37 L20,43 M32,44 H44",
    "certificate": "M10,12 H54 V44 H10 Z M18,22 H38 M18,30 H30 M44,34 A6,6 0 1 1 43.9,34",
    "transfer": "M22,12 V44 M12,34 L22,44 L32,34 M42,52 V20 M32,30 L42,20 L52,30",
    "heart": "M32,54 L10,32 V22 L18,12 H26 L32,20 L38,12 H46 L54,22 V32 Z",
    "question": "M22,22 V16 L28,10 H38 L44,16 V24 L32,34 V40 M32,50 H32.1",
    "warning": "M32,8 L58,54 H6 Z M32,24 V40 M32,47 H32.1",
    "error": "M22,8 H42 L56,22 V42 L42,56 H22 L8,42 V22 Z M24,24 L40,40 M40,24 L24,40",
    "check": "M10,34 L24,48 L54,16",
    "pen": "M42,10 L54,22 L24,52 H12 V40 Z M36,16 L48,28",
    "disc": "M32,8 A24,24 0 1 1 31.9,8 M32,26 A6,6 0 1 1 31.9,26",
    "sdcard": "M16,8 H40 L48,16 V56 H16 Z M24,14 V24 M32,14 V24 M40,20 V24",
    "floppy": "M10,10 H46 L54,18 V54 H10 Z M20,10 V24 H40 V10 M18,54 V36 H46 V54",
    "bolt": "M36,8 L16,36 H30 L26,56 L48,26 H34 Z",
    "update": "M50,20 A22,22 0 1 0 54,36 M50,8 V20 H38",
    "gauge": "M10,44 A22,22 0 1 1 54,44 Z M32,44 L44,26",
    "login": "M26,12 H50 V52 H26 M10,32 H36 M28,24 L36,32 L28,40",
    "logout": "M38,12 H14 V52 H38 M28,32 H54 M46,24 L54,32 L46,40",
    "clipboard": "M16,14 H48 V54 H16 Z M24,10 H40 V18 H24 Z M24,30 H40 M24,40 H40",
    "smile": "M32,8 A24,24 0 1 1 31.9,8 M24,26 H24.1 M40,26 H40.1 M22,38 L28,44 H36 L42,38",
    "translate": "M10,14 H34 M22,10 V14 M30,14 L14,34 M16,22 L30,34 M34,54 L44,28 L54,54 M38,46 H50",
    "tv": "M8,12 H56 V44 H8 Z M22,54 H42",
    "displays": "M8,14 H36 V36 H8 Z M28,28 H56 V50 H28 Z",
    "scanner": "M8,30 H56 V46 H8 Z M12,30 L48,14 M16,38 H30",
    "ethernet": "M14,14 H50 V40 H42 V50 H22 V40 H14 Z M24,22 V30 M32,22 V30 M40,22 V30",
    "router": "M8,34 H56 V50 H8 Z M16,42 H16.1 M24,42 H24.1 M44,34 V16 M38,22 L44,16 L50,22",
    "plane": "M32,8 L36,24 L56,36 V42 L36,36 L34,48 L40,54 H24 L30,48 L28,36 L8,42 V36 L28,24 Z",
    "upload": "M32,40 V12 M21,23 L32,12 L43,23 M16,50 H48",
    "person": "M32,10 H32.1 M14,22 H50 M32,22 V38 M32,38 L22,54 M32,38 L42,54",
    "sparkle": "M32,8 L36,28 L56,32 L36,36 L32,56 L28,36 L8,32 L28,28 Z",
    "wallet": "M8,18 H50 V50 H8 Z M50,28 H56 V40 H50 M40,34 H44",
    "flask": "M26,10 H38 M28,10 V26 L14,52 H50 L36,26 V10 M22,40 H42",
    "cap": "M6,26 L32,14 L58,26 L32,38 Z M18,32 V44 L32,50 L46,44 V32 M58,26 V42",
    "briefcase": "M8,22 H56 V50 H8 Z M24,22 V14 H40 V22 M8,34 H56",
    "page": "M16,8 H40 L50,18 V56 H16 Z M40,8 V18 H50",
    "pause": "M22,14 V50 M42,14 V50",
    "stop": "M16,16 H48 V48 H16 Z",
    "pin": "M32,56 L16,30 V20 L24,10 H40 L48,20 V30 Z M32,20 A4,4 0 1 1 31.9,20",
    "thermometer": "M28,10 H36 V38 L42,44 V50 L36,56 H28 L22,50 V44 L28,38 Z M32,22 V46",
    "chat": "M8,10 H44 V36 H22 L12,44 V36 H8 Z M50,22 H56 V48 H52 V56 L42,48 H26 V42",
    "note": "M14,10 H50 V42 L38,54 H14 Z M38,54 V42 H50 M22,22 H42 M22,32 H36",
})


# --- How an icon is shown ----------------------------------------------------

# Signal levels: the whole shape dimmed, with the part that is lit on top.
DIMMED = {"wifi-1": "wifi", "wifi-2": "wifi", "wifi-3": "wifi"}


def bare(glyph, width=5.0):
    """The glyph alone, in the colour scheme's text colour (Plasma rewrites
    the stylesheet below for themes that set FollowsColorScheme)."""
    line = ('<path d="{}" class="ColorScheme-Text" stroke="currentColor" stroke-width="' + f"{width:g}" + '" '
            'fill="none" stroke-linecap="square" stroke-linejoin="miter"{}/>')
    body = ['<style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#E6EDF3;}</style>']
    if glyph in DIMMED:
        body.append(line.format(GLYPHS[DIMMED[glyph]], ' opacity="0.3"'))
    body.append(line.format(GLYPHS[glyph], ""))
    return _svg(64, 64, body)


def page(c, glyph=None, mark=None, code=None):
    """A file: a dossier sheet (one chamfer, the fold, drawn as a rule), the
    glyph of its kind and, below it, its code in mono caps ("PDF", "PY")."""
    sheet = "M13,5 H41 L52,16 V59 H13 Z"
    rule = tile_rule(c)
    body = [f'<path d="{sheet}" fill="{tile_ground(c)}"/>', _stroke(sheet, rule, 1.5),
            _stroke("M41,5 V16 H52", rule, 1.5)]
    if mark:
        body.append(f'<path d="M13,53 H19 V59 H13 Z" fill="{c[mark]}"/>')
    if code:
        if glyph:
            body.append(_glyph_at(glyph, 32.5, 29, 20, c["text-0"], 2.3))
        body.append(_stroke("M19,41.5 H46", rule, 1))
        body.append(code_label(code, 32.5, 53.5, c["text-0"]))
    elif glyph:
        body.append(_glyph_at(glyph, 32.5, 36, 26, c["text-0"], 2.4))
    return _svg(64, 64, body)


_CODE_FONT = None


def code_label(text, cx, baseline, col, cap=8.0, max_w=30.0):
    """`text` in JetBrains Mono Bold (outlines in code-glyphs.json), centred
    on cx with its baseline at `baseline`."""
    global _CODE_FONT
    if _CODE_FONT is None:
        _CODE_FONT = json.loads((pathlib.Path(__file__).parent / "code-glyphs.json").read_text())
    f = _CODE_FONT
    k = cap / f["cap"]
    track = 0.06 * f["upm"]
    width = (len(text) * f["advance"] + (len(text) - 1) * track) * k
    if width > max_w:
        k *= max_w / width
        width = max_w
    x0 = cx - width / 2
    parts = []
    for i, ch in enumerate(text):
        d = f["glyphs"].get(ch)
        if d:
            x = x0 + i * (f["advance"] + track) * k
            parts.append(f'<path d="{d}" transform="translate({x:.2f},{baseline:g}) scale({k:.5f},{-k:.5f})"/>')
    return f'<g fill="{col}">' + "".join(parts) + "</g>"


# Codes for file types whose subtype is not a good code by itself.
CODES = {
    "x-python": "PY", "x-python3": "PY", "javascript": "JS", "x-javascript": "JS", "typescript": "TS",
    "x-csrc": "C", "x-chdr": "H", "x-c++src": "CPP", "x-c++hdr": "HPP", "x-csharp": "CS", "x-java": "JAVA",
    "x-shellscript": "SH", "x-rust": "RS", "x-go": "GO", "x-ruby": "RB", "x-perl": "PL", "x-php": "PHP",
    "x-lua": "LUA", "x-kotlin": "KT", "x-swift": "SWFT", "x-qml": "QML", "x-cmake": "CMK", "x-makefile": "MAKE",
    "x-patch": "DIFF", "x-diff": "DIFF", "markdown": "MD", "x-markdown": "MD", "plain": "TXT", "html": "HTML",
    "css": "CSS", "xml": "XML", "json": "JSON", "x-yaml": "YAML", "yaml": "YAML", "x-toml": "TOML", "csv": "CSV",
    "x-tex": "TEX", "x-sql": "SQL", "x-log": "LOG", "x-desktop": "DESK", "rtf": "RTF",
    "msword": "DOC", "vnd.openxmlformats-officedocument.wordprocessingml.document": "DOCX",
    "vnd.ms-excel": "XLS", "vnd.openxmlformats-officedocument.spreadsheetml.sheet": "XLSX",
    "vnd.ms-powerpoint": "PPT", "vnd.openxmlformats-officedocument.presentationml.presentation": "PPTX",
    "vnd.oasis.opendocument.text": "ODT", "vnd.oasis.opendocument.spreadsheet": "ODS",
    "vnd.oasis.opendocument.presentation": "ODP", "vnd.oasis.opendocument.graphics": "ODG",
    "x-7z-compressed": "7Z", "x-rar": "RAR", "vnd.rar": "RAR", "x-tar": "TAR", "x-compressed-tar": "TGZ",
    "gzip": "GZ", "x-gzip": "GZ", "x-bzip": "BZ2", "x-xz": "XZ", "x-xz-compressed-tar": "TXZ", "zstd": "ZST",
    "x-zstd-compressed-tar": "TZST", "x-iso9660-image": "ISO", "x-cd-image": "ISO", "x-raw-disk-image": "IMG",
    "x-executable": "EXE", "x-ms-dos-executable": "EXE", "x-msdownload": "EXE", "x-msi": "MSI",
    "x-sharedlib": "SO", "x-object": "O", "x-appimage": "APP", "vnd.flatpak.ref": "FLAT", "x-deb": "DEB",
    "x-rpm": "RPM", "vnd.android.package-archive": "APK", "x-bittorrent": "TOR", "epub+zip": "EPUB",
    "postscript": "PS", "x-matroska": "MKV", "x-msvideo": "AVI", "quicktime": "MOV", "x-flac": "FLAC",
    "mpeg": "MPG", "x-wav": "WAV", "vnd.wave": "WAV", "x-vorbis+ogg": "OGG", "ogg": "OGG", "svg+xml": "SVG",
    "audio-mpeg": "MP3", "video-mpeg": "MPG", "audio-mp4": "M4A", "audio-x-m4a": "M4A",
    "vnd.adobe.photoshop": "PSD", "x-xcf": "XCF", "x-krita": "KRA", "x-blender": "BLND", "x-font-ttf": "TTF",
    "x-font-otf": "OTF", "pgp-keys": "KEY", "pgp-signature": "SIG", "pgp-encrypted": "PGP", "x-x509-ca-cert": "CERT",
    "pkcs12": "P12", "x-pem-file": "PEM", "calendar": "ICS", "vcard": "VCF", "x-vcard": "VCF", "rss+xml": "RSS",
    "atom+xml": "ATOM", "x-sqlite3": "SQL", "vnd.sqlite3": "SQL", "x-trash": None, "x-zerosize": None,
}
_GENERIC = {"x-generic", "x-template", "generic", "x-script", "x-source", "x-plain", "unknown", "none",
            "x-mswinurl", "octet-stream", "x-symbolic", "x-ms-shortcut"}


def code_for(name):
    """The code shown on a file type's icon, or None to show no code."""
    base = re.sub(r"-(symbolic|rtl)$", "", name)
    major, _, sub = base.partition("-")
    if not sub or major in ("inode", "x"):
        return None
    if base in CODES:
        return CODES[base]
    if sub in CODES:
        return CODES[sub]
    if sub in _GENERIC or sub.endswith("-template"):
        return None
    word = re.sub(r"^(x-|vnd\.|ms-)+", "", sub)
    word = re.split(r"[.+_-]", word)[-1] if len(word) > 5 else word
    word = re.sub(r"[^a-z0-9]", "", word)
    return word.upper()[:4] or None


def battery(level, charging=False):
    """The panel's battery: the outline, filled to the level, a bolt when charging."""
    w = round(38 * level / 100)
    body = ['<style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#E6EDF3;}</style>',
            f'<path d="{GLYPHS["battery"]}" class="ColorScheme-Text" stroke="currentColor" stroke-width="5" '
            'fill="none" stroke-linecap="square" stroke-linejoin="miter"/>']
    if w:
        body.append(f'<path d="M10,22 H{10 + w} V42 H10 Z" class="ColorScheme-Text" fill="currentColor"'
                    f'{" fill-opacity=\"0.55\"" if charging else ""}/>')
    if charging:
        body.append('<path d="M31,8 L17,34 H27 L24,56 L41,28 H31 Z" class="ColorScheme-Text" fill="currentColor" '
                    'stroke="#07080B" stroke-width="2.5"/>')
    return _svg(64, 64, body)


# --- Which glyph a name gets ---------------------------------------------------
# Per context: (pattern, glyph), first match wins; the last entry of each list
# catches the rest. Patterns are searched anywhere in the name.

RULES = {
    "preferences": [
        (r"bluetooth", "bluetooth"), (r"firewall", "firewall"), (r"vpn|security|sudo|crypt|kerberos|smart-status", "shield"),
        (r"password|wallet|kwallet", "key"), (r"users?$|user-|login|ldap|nis\b|face-smile|users-", "user"),
        (r"color|colour", "swatches"), (r"cursor", "cursor"), (r"font", "font"), (r"icons?$", "grid"), (r"emoticons|emoji", "smile"),
        (r"shortcut|keyboard|kaccess", "keyboard"), (r"mouse", "mouse"), (r"touchpad", "touchpad"),
        (r"touch|gestures|tablet", "touch"), (r"gaming|joystick", "games"),
        (r"randr|display-color", "displays"), (r"display|monitor|screen", "desktop"),
        (r"sound|multimedia|audio|mediacontrol|podcast", "speaker"), (r"notification", "bell"),
        (r"wakeonlan|power|energy|thunderbolt", "bolt"), (r"performance|speed", "gauge"),
        (r"time|ntp|schedule", "clock"), (r"locale|language|spell", "translate"),
        (r"accessibility", "person"), (r"activities|virtual|navigation|pager", "grid"),
        (r"effect|animation|launch-feedback|splash", "sparkle"),
        (r"theme|plasma|wallpaper|style|gtk|appearance", "brush"), (r"windows|tabbox|kwin|window", "window"),
        (r"filetype|default-applications|menu-edit", "note"), (r"search|baloo|krunner|filter", "search"),
        (r"printer|cups", "printer"), (r"disks?$|drive|removable|device-notifier|storage", "disk"),
        (r"share|sharing|samba", "share"), (r"server|services|kded|session|startup|boot", "server"),
        (r"proxy|network|dsl|ethernet|iscsi|connection|internet|web|online|remote|dns|dhcp|ftp|mail", "network"),
        (r"plugin|other|addon", "puzzle"), (r"feedback", "heart"), (r"linux|system$|desktop$|preferences$", "gear"),
        (r"update|installation|software", "update"), (r"", "sliders"),
    ],
    "categories": [
        (r"development", "code"), (r"education-language", "translate"), (r"education|mathematics", "cap"),
        (r"science", "flask"), (r"engineering", "chip"), (r"games", "games"), (r"graphics", "brush"),
        (r"internet|network", "browser"), (r"multimedia", "play"), (r"office", "briefcase"),
        (r"system", "gear"), (r"utilities|accessories", "wrench"), (r"", "grid"),
    ],
    "devices": [
        (r"headphones|headset", "headphones"), (r"microphone", "mic"), (r"audio|speakers|radio", "speaker"),
        (r"sim|flash|sd-mmc|memory-stick|smart-media", "sdcard"), (r"floppy", "floppy"),
        (r"optical|write-cd|write-dvd", "disc"), (r"usb|pendrive|removable", "usb"),
        (r"drive|multidisk|partition", "disk"), (r"battery-ups|^battery", "battery"),
        (r"camera-video", "camcorder"), (r"camera", "camera"), (r"laptop", "laptop"),
        (r"cpu|card$|uav", "chip"), (r"^memory", "memory"), (r"cups|printer", "printer"), (r"scanner", "scanner"),
        (r"gamepad|gaming|dialpad|tvremote", "games"), (r"keyboard|caps|enter|spacebar", "keyboard"),
        (r"mouse", "mouse"), (r"touchpad", "touchpad"), (r"touchscreen|input-tablet", "touch"),
        (r"multimedia-player|phone|smartphone", "phone"), (r"^tablet", "tablet"),
        (r"bluetooth", "bluetooth"), (r"vpn", "shield"), (r"modem|rj11|hotspot", "router"),
        (r"wireless-disconnected", "wifi-off"), (r"wireless-connected-00", "wifi-1"), (r"wireless-connected-25", "wifi-2"),
        (r"wireless-connected-50|wireless-connected-75", "wifi-3"), (r"wireless", "wifi"),
        (r"wired|rj45|network", "ethernet"), (r"brightness", "sun"), (r"tv|television", "tv"),
        (r"monitor|display|computer", "desktop"), (r"", "chip"),
    ],
    "mimetypes": [
        (r"^image|x-xcf|x-krita|photoshop|x-raw|-svg|x-cdr|x-wmf|illustrator|x-mng", "pictures"),
        (r"^audio|x-mplayer|-ogg$|x-cue|x-flac|podcast|midi", "music"), (r"^video|x-matroska|x-mpeg|shockwave|-srt|subrip|x-sami|-vtt|microdvd|mpsub", "videos"),
        (r"font|x-pfm|x-afm|x-ttf|opentype", "font"),
        (r"zip|compress|-tar|x-rar|x-7z|archive|x-lz|x-xz|bzip|gzip|x-arc$|x-ace|x-cpio|x-lha|zstd|x-ar$|stuffit|cabinet|x-tzo|tarz", "archive"),
        (r"rpm|x-deb|package|appimage|flatpak|xpinstall|x-pak|apk|msi$|vnd\.snap", "box"),
        (r"pgp|x509|pkcs|certificate|x-pem|keys?$|signature|encrypted", "certificate"),
        (r"spreadsheet|excel|x-gnumeric|quattropro|csv|x-kspread|x-applix-spreadsheet|sqlite|x-kexi|database|x-mdb|x-dbf", "table"),
        (r"presentation|powerpoint|x-kpresenter|impress", "slides"),
        (r"chart|x-rdata|x-root|x-mathematica|x-kmplot|x-labplot", "chart"),
        (r"html|xhtml|x-mswinurl|x-desktop|uri|-url", "browser"), (r"calendar|ics$", "calendar"),
        (r"message|rfc822|mbox|x-gnu-rmail|news", "mail"),
        (r"iso|disk-image|x-cd-image|x-raw-disk|qemu|vdi|vmdk|x-wim|x-gamecube|-rom$|x-n64|x-nes|nintendo", "disc"),
        (r"torrent|x-nzb|partial-download|metalink", "transfer"),
        (r"executable|x-ms-dos|msdownload|x-sharedlib|x-object|x-core|bytecode|x-mono|x-elf|octet-stream|x-ms-shortcut", "exe"),
        (r"x-trash|x-zerosize|^unknown$|^none$", None),
        (r"script|x-python|x-perl|x-php|x-ruby|javascript|json|xml|yaml|x-java|x-c|x-h|src|hdr|x-qml|css|x-go|rust|x-lua|"
         r"haskell|kotlin|x-nim|pascal|fortran|x-tex|makefile|cmake|x-patch|diff|dockerfile|x-sql|x-awk|x-m4|csharp|"
         r"x-r$|x-scala|x-tcl|x-vala|x-vhdl|verilog|x-ldif|x-dtd|sgml|x-objc|typescript|x-glade|x-designer|x-kdevelop|"
         r"x-plasma|x-theme|x-hex|x-shell", "code"),
        (r"pdf|postscript|x-dvi|epub|x-mobi|x-fictionbook|djvu|x-bzdvi|x-gzdvi|comic", "book"),
        (r"", "text"),
    ],
    "status": [
        (r"dialog-information|data-information|state-information", "info"), (r"dialog-warning|data-warning|state-warning|security-medium", "warning"),
        (r"dialog-error|data-error|state-error|security-low", "error"), (r"dialog-question|data-question", "question"),
        (r"dialog-password", "key"), (r"dialog-positive|data-success|state-ok|task-complete|security-high", "check"),
        (r"volume-muted|audio-off", "speaker-mute"), (r"volume-low", "speaker-low"), (r"volume-medium|audio-ready", "speaker-low"),
        (r"volume-high|audio-on|audio-volume", "speaker"),
        (r"mic-off|microphone-sensitivity-muted", "mic-off"), (r"mic-|microphone", "mic"),
        (r"flightmode-on", "plane"), (r"flightmode-off", "plane"),
        (r"bluetooth-activated|bluetooth-online|bluetooth-active", "bluetooth"), (r"bluetooth", "bluetooth-off"),
        (r"wireless-(connected|signal)-(00|none)", "wifi-1"), (r"wireless-(connected-(20|25)|signal-weak)", "wifi-2"),
        (r"wireless-(connected-(40|50|60)|signal-ok)", "wifi-3"), (r"wireless-(connected-(75|80)|signal-good)", "wifi-3"),
        (r"wireless-(disconnected|off)|nm-no-connection|network-offline|network-unavailable|network-disconnect", "wifi-off"),
        (r"wireless|nm-signal", "wifi"), (r"network-vpn", "shield"), (r"network-wired|nm-device-wired|network-limited", "ethernet"),
        (r"notification.*(disabled|inactive|off)", "bell-off"), (r"notification", "bell"),
        (r"media-playback-paused", "pause"), (r"media-playback-playing", "play"), (r"media-playback-stopped", "stop"),
        (r"update-|system-software-update|kpackagekit", "update"), (r"firewall-applet", "firewall"),
        (r"lock-screen|object-locked", "lock"), (r"camera", "camera"), (r"keyboard-layout", "keyboard"),
        (r"cloudstatus", "cloud"), (r"image-missing", "pictures"), (r"appointment|task-reminder|task-recurring", "calendar"),
        (r"kdeconnect", "phone"), (r"suspend-inhibited|suspend-uninhibited", "moon"),
        # The rest of the panel's tray (2026-12-04: no stock icon left).
        (r"device-notifier", "usb"), (r"klipper", "clipboard"), (r"redshift-status-on", "moon"),
        (r"redshift-status-off", "sun"), (r"avatar-default", "user"), (r"temperature", "thermometer"),
        (r"touchpad", "touchpad"), (r"^uninstall", "trash"), (r"^install", "install"), (r"kalarm", "bell-off"),
        (r"apport", "bug"), (r"flameshot", "capture"), (r"transmission", "download"), (r"zeal", "book"),
        (r"pidgin|quassel", "chat"), (r"dropbox", "cloud"), (r"fcitx-kbd", "keyboard"),
        (r"fcitx-emoji|ime-emoji", "smile"),
    ],
}

# Applications and the names the desktop asks for outside its own context
# (probe, 2026-12-01). glyph -> names; "*" after a glyph marks the red tick.
APP_ICONS = {
    "sparkle*": ["org.photon.Welcome", "photon-welcome"],
    "sliders*": ["org.photon.ControlCenter", "photon-control-center"],
    "update*": ["org.photon.Update", "photon-update"],
    "moon*": ["org.photon.Idle", "photon-idle"],
    "sliders": ["systemsettings", "org.kde.systemsettings", "preferences-system", "kcontrol"],
    "gear": ["preferences-other", "configure", "plasma", "plasmashell", "kde", "kwin", "applications-system"],
    "swatches": ["kcolorchooser", "org.kde.kcolorchooser"], "font": ["kfontview", "org.kde.kfontview"],
    "clipboard": ["klipper", "org.kde.klipper"], "pen": ["kmenuedit", "org.kde.kmenuedit"],
    "phone": ["kdeconnect", "org.kde.kdeconnect", "smartphone"], "wallet": ["kwalletmanager", "kwalletmanager5", "org.kde.kwalletmanager5"],
    "shield": ["plasmavault", "kup", "preferences-security"], "displays": ["krfb", "org.kde.krfb", "krdc", "org.kde.krdc"],
    "disk": ["partitionmanager", "org.kde.partitionmanager", "filelight", "org.kde.filelight", "baloo"],
    "bug": ["tools-report-bug", "drkonqi", "org.kde.drkonqi"], "heart": ["help-donate"], "book": ["help-contents", "help-browser", "khelpcenter", "org.kde.khelpcenter"],
    "info": ["help-about", "hwinfo", "ktip", "kinfocenter", "org.kde.kinfocenter", "dialog-information"],
    "exe": ["system-run", "application-x-executable"], "logout": ["system-log-out"], "lock": ["system-lock-screen"],
    "user": ["system-user-prompt", "system-users", "user-identity"], "power": ["system-shutdown"], "update": ["system-reboot"], "moon": ["system-suspend", "system-suspend-hibernate"],
    "share": ["document-share", "knetattach"], "server": ["network-server"], "calendar": ["office-calendar", "korganizer", "org.kde.korganizer"],
    "clock": ["chronometer", "kclock", "org.kde.kclock", "ktimer", "preferences-system-time"],
    "printer": ["printer", "print-manager", "document-print"], "pictures": ["lighttable", "applications-graphics"],
    "mail": ["kmail", "org.kde.kmail2", "internet-mail", "mail-client"], "grid": ["applications-all", "applications-other", "view-grid"],
    "gauge": ["speedometer", "preferences-system-performance"], "chart": ["office-chart-line"],
    "sun": ["redshift-status-on", "redshift", "preferences-desktop-display-nightcolor"],
    "keyboard": ["input-keyboard-virtual", "input-keyboard"], "check": ["tools-check-spelling"], "question": ["unknown"],
    "folder": ["org.kde.plasma.folder"], "cast": ["org.photon.AirPlay"], "mesh": ["photon-tailscale", "tailscale"], "games": ["org.photon.GameMode"],
    "install": ["org.photon.Installer"], "window": ["org.photon.WinApps"],
    # Photon Launcher's own controls (launcher/org.photon.launcher).
    "pin": ["photon-launcher-pinned"], "search": ["photon-launcher-search"], "home": ["photon-launcher-home"],
}
APP_ICONS["clock"].append("photon-launcher-recent")
APP_ICONS["grid"].append("photon-launcher-all")
APP_ICONS["games"].append("photon-launcher-gamemode")
BATTERY_ALIASES = {"battery-empty": 0, "battery-caution": 10, "battery-low": 20, "battery-good": 60,
                   "battery-full": 100, "battery-missing": 0, "battery": 100}


def glyph_for(context, name):
    base = re.sub(r"-(symbolic|rtl)$", "", re.sub(r"-symbolic-rtl$", "", name))
    for pattern, glyph in RULES[context]:
        if re.search(pattern, base):
            return glyph
    return None


def breeze_names():
    """{context: [names]} of the Breeze icons this theme stands in for."""
    out = {}
    for line in (pathlib.Path(__file__).parent / "breeze-names.txt").read_text().splitlines():
        ctx, _, names = line.partition(": ")
        out[ctx] = names.split()
    return out


def icons(c):
    """{(context, name): (large svg, small svg)} for everything beyond folders."""
    out = {}
    names = breeze_names()

    def tile(glyph, mark=None):
        return icon_app(c, glyph, mark), bare(glyph)

    for ctx in ("preferences", "categories"):
        for name in names[ctx]:
            out[ctx, name] = tile(glyph_for(ctx, name))
    for name in names["devices"]:
        g = glyph_for("devices", name)
        out["devices", name] = (bare(g, 3.4), bare(g))
    for name in names["mimetypes"]:
        g = glyph_for("mimetypes", name)
        out["mimetypes", name] = (page(c, g, code=code_for(name)), bare(g or "page"))
    for name in names["status"]:
        g = glyph_for("status", name)
        if g is None:
            # No status rule: the action drawing of the same idea (2026-12-04,
            # no stock icon left), else Breeze's own one-colour glyph.
            import dossier_actions
            ag, am = dossier_actions.glyph_for(name)
            if ag and not re.match(r"battery-", name):
                svg = dossier_actions.action_svg(ag, am)
                out["status", name] = (svg, svg)
            continue
        big = name.startswith(("dialog-", "data-", "state-", "security-"))
        mark = "magenta" if g == "error" else None
        out["status", name] = (icon_app(c, g, mark) if big else bare(g, 3.4), bare(g))
    # The panel's battery, every level Plasma asks for.
    for name in names["status"]:
        m = re.match(r"battery-(\d{3})(-charging)?", name)
        base = re.sub(r"-(charging|symbolic)$", "", re.sub(r"-symbolic$", "", name))
        if m:
            out["status", name] = (battery(int(m.group(1)), bool(m.group(2))),) * 2
        elif base in BATTERY_ALIASES and not name.startswith("battery-profile") and name != "battery-ups":
            out["status", name] = (battery(BATTERY_ALIASES[base], "charging" in name),) * 2
    for mark in brand_marks().values():
        pair = brand(c, mark)
        for name in mark["names"]:
            out["apps", name] = pair
    for key, group in APP_ICONS.items():
        glyph, mark = key.rstrip("*"), ("magenta" if key.endswith("*") else None)
        for name in group:
            out["apps", name] = tile(glyph, mark)
    return out


def hicolor(c):
    """Photon's own applications for any other icon theme: {name: svg}."""
    return {name: icon_app(c, key.rstrip("*"), "magenta" if key.endswith("*") else None)
            for key, group in APP_ICONS.items() for name in group if name.startswith("org.photon.")}


# --- Outside apps in their own colours ------------------------------------------
# Roben, 2026-12-02: "add icons for as many common apps as possible, but
# maintain their color and identity for easy recognition". Each app's own mark
# (brand-icons.json, from Simple Icons via make-brand-icons.py) in its brand
# colour on the Nightgrid tile. A colour too dark to read on the tile is
# lightened until it reads; black marks are drawn white.

def _luma(h):
    r, g, b = (int(h.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
    lin = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in (r, g, b)]
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


def readable(color, ground, text):
    """`color`, lightened towards `text` until it has 3:1 contrast on `ground`."""
    def contrast(a, b):
        la, lb = sorted((_luma(a), _luma(b)), reverse=True)
        return (la + 0.05) / (lb + 0.05)
    if _luma(color) < 0.012:          # black marks (Steam, JetBrains, Notion...)
        return text
    out, t = color, 0.0
    while contrast(out, ground) < 3.0 and t < 1.0:
        t += 0.05
        out = _blend(color, "#FFFFFF", t)
    return out


def brand_marks():
    path = pathlib.Path(__file__).parent / "brand-icons.json"
    return json.loads(path.read_text())["icons"] if path.exists() else {}


def brand(c, mark):
    """(plate, small): the mark in its colour on the dossier plate; bare below 25 px."""
    ground = tile_ground(c)
    col = readable(mark["hex"], ground, c["text-0"])
    shape = f'<path d="{mark["path"]}" fill="{col}" transform="translate({{x}},{{y}}) scale({{k}})"/>'
    big = _svg(64, 64, plate(c) + [shape.format(x=17, y=17, k=1.25)])
    small = _svg(64, 64, [shape.format(x=5, y=5, k=54 / 24)])
    return big, small
