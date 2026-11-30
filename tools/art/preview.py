#!/usr/bin/env python3
"""Renders every sprite in Kitty/Pets/Cat/CatArt.swift to a PNG contact sheet, on a light and a dark
background, so the art can be checked without building the app.

Usage: python3 tools/art/preview.py [output.png] [scale]
"""
import re
import sys
import textwrap
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pixels import ROOT, sheet, write_png  # noqa: E402

BACKGROUNDS = [(206, 222, 236), (40, 44, 52)]  # light and dark desktops


def sprites():
    source = (ROOT / "Kitty" / "Pets" / "Cat" / "CatArt.swift").read_text()
    found = re.findall(r'static let (\w+) = Sprite\(\s*"""\n(.*?)\n\s*"""\)', source, re.S)
    return [(name, [list(row) for row in textwrap.dedent(body).split("\n")]) for name, body in found]


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "sprites.png"
    scale = int(sys.argv[2]) if len(sys.argv) > 2 else 6
    art = sprites()
    frames = [frame for _, frame in art]
    pixels = []
    for background in BACKGROUNDS:
        pixels += sheet(frames, scale=scale, gap=2, background=background)
    write_png(out, pixels)
    print(f"Wrote {out}: " + ", ".join(name for name, _ in art))


if __name__ == "__main__":
    main()
