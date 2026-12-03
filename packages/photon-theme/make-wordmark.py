#!/usr/bin/env python3
"""Render the wordmark for the boot splash (run by hand, needs Pillow).

    ./make-wordmark.py            # rewrites wordmark.bin

The package build has no font renderer, so the letters are drawn here once
and committed as a coverage mask; generate.py colours it per theme. Format:
"PHWM", width, height, split (uint16 big endian each), then the zlib-packed
8-bit coverage, row by row. Columns left of `split` are the "//" lead.
Rerun only when the name or the font changes.
"""
import pathlib
import struct
import zlib

from PIL import Image, ImageDraw, ImageFont

HERE = pathlib.Path(__file__).resolve().parent
SIZE, TRACK, GAP = 60, 12, 20          # twice the splash's 30 px, for 4K screens
font = ImageFont.truetype(str(HERE / "Rajdhani-SemiBold.ttf"), SIZE)


def run(text, track):
    width = sum(font.getlength(ch) + track for ch in text) - track
    return int(round(width))


lead, name = "//", "PHOTON ORCHESTRATOR"
ascent, descent = font.getmetrics()
split = run(lead, 0) + GAP // 2
width, height = run(lead, 0) + GAP + run(name, TRACK), ascent + descent
img = Image.new("L", (width, height), 0)
draw = ImageDraw.Draw(img)
draw.text((0, 0), lead, font=font, fill=255)
x = run(lead, 0) + GAP
for ch in name:
    draw.text((x, 0), ch, font=font, fill=255)
    x += font.getlength(ch) + TRACK
box = img.getbbox()
img = img.crop((0, box[1], width, box[3]))
(HERE / "wordmark.bin").write_bytes(
    b"PHWM" + struct.pack(">HHH", img.width, img.height, split) + zlib.compress(img.tobytes(), 9))
print(f"wordmark.bin: {img.width}x{img.height}, lead ends at {split}")
