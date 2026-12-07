#!/usr/bin/env python3
"""Draws the sprites for the blowup video: heart eyes, a bike pump the cat works, and a phone he refreshes.

    python3 tools/video/stages/blowup.py <out-dir>

Writes to out-dir:
    cat-eyes-hearts.png           the same size as the app's other eyes
    cat-pump-<eyes>-<n>.png       the whole cat working the pump, fed-up or hunting eyes: 0 handle up, 1 pushed down
    blowup-pump.png               the pump standing on its own, for when it drops in and is shoved aside
    cat-phone-<n>.png             the phone in his paws, over the sitting pose: 0 resting, 1 with a paw tapping the screen
    blowup-phone.png              the phone on its own, for when he drops it
They are only for the video, so they stay out of the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import sitting  # noqa: E402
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


# A floor pump: a slim red barrel on a foot, the T handle up. The left column lines up with x 10 of the cat's frame.
PUMP = [
    "XXXXXXXXXXXX",
    "XXXXXXXXXXXX",
    ".....EJ.....",
    ".....EJ.....",
    "....XXXX....",
    "....XWrX....",
    "....XRrX....",
    "....XRrX....",
    "....XRrX....",
    "....XXXX....",
    "..XDDDDDDX..",
    "..XXXXXXXX..",
]
PUMP_AT = (10, 19)
# Pushed down, the handle drops 2 rows and the rod slides into the barrel.
PUMP_PUSH = 2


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


def pumping(eyes, pushed):
    """The sitting cat with both paws on the pump handle, his head ducking as he pushes it down."""
    pose = {"drop": 2} if pushed else {}
    c, g, ears = sitting.body("rest", pose)
    g = sitting.finish(c, g, ears, pose, [eyes] * 2)
    pump = PUMP[PUMP_PUSH:] if pushed else PUMP
    handle = PUMP_AT[1] + (PUMP_PUSH if pushed else 0)
    stamp(g, PUMP[:2] + pump[2:], (PUMP_AT[0], handle))
    stamp(g, PAW, (PUMP_AT[0] - 1, handle - 1))
    stamp(g, PAW, (PUMP_AT[0] + 9, handle - 1))
    return g


def write(out, name, g):
    (out / f"{name}.png").write_bytes(png_bytes(to_rgba([list(row) for row in g], COLOURS)))


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
write(out, "cat-eyes-hearts", EYE_HEARTS)
write(out, "blowup-phone", PHONE)
write(out, "blowup-pump", PUMP)
for name, eyes in (("fed-up", sitting.EYE_FED_UP), ("hunting", sitting.EYE_HUNTING)):
    for frame, pushed in enumerate((False, True)):
        write(out, f"cat-pump-{name}-{frame}", pumping(eyes, pushed))
for frame, tapping in enumerate((False, True)):
    write(out, f"cat-phone-{frame}", phone(tapping))
