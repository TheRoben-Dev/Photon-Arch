#!/usr/bin/env python3
"""Extract the design tokens from a Nightgrid checkout into tokens.json.

    ./extract-tokens.py <path to Nightgrid repo> [<nightgrid commit or tag>]

Reads ui/src/lib/theme/themes.ts (colours of the built-in themes) and
ui/src/styles/tokens.css (fonts and geometry). The Nightgrid repo is only
read. Run this when Nightgrid's palette changes, then ./generate.py.
"""
import json
import pathlib
import re
import subprocess
import sys

repo = pathlib.Path(sys.argv[1])
ts = (repo / "ui/src/lib/theme/themes.ts").read_text()
css = (repo / "ui/src/styles/tokens.css").read_text()

themes = {}
for m in re.finditer(r'^  (\w+): \{\n    id: "(\w+)",\n    label: "([^"]+)",.*?tokens: \{(.*?)\n    \},', ts, re.S | re.M):
    name, ident, label, body = m.groups()
    if ident == "custom":
        continue
    colors = {k: v.upper() for k, v in re.findall(r'"?([\w-]+)"?: "(#[0-9A-Fa-f]{6})"', body)}
    themes[ident] = {"label": label, "colors": colors}
if "nightgrid" not in themes or len(themes["nightgrid"]["colors"]) < 13:
    sys.exit("could not find the nightgrid theme in themes.ts; has the file changed shape?")


def var(name):
    m = re.search(r"--%s:\s*([^;]+);" % re.escape(name), css)
    if not m:
        sys.exit("tokens.css has no --%s" % name)
    return m.group(1).strip()


def px(name):
    return int(var(name).removesuffix("px"))


def first_font(name):
    return var(name).split(",")[0].strip().strip('"')


try:
    ref = sys.argv[2] if len(sys.argv) > 2 else subprocess.check_output(
        ["git", "-C", str(repo), "describe", "--tags", "--always"], text=True).strip()
except Exception:
    ref = "unknown"

out = {
    "source": {"repo": "TheRoben-Dev/Nightgrid", "ref": ref,
               "files": ["ui/src/lib/theme/themes.ts", "ui/src/styles/tokens.css"]},
    "default": "nightgrid",
    "on-accent": var("on-accent").upper(),
    "fonts": {"mono": first_font("font-mono"), "display": first_font("font-display")},
    "geometry": {"chamfer": px("chamfer"), "chamfer-sm": px("chamfer-sm")},
    "themes": themes,
}
path = pathlib.Path(__file__).with_name("tokens.json")
path.write_text(json.dumps(out, indent=2) + "\n")
print("wrote", path, "from", ref)
