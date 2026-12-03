#!/usr/bin/env python3
"""Check that a screenshot of the desktop uses the Nightgrid palette.

    ci/check-theme.py <screenshot.ppm> <tokens.json>

The screenshot is a QEMU screendump (binary PPM). Counts the pixels that are
within a small distance of each token of the default theme, and the pixels
that are as dark as Nightgrid's surfaces (the wallpaper adds a soft cyan and
magenta glow to bg-0, so those are not exact token colours). Fails when the
dark surfaces cover less than MIN_SURFACE of the screen. A stock Breeze
desktop scores close to zero: its wallpaper and panels are much brighter.
"""
import json
import sys

MIN_SURFACE = 0.55
TOLERANCE = 5        # per channel; wallpaper scaling blends neighbouring pixels a little
DARK = 88            # a surface pixel has no channel above this (bg-0 plus the strongest glow is about 70)


def read_ppm(path):
    data = open(path, "rb").read()
    fields, pos = [], 0
    while len(fields) < 4:
        while data[pos:pos + 1].isspace():
            pos += 1
        if data[pos:pos + 1] == b"#":
            pos = data.index(b"\n", pos) + 1
            continue
        end = pos
        while not data[end:end + 1].isspace():
            end += 1
        fields.append(data[pos:end])
        pos = end
    if fields[0] != b"P6" or fields[3] != b"255":
        sys.exit(f"{path}: not an 8-bit binary PPM")
    return int(fields[1]), int(fields[2]), data[pos + 1:]


def main():
    width, height, px = read_ppm(sys.argv[1])
    tokens = json.load(open(sys.argv[2]))
    colors = tokens["themes"][tokens["default"]]["colors"]
    palette = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in colors.items()}
    counts = dict.fromkeys(palette, 0)
    # Every 3rd pixel of every 3rd row is plenty and keeps this fast.
    total = dark = 0
    for y in range(0, height, 3):
        row = px[y * width * 3:(y + 1) * width * 3]
        for x in range(0, width * 3, 9):
            r, g, b = row[x], row[x + 1], row[x + 2]
            total += 1
            if r <= DARK and g <= DARK and b <= DARK:
                dark += 1
            for name, (pr, pg, pb) in palette.items():
                if abs(r - pr) <= TOLERANCE and abs(g - pg) <= TOLERANCE and abs(b - pb) <= TOLERANCE:
                    counts[name] += 1
                    break
    share = {k: v / total for k, v in counts.items()}
    surface = dark / total
    print(f"{width}x{height} surface={surface:.1%} " + " ".join(f"{k}={v:.2%}" for k, v in share.items() if v))
    if surface < MIN_SURFACE:
        print(f"FAIL: Nightgrid surfaces cover {surface:.1%} of the screen, expected at least {MIN_SURFACE:.0%}")
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
