#!/usr/bin/env python3
"""Draws the placeholder catgirl on the missing video's poster: head and shoulders, in a jumper.

    python3 tools/video/stages/missing.py <out-dir>

Writes missing-photo.png to out-dir. A real photo, from someone who has agreed to it, takes its place in the final cut.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from pixels import png_bytes  # noqa: E402

W, H = 56, 48
COLOURS = {
    "b": 0x9FD3D6, "B": 0x8AC4C9,  # the wall behind her
    "o": 0x3B1F2B,  # outline
    "h": 0x6B3A5B, "H": 0x8A4F74, "d": 0x4E2A45,  # hair, its shine and its shade
    "p": 0xF2A0B0,  # inside the ears, and blush
    "s": 0xF9D9C2, "S": 0xE9B9A0,  # skin and its shade
    "w": 0xFFFFFF, "g": 0x2F9E77, "G": 0x1D6B52,  # eyes
    "m": 0xB4545F,  # mouth
    "j": 0xE8A93A, "J": 0xC98A22,  # jumper
}
grid = [["b" if (x // 7) % 2 else "B" for x in range(W)] for _ in range(H)]


def put(x, y, c):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = c


def shape(inside, fill):
    """Fills every pixel `inside` says is in the shape, with an outline round it."""
    cells = {(x, y) for y in range(H) for x in range(W) if inside(x + 0.5, y + 0.5)}
    for x, y in cells:
        put(x, y, fill)
    for x, y in cells:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in cells:
                put(x + dx, y + dy, "o")


def oval(cx, cy, rx, ry):
    return lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


def triangle(a, b, c):
    def side(p, q, x, y):
        return (q[0] - p[0]) * (y - p[1]) - (q[1] - p[1]) * (x - p[0])

    def inside(x, y):
        s = [side(a, b, x, y), side(b, c, x, y), side(c, a, x, y)]
        return all(v >= 0 for v in s) or all(v <= 0 for v in s)

    return inside


def mirrored(inside):
    return lambda x, y: inside(W - x, y)


# The long hair behind her.
shape(lambda x, y: oval(28, 20, 15, 14)(x, y) or (y >= 20 and abs(x - 28) <= 15 + (y - 20) * 0.08), "d")
# Her jumper and its roll neck.
shape(lambda x, y: y >= 38 and abs(x - 28) <= 9 + (y - 38) * 1.7 and abs(x - 28) <= 21, "j")
shape(lambda x, y: 34 <= y <= 39 and abs(x - 28) <= 5, "j")
for y in (36, 38):
    for x in range(24, 33):
        put(x, y, "J")
# Her ears.
ear = triangle((14, 14), (14.5, 1), (26, 8))
inner = triangle((16.5, 11), (16.5, 5), (22.5, 8.5))
for e, i in ((ear, inner), (mirrored(ear), mirrored(inner))):
    shape(e, "h")
    for y in range(H):
        for x in range(W):
            if i(x + 0.5, y + 0.5):
                put(x, y, "p")
# Her face: a longer oval that narrows to the chin.
shape(lambda x, y: oval(28, 21, 11, 14)(x, y), "s")
for x in range(24, 33):
    put(x, 34, "S")
# The hair on top, with a side parting, and a lock down each side.
shape(
    lambda x, y: oval(28, 19, 14, 14)(x, y)
    and (y < 13 + (x - 22) * 0.35 if x > 22 else y < 13 + (22 - x) * 0.7) or (17 <= abs(x - 28) + 3.5 <= 18.5 and 14 < y < 40),
    "h",
)
for x, y, n in ((19, 9, 5), (18, 10, 4), (31, 8, 6), (33, 9, 5), (35, 10, 3)):
    for k in range(n):
        put(x + k, y, "H")
# Eyes: lashes, iris, pupil and a shine.
for left in (20, 32):
    for y, row in enumerate(["ooooo", "ogwgo", ".gGg.", ".gGg.", "..g.."]):
        for x, c in enumerate(row):
            if c != ".":
                put(left + x, 20 + y, c)
for x in (19, 37):
    put(x, 19, "o")
for x in (19, 20, 21, 35, 36, 37):
    put(x, 27, "p")
put(28, 26, "S")
# A small, pleased mouth, like a cat's.
for x, y in ((25, 29), (26, 30), (27, 30), (28, 29), (29, 30), (30, 30), (31, 29)):
    put(x, y, "m")

rows = [[(*COLOURS[c].to_bytes(3, "big"), 255) for c in row] for row in grid]
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
(out / "missing-photo.png").write_bytes(png_bytes(rows))
