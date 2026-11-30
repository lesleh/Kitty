#!/usr/bin/env python3
"""Renders every sprite in Kitty/CatArt.swift to a PNG contact sheet, so art edits can be checked
without building the app. Uses the colours from Kitty/Sprite.swift.

Usage: python3 tools/preview_sprites.py [output.png] [scale]
"""
import re
import struct
import sys
import textwrap
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BACKGROUNDS = [(206, 222, 236), (40, 44, 52)]  # light and dark desktops
GAP = 2  # sprite pixels between sprites


def palette():
    source = (ROOT / "Kitty" / "Sprite.swift").read_text()
    colours = {}
    for char, r, g, b in re.findall(r'"(.)": rgb\((\d+), (\d+), (\d+)\)', source):
        colours[char] = (int(r), int(g), int(b), 255)
    for char in re.findall(r'"(.)": \.white', source):
        colours[char] = (255, 255, 255, 255)
    for char, alpha in re.findall(r'"(.)": Color\.black\.opacity\(([\d.]+)\)', source):
        colours[char] = (0, 0, 0, round(float(alpha) * 255))
    return colours


def sprites():
    source = (ROOT / "Kitty" / "CatArt.swift").read_text()
    found = re.findall(r'static let (\w+) = Sprite\(\s*"""\n(.*?)\n\s*"""\)', source, re.S)
    return [(name, textwrap.dedent(body).split("\n")) for name, body in found]


def write_png(path, pixels):
    height, width = len(pixels), len(pixels[0])
    raw = b"".join(b"\x00" + bytes(v for px in row for v in px) for row in pixels)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    Path(path).write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    )


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "sprites.png"
    scale = int(sys.argv[2]) if len(sys.argv) > 2 else 6
    colours = palette()
    art = sprites()
    cell = max(max(len(rows[0]) for _, rows in art), max(len(rows) for _, rows in art))
    width = len(art) * (cell + GAP) * scale
    band = cell * scale
    pixels = []
    for bg in BACKGROUNDS:
        rows = [[bg] * width for _ in range(band)]
        for index, (_, sprite) in enumerate(art):
            left = index * (cell + GAP) * scale
            for y, line in enumerate(sprite):
                for x, char in enumerate(line):
                    colour = colours.get(char)
                    if not colour:
                        continue
                    alpha = colour[3] / 255
                    blended = tuple(round(bg[i] * (1 - alpha) + colour[i] * alpha) for i in range(3))
                    for dy in range(scale):
                        for dx in range(scale):
                            rows[y * scale + dy][left + x * scale + dx] = blended
        pixels.extend(rows)
    write_png(out, pixels)
    print(f"Wrote {out}: " + ", ".join(name for name, _ in art))


if __name__ == "__main__":
    main()
