#!/usr/bin/env python3
"""Draws the headphones and music notes for the waves video.

    python3 tools/video/stages/waves.py <out-dir>

Writes to out-dir:

- headphones.png: a person's headphones, 32 by 34 pixels, laid over the sitting cat's 32-pixel frame with 2 rows
  above it. The cups sit on the cat's cheeks, where a person's ears would be, and the band arches clear over the
  cat's own ears.
- note-0.png to note-3.png: a single and a joined pair of music notes, in cream and in orange.

They are only for the video, so they stay out of the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat.palette import COLOURS  # noqa: E402
from pixels import blank, png_bytes, to_rgba  # noqa: E402

PALETTE = {
    **COLOURS,
    "b": (78, 80, 96, 255),  # band
    "c": (58, 170, 168, 255),  # cup
    "h": (150, 226, 214, 255),  # cup shine
    "d": (32, 112, 120, 255),  # cup shade
    "n": (255, 246, 230, 255),  # cream note
    "o": (255, 140, 40, 255),  # orange note
}


def outline(g):
    """Rings every filled pixel with the outline colour, on the clear pixels next to it."""
    h, w = len(g), len(g[0])
    ring = [
        (x, y)
        for y in range(h)
        for x in range(w)
        if g[y][x] == "."
        and any(0 <= x + dx < w and 0 <= y + dy < h and g[y + dy][x + dx] not in ".X" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    ]
    for x, y in ring:
        g[y][x] = "X"
    return g


def headphones():
    g = blank(32, 34)
    # A thin band arching clear of the ears, whose tips are on row 5, and down each side to the cups.
    for x in range(8, 24):
        g[1][x] = "b"
    for x, y in ((7, 2), (6, 3)):
        g[y][x] = "b"
        g[y][31 - x] = "b"
    for y in range(4, 12):
        g[y][5] = "b"
        g[y][26] = "b"
    # Small cups on the cheeks at eye height, the face nearest the head in shade, a shine on the outside.
    for left in (4, 24):
        for y in range(12, 19):
            for x in range(left, left + 4):
                if y in (12, 18) and x in (left, left + 3):
                    continue
                g[y][x] = "c"
        inner = left + 3 if left == 4 else left
        outer = left if left == 4 else left + 3
        for y in range(13, 18):
            g[y][inner] = "d"
        g[13][outer] = "h"
        g[14][outer] = "h"
    return outline(g)


def single(fill):
    g = blank(8, 11)
    for y in range(1, 8):
        g[y][5] = fill
    for x, y in ((6, 2), (6, 3), (7, 4)):
        g[y][x] = fill
    for y in range(7, 10):
        for x in range(2, 6):
            if not (y in (7, 9) and x in (2, 5)):
                g[y][x] = fill
    return outline(g)


def pair(fill):
    g = blank(12, 11)
    for x in range(4, 11):
        g[1][x] = fill
        g[2][x] = fill
    for y in range(1, 8):
        g[y][4] = fill
        g[y][10] = fill
    for left in (1, 7):
        for y in range(7, 10):
            for x in range(left, left + 4):
                if not (y in (7, 9) and x in (left, left + 3)):
                    g[y][x] = fill
    return outline(g)


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
(out / "headphones.png").write_bytes(png_bytes(to_rgba(headphones(), PALETTE)))
for n, grid in enumerate((single("n"), pair("n"), single("o"), pair("o"))):
    (out / f"note-{n}.png").write_bytes(png_bytes(to_rgba(grid, PALETTE)))
