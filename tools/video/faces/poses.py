#!/usr/bin/env python3
"""Benjie looking around, his sleeping variations, and the in-betweens for his moods.

    python3 tools/video/faces/poses.py <out-dir>    every drawing as a sprite, his 84 app poses included

POSES, his app poses, comes from tools/art/cat/benjie.py. GAZE is him looking 9 ways, EXTRAS is sleeping variations, and
MOODS lists the in-betweens that lead into each mood. The moods themselves, and most of the eyes and mouths, are in
faces.py. clips.py animates these.
"""
import sys
from pathlib import Path

import faces as f
from cat import benjie
from cat.benjie import CONTENT, EYES, FED_UP, HAPPY, HUNTING, LIDDED, WIDE, asleep, face, framed, rows, yawning
from pixels import png_bytes, to_rgba

NAMES = {-1: "left", 0: "middle", 1: "right"}, {-1: "up", 0: "middle", 1: "down"}
POSES = {name: [framed(g, name) for g in frames] for name, frames in benjie.POSES.items()}
GAZE = {f"{NAMES[0][x]}-{NAMES[1][y]}": framed(face(eyes)) for (x, y), eyes in EYES.items()}
EXTRAS = {name: framed(g, "sleep") for name, g in {
    "asleep-tongue": asleep(0, mouth=f.TONGUE_1),
    "asleep-mouth-open": asleep(1, mouth=f.OH),
    "asleep-one-eye-open": asleep(0, right=f.half),
    "waking": asleep(0, f.half),
}.items()}
# His mouth on its way open, or shut again.
YAWNING = face(CONTENT, mouth=rows("...PP... ........ ...mm... ...mm..."), jaw=1, drop=-1)
# Each mood's in-betweens, on the way in from his normal face, then the mood. Play them backwards on the way out.
MOODS = {name: [g if isinstance(g, list) else framed(g) for g in steps] for name, steps in {
    "yawn": [YAWNING, yawning()],
    "happy": [face(f.half), face(HAPPY), f.FACES["happy"]],
    "hunting": [face(WIDE), face(HUNTING)],
    "miffed": [face(LIDDED, mouth=f.DASH), face((f.SIDEWAYS, 10), mouth=f.DASH, ears="half"),
               f.FACES["miffed-right"]],
    "sly": [face(LIDDED), f.FACES["sly"]],
    "fed-up": [face(LIDDED, mouth=f.DASH), face(FED_UP, mouth=f.DASH)],
    "angry": [face(LIDDED, mouth=f.DASH, ears="half"),
              face((f.CROSS_FROWN_LEFT, 10), (f.CROSS_FROWN_RIGHT, 10), f.DASH, ears="half"), f.FACES["angry"]],
    "offended": [face(LIDDED, mouth=f.OH, ears="half"), f.FACES["offended"]],
    "heartbroken": [face(WIDE, mouth=f.SMALL_MOUTH),
                    face((f.SAD_LEFT, 9), (f.SAD_RIGHT, 9), f.SMALL_MOUTH, ears="half"), f.FACES["heartbroken"]],
}.items()}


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
