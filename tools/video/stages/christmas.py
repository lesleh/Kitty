#!/usr/bin/env python3
"""Draws the Christmas tree for the Christmas video: a 3-tier tree in a pot, a bauble in each of 5 colours, and a
star for the top. The baubles hang from the tree in the video, which swings each one on its note.

    python3 tools/video/stages/christmas.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from pixels import blank, grid, png_bytes, sheet, to_rgba  # noqa: E402

PALETTE = {
    "X": (59, 31, 43, 255),  # outline, the cats' plum
    "d": (34, 98, 64, 255),  # needles in shadow
    "g": (52, 140, 78, 255),  # needles
    "l": (104, 186, 98, 255),  # needles in the light
    "r": (170, 52, 46, 255),  # pot
    "R": (214, 88, 70, 255),  # pot highlight
    "y": (250, 204, 72, 255),  # gold
    "Y": (255, 240, 170, 255),  # gold highlight
}

# The tree: 37 pixels wide, 46 tall. The pot is the bottom 5 rows.
WIDTH = 37
HEIGHT = 46
POT = 5


def half_width(row):
    """How far the needles reach either side of the middle on a row, counted from the top. Each tier starts narrower
    than the one above ends, which makes the tree's steps."""
    tier = min(row // 14, 2)
    return int(1 + tier * 3.5 + (row - tier * 14) * 0.75)


def tree():
    g = blank(WIDTH, HEIGHT)
    middle = WIDTH // 2
    for row in range(HEIGHT - POT):
        half = half_width(row)
        for x in range(middle - half, middle + half + 1):
            edge = x in (middle - half, middle + half) or row % 14 == 13
            if edge:
                g[row][x] = "X"
            elif x < middle - half // 3:
                g[row][x] = "l" if (x + row) % 5 else "g"
            elif x > middle + half // 2:
                g[row][x] = "d"
            else:
                g[row][x] = "g" if (x * 3 + row) % 7 else "d"
        if row == 0:
            g[row][middle] = "X"
    for row in range(HEIGHT - POT, HEIGHT):
        for x in range(middle - 5, middle + 6):
            edge = x in (middle - 5, middle + 5) or row in (HEIGHT - POT, HEIGHT - 1)
            g[row][x] = "X" if edge else ("R" if x < middle - 2 else "r")
    return g


BAUBLE = grid("""
..X..
.XyX.
XhbbX
XbbbX
XbbdX
.XXX.
""")

BAUBLE_COLOURS = {
    "red": ((255, 140, 130, 255), (220, 50, 52, 255), (150, 28, 40, 255)),
    "gold": ((255, 240, 170, 255), (240, 186, 50, 255), (176, 120, 30, 255)),
    "blue": ((160, 210, 255, 255), (60, 126, 226, 255), (36, 70, 160, 255)),
    "purple": ((220, 170, 255, 255), (150, 84, 210, 255), (96, 50, 150, 255)),
    "silver": ((255, 255, 255, 255), (196, 204, 220, 255), (128, 136, 160, 255)),
}

STAR = grid("""
...X...
..XYX..
XXXyXXX
XYyyyyX
.XyyyX.
.XyXyX.
.XX.XX.
""")


def sprites():
    drawn = {"christmas-tree": to_rgba(tree(), PALETTE), "christmas-star": to_rgba(STAR, PALETTE)}
    for name, (light, body, shade) in BAUBLE_COLOURS.items():
        palette = dict(PALETTE, h=light, b=body, d=shade)
        drawn[f"christmas-bauble-{name}"] = to_rgba(BAUBLE, palette)
    return drawn


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = sprites()
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
