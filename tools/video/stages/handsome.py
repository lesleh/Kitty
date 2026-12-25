#!/usr/bin/env python3
"""Draws what the handsome video needs that the app does not have: Benjie's sunglasses, and him sitting with his head
tilted, with his eyes open and squinting.

    python3 tools/video/stages/handsome.py <out-dir>

Writes handsome-glasses.png and handsome-tilt-<eyes>.png to out-dir. They are only for the video, so they stay out of
the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import sitting  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import copy, grid, png_bytes, stamp, to_rgba  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (24, 22, 34, 255),  # lens and frame
    "2": (58, 60, 92, 255),  # lens, lower half
    "3": (232, 240, 255, 255),  # glint
}

GLASSES = grid("""
1111111111111111111
.1131111...1131111.
.1311112...1311112.
.1111122...1111122.
..11122.....11122..
""")

# The head is every row above the neck, left of the tail.
NECK_ROW = 19
HEAD_RIGHT = 27


def drop(x):
    """How far down column `x` of the head sits, in pixels. Whole steps keep the pixels square."""
    return round((x - 15.5) * 0.24)


def tilted(eyes):
    """The head leans to one side by sliding its columns, a pixel every 4 columns. The eyes, and the muzzle under
    them, move whole, so they keep their shapes."""
    whole = sitting.sitting(eyes=False)
    out = copy(whole)
    for y in range(NECK_ROW):
        for x in range(HEAD_RIGHT):
            out[y][x] = "."
    for x in range(HEAD_RIGHT):
        # The muzzle's columns share one drop.
        by = 0 if 12 <= x <= 19 else drop(x)
        for y in range(NECK_ROW):
            if whole[y][x] != "." and 0 <= y + by < 32:
                out[y + by][x] = whole[y][x]
    for x, y in sitting.EYES:
        stamp(out, eyes, x, y + drop(x + 2))
    return out


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {
        "handsome-glasses": GLASSES,
        "handsome-tilt-open": tilted(sitting.eye()),
        "handsome-tilt-happy": tilted(sitting.EYE_HAPPY),
    }
    for name, g in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
