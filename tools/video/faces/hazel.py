#!/usr/bin/env python3
"""Hazel's 8 expressions, the eyes that follow the cursor, and the in-betweens for her moods.

    python3 tools/video/faces/hazel.py <out-dir>    every drawing as a sprite, her 76 app poses included

POSES, her app poses, comes from tools/art/cat/hazel.py, which draws her. FACES holds the expressions, GAZE is her
looking 9 ways, and MOODS lists the drawings that lead into each expression. hazel_clips.py animates these.
"""
import sys
from pathlib import Path

from faces import PALETTE
from cat.hazel import (BIG, CROSS, EARS_BACK, FED_UP, FLAT, GLANCING, HALF_SHUT, NEARLY_SHUT, OPEN, PLEASED, POSES,
                       POUT, SHUT, SMIRK, UNIMPRESSED, front, look)
from pixels import png_bytes, to_rgba

FACES = {
    "normal": front(),
    "slow-blink": front(SHUT),
    "pleased": front(PLEASED),
    "glance": front(GLANCING, FLAT),
    "fed-up": front(FED_UP, FLAT),
    "excuse-me": front(UNIMPRESSED, FLAT),
    "cross": front(CROSS, POUT, ears=EARS_BACK),
    "play": front(BIG, SMIRK, ears=EARS_BACK),
}
HALF_FLAT = front(HALF_SHUT, FLAT)
# The drawings that lead into each expression, and then the expression.
MOODS = {
    "slow-blink": [front(HALF_SHUT), front(NEARLY_SHUT), FACES["slow-blink"]],
    "pleased": [front(HALF_SHUT), FACES["pleased"]],
    "glance": [HALF_FLAT, FACES["glance"]],
    "fed-up": [HALF_FLAT, FACES["fed-up"]],
    "excuse-me": [front((OPEN[0], HALF_SHUT[1]), FLAT), FACES["excuse-me"]],
    "cross": [front(HALF_SHUT, FLAT, ears=EARS_BACK), FACES["cross"]],
    "play": [front(ears=EARS_BACK), FACES["play"]],
}

NAMES = {-1: "left", 0: "middle", 1: "right"}, {-1: "up", 0: "middle", 1: "down"}
GAZE = {f"{NAMES[0][x]}-{NAMES[1][y]}": look(x, y) for y in (-1, 0, 1) for x in (-1, 0, 1)}


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawings = {f"face-{name}": g for name, g in FACES.items()} | {f"look-{name}": g for name, g in GAZE.items()}
    for name, frames in POSES.items():
        drawings |= {f"{name}-{i}": g for i, g in enumerate(frames)}
    for name, steps in MOODS.items():
        drawings |= {f"into-{name}-{i}": g for i, g in enumerate(steps[:-1])}
    for name, g in drawings.items():
        (out / f"hazel-{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
