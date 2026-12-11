#!/usr/bin/env python3
"""Draws the door for the made video: a wooden door in its frame, standing on the Dock, from shut to wide open.

    python3 tools/video/stages/door.py <out-dir>

Writes door-<n>.png to out-dir, from door-0 (shut) to door-5 (wide open, the door seen edge-on). The doorway
is clear, so whatever the video draws behind the door shows through. They are only for the video, so they stay
out of the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat.palette import COLOURS  # noqa: E402
from pixels import blank, png_bytes, to_rgba  # noqa: E402

WIDTH, HEIGHT = 14, 24
# The doorway inside the frame: columns 2 to 11, rows 2 to the bottom.
LEFT, RIGHT, TOP = 2, 11, 2
# How wide the door looks as it swings open on its left hinge, in pixels, from shut to edge-on.
WIDTHS = [10, 8, 6, 4, 2, 1]

PALETTE = {
    **COLOURS,
    "1": (92, 56, 40, 255),  # frame
    "2": (150, 96, 62, 255),  # door
    "3": (184, 126, 80, 255),  # door highlight
    "4": (118, 72, 48, 255),  # door panels and edge
    "5": (242, 200, 92, 255),  # knob
    "6": (176, 132, 52, 255),  # knob shadow
}


def door(width):
    g = blank(WIDTH, HEIGHT)
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if x in (0, WIDTH - 1) or y == 0:
                g[y][x] = "X"
            elif x in (1, WIDTH - 2) or y == 1:
                g[y][x] = "1"
    right = LEFT + width - 1
    for y in range(TOP, HEIGHT):
        for x in range(LEFT, right + 1):
            if x == right and width > 1:
                g[y][x] = "X"
            elif width <= 2:
                g[y][x] = "4"
            else:
                g[y][x] = "3" if x == LEFT else "2"
    # 2 sunken panels, squeezed with the door, and the knob on the side away from the hinge.
    if width >= 4:
        inner = range(LEFT + 1, right - 1 if width > 4 else right)
        for top, bottom in ((4, 11), (14, 21)):
            for y in range(top, bottom + 1):
                for x in inner:
                    if y in (top, bottom) or x in (inner.start, inner.stop - 1):
                        g[y][x] = "4"
        g[12][right - 1] = "5"
        g[13][right - 1] = "6"
    return g


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for n, width in enumerate(WIDTHS):
    (out / f"door-{n}.png").write_bytes(png_bytes(to_rgba(door(width), PALETTE)))
