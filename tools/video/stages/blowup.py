#!/usr/bin/env python3
"""Draws the sprites for the blowup video: heart eyes, and a phone the cat refreshes.

    python3 tools/video/stages/blowup.py <out-dir>

Writes to out-dir:
    cat-eyes-hearts.png   the same size as the app's other eyes
    cat-phone-<n>.png     the phone in his paws, over the sitting pose: 0 resting, 1 with a paw tapping the screen
    blowup-phone.png      the phone on its own, for when he drops it
They are only for the video, so they stay out of the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat.palette import COLOURS  # noqa: E402
from pixels import png_bytes, to_rgba  # noqa: E402

# Cartoon hearts in place of the eyes, with a glint, the same size as the app's other eyes.
EYE_HEARTS = [
    "RR.RR",
    "RWRRR",
    "RRRRr",
    ".RRr.",
    "..r..",
    ".....",
]

# A phone, glowing blue, with a glint in the corner.
PHONE = [
    ".XXXXX.",
    "XWZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    "XZZZZZX",
    ".XXXXX.",
]
PHONE_AT = (12, 17)

# A paw, 3 pixels across, gripping an edge.
PAW = [
    ".XX.",
    "XCCX",
    "XcCX",
    ".XX.",
]
LEFT_PAW_AT = (10, 22)
RIGHT_PAW_AT = (17, 22)
# Tapping, the right paw is up on the screen.
TAPPING_PAW_AT = (14, 19)


def stamp(g, rows, at):
    x0, y0 = at
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch != ".":
                g[y0 + dy][x0 + dx] = ch


def phone(tapping):
    g = [["."] * 32 for _ in range(32)]
    stamp(g, PHONE, PHONE_AT)
    stamp(g, PAW, LEFT_PAW_AT)
    stamp(g, PAW, TAPPING_PAW_AT if tapping else RIGHT_PAW_AT)
    return g


def write(out, name, g):
    (out / f"{name}.png").write_bytes(png_bytes(to_rgba([list(row) for row in g], COLOURS)))


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
write(out, "cat-eyes-hearts", EYE_HEARTS)
write(out, "blowup-phone", PHONE)
for frame, tapping in enumerate((False, True)):
    write(out, f"cat-phone-{frame}", phone(tapping))
