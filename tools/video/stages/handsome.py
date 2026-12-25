#!/usr/bin/env python3
"""Draws what the handsome video needs that the app does not have: Benjie's sunglasses, and his head and body as
separate pieces, so his head can tilt.

    python3 tools/video/stages/handsome.py <out-dir>

Writes handsome-glasses.png and handsome-head-<eyes>.png and handsome-body.png to out-dir. They are only for the video, so they stay out of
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

# The row of the neck, and the columns it spans.
NECK = (17, 20)
NECK_COLUMNS = (11, 21)


def split():
    """The sitting cat as two pieces, his head and his body, so the video can turn the whole head on a body that stays
    still. The body has a neck under the head, so no gap opens as it turns."""
    parts = sitting.body()[0].part
    whole = sitting.sitting(eyes=False)
    head, body = copy(whole), copy(whole)
    for y in range(32):
        for x in range(32):
            (body if parts[y][x] == "head" else head)[y][x] = "."
    for y in range(*NECK):
        for x in range(*NECK_COLUMNS):
            if body[y][x] == ".":
                body[y][x] = "C" if x not in (NECK_COLUMNS[0], NECK_COLUMNS[1] - 1) else "X"
    return head, body


def with_eyes(head, eyes):
    out = copy(head)
    for x, y in sitting.EYES:
        stamp(out, eyes, x, y)
    return out


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    head, body = split()
    drawn = {
        "handsome-glasses": GLASSES,
        "handsome-body": body,
        "handsome-head-open": with_eyes(head, sitting.eye()),
        "handsome-head-happy": with_eyes(head, sitting.EYE_HAPPY),
    }
    for name, g in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
