#!/usr/bin/env python3
"""Draws the ginger cat held up by the scruff, for the carry in the install video: limp, legs and tail
dangling, with a flat, put-upon look. Frames 0 to 2 swing the back legs and tail as it is carried.

    python3 tools/video/stages/install.py <out-dir>

Writes cat-ginger-scruff-<frame>.png to out-dir. They are only for the video, so they stay out of the
app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import grid, png_bytes, to_rgba  # noqa: E402
from shapes import Canvas  # noqa: E402

# Half-closed and flat: the look of a cat that has accepted this.
EYE_FED_UP = grid("""
.....
.....
XXXXX
XGkGX
.XXX.
.....
""")

# How far the back feet and the tail tip swing, in pixels, for each frame.
SWINGS = [0, 1, -1]


def scruff(swing):
    c = Canvas(32, 32)
    tail = [(20.2, 25.4), (22.0 + swing, 28.2), (22.2 + swing * 2, 31.2)]
    c.capsule("tail", tail, [1.5, 1.4, 1.2])
    c.capsule("legBL", [(12.8, 25.6), (12.4 + swing, 30.8)], [1.9, 1.7])
    c.capsule("legBR", [(19.2, 25.6), (19.6 + swing, 30.8)], [1.9, 1.7])
    c.ellipse("body", 16, 22, 6.0, 5.6)
    c.capsule("legL", [(13.4, 19.4), (13.1, 26.0)], [1.7, 1.6])
    c.capsule("legR", [(18.6, 19.4), (18.9, 26.0)], [1.7, 1.6])
    ears = [coats.ear(t, "ginger") for t in (sitting.EARS, sitting.mirrored(sitting.EARS))]
    c.ellipse("head", 16, 12.5, 9.6, 7.4)
    c.poly("head", ears[0])
    c.poly("head", ears[1])
    g = c.render()

    def put(x, y, ch):
        if g[y][x] != ".":
            g[y][x] = ch

    # The pink inside the ears, as the sitting cat has it.
    for x, y in ((9, 4), (9, 5), (10, 5), (10, 6), (22, 4), (22, 5), (21, 5), (21, 6)):
        put(x, y, "P")
    for x, y in ((9, 6), (22, 6)):
        put(x, y, "C")
    # Cream paws on all four dangling legs.
    for name in ("legL", "legR", "legBL", "legBR"):
        rows = sorted({y for y in range(32) for x in range(32) if c.part[y][x] == name})
        for y in rows[-3:-1]:
            for x in range(32):
                if c.part[y][x] == name and g[y][x] not in "XS":
                    g[y][x] = "C" if y == rows[-3] else "c"
    for y in range(12, 19):
        for x in range(9, 23):
            if c.part[y][x] == "head" and g[y][x] == "M":
                g[y][x] = "O"
    sitting.stamp_behind(g, sitting.MUZZLE, *sitting.MOUTH_AT, None)
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8), (7, 12), (8, 13), (24, 12), (23, 13)):
        if g[y][x] in "HOM":
            g[y][x] = coats.STRIPE
    for x, y in sitting.EYES:
        sitting.stamp_behind(g, EYE_FED_UP, x, y, None)
    sitting.tail_rings(c, g, tail)
    # The white belly and front legs: soft lines there are cream, as on the sitting cat's chest.
    for y in range(32):
        for x in range(32):
            belly = ((x + .5 - 16) / 4.4) ** 2 + ((y + .5 - 22.6) / 5.2) ** 2 <= 1
            if belly and c.part[y][x] in ("body", "legL", "legR") and g[y][x] == "S":
                g[y][x] = "c"
    coats.recolour(
        g, c.part,
        [
            coats.patch("head", 16, 17.1, 5.4, 3.0, coats.WHITE),
            coats.patch("body", 16, 22.6, 4.4, 5.2, coats.WHITE),
            coats.whole("legL", coats.WHITE),
            coats.whole("legR", coats.WHITE),
            coats.whole("legBL", coats.WHITE),
            coats.whole("legBR", coats.WHITE),
        ],
        base=coats.LIGHT_GINGER)
    return g


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for frame, swing in enumerate(SWINGS):
    (out / f"cat-ginger-scruff-{frame}.png").write_bytes(png_bytes(to_rgba(scruff(swing), COLOURS)))
