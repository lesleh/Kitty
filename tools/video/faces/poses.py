#!/usr/bin/env python3
"""Benjie looking around, his sleeping variations, and the in-betweens for his moods.

    python3 tools/video/faces/poses.py <out-dir>    every drawing as a 32-pixel sprite, his 76 app poses included

POSES, his app poses, comes from tools/art/cat/benjie.py. GAZE is him looking 9 ways, EXTRAS is sleeping variations, and
MOODS lists the in-betweens that lead into each mood. The moods themselves, and most of the eyes and mouths, are in
faces.py. clips.py animates these.
"""
import sys
from pathlib import Path

import faces as f
from cat.benjie import (AHEAD, DROWSY, EYES, FED_UP, HAPPY, HUNTING, LIDDED, POSES, SCARED, WIDE, YAWN, asleep,
                        front)  # noqa: F401
from pixels import png_bytes, to_rgba

NAMES = {-1: "left", 0: "middle", 1: "right"}, {-1: "up", 0: "middle", 1: "down"}
GAZE = {f"{NAMES[0][x]}-{NAMES[1][y]}": front({}, eyes, f.SMILE) for (x, y), eyes in EYES.items()}
EXTRAS = {
    "asleep-tongue": asleep(0, mouth="tongue"),
    "asleep-mouth-open": asleep(1, mouth="open"),
    "asleep-one-eye-open": asleep(0, right=DROWSY),
    "waking": asleep(0, DROWSY, DROWSY),
}
# Each mood's in-betweens, on the way in from his normal face, then the mood. Play them backwards on the way out.
MOODS = {
    "yawn": [f.face(f.half, mouth=f.OH), f.face(f.shut, mouth=YAWN)],
    "happy": [f.face(f.half), f.face(HAPPY), f.FACES["happy"]],
    "hunting": [f.face(WIDE), front({}, HUNTING, f.SMILE)],
    "miffed": [f.face(LIDDED, mouth=f.DASH), f.face((f.SIDEWAYS, 10), mouth=f.DASH, ears="half"),
               f.FACES["miffed-right"]],
    "sly": [f.face(LIDDED), f.FACES["sly"]],
    "fed-up": [f.face(LIDDED, mouth=f.DASH), front({}, FED_UP, f.DASH)],
    "angry": [f.face(LIDDED, mouth=f.DASH, ears="half"),
              f.face((f.CROSS_FROWN_LEFT, 10), (f.CROSS_FROWN_RIGHT, 10), f.DASH, ears="half"), f.FACES["angry"]],
    "offended": [f.face(LIDDED, mouth=f.OH, ears="half"), f.FACES["offended"]],
    "heartbroken": [f.face(WIDE, mouth=f.SMALL_MOUTH),
                    f.face((f.SAD_LEFT, 9), (f.SAD_RIGHT, 9), f.SMALL_MOUTH, ears="half"), f.FACES["heartbroken"]],
}


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawings = {f"look-{name}": g for name, g in GAZE.items()} | EXTRAS
    for name, frames in POSES.items():
        drawings |= {f"{name}-{i}": g for i, g in enumerate(frames)}
    for name, steps in MOODS.items():
        drawings |= {f"into-{name}-{i}": g for i, g in enumerate(steps)}
    for name, g in drawings.items():
        (out / f"benjie-{name}.png").write_bytes(png_bytes(to_rgba(g, f.PALETTE)))


if __name__ == "__main__":
    main()
