#!/usr/bin/env python3
"""Hazel's expressions, the eyes that follow the cursor, and the in-betweens for her moods.

    python3 tools/video/faces/hazel.py <out-dir>    every drawing as a sprite, her 84 app poses included

POSES, her app poses, comes from tools/art/cat/hazel.py, which draws her. FACES holds the expressions, GAZE is her
looking 9 ways, EXTRAS is poses the app does not use, and MOODS lists the drawings that lead into each expression.
hazel_clips.py animates these. Every drawing is at the app's size.
"""
import sys
from pathlib import Path

from faces import PALETTE
from cat import hazel
from cat.hazel import (BIG, CROSS, FED_UP, FLAT, GLANCING, HALF_SHUT, NEARLY_SHUT, OPEN, PLEASED, POUT, SHUT, SMIRK,
                       UNIMPRESSED, framed, front, laughing, look, yawning)
from pixels import png_bytes, to_rgba

POSES = {name: [framed(g, name) for g in frames] for name, frames in hazel.POSES.items()}
FACES = {name: framed(g) for name, g in {
    "normal": front(),
    "slow-blink": front(SHUT),
    "pleased": front(PLEASED),
    "glance": front(GLANCING, FLAT),
    "fed-up": front(FED_UP, FLAT),
    "excuse-me": front(UNIMPRESSED, FLAT),
    "cross": front(CROSS, POUT, "back"),
    "play": front(BIG, SMIRK, "back"),
    "laugh": laughing(),
    "yawn": yawning(),
}.items()}
# Settled, with her tail round her paws.
EXTRAS = {name: framed(g) for name, g in {
    "settled": front(tail="wrapped"),
    "settled-slow-blink": front(SHUT, tail="wrapped"),
    "settled-glance": front(GLANCING, FLAT, tail="wrapped"),
    "settled-excuse-me": front(UNIMPRESSED, FLAT, tail="wrapped"),
}.items()}
HALF_FLAT = framed(front(HALF_SHUT, FLAT))
# The drawings that lead into each expression, and then the expression.
MOODS = {
    "slow-blink": [framed(front(HALF_SHUT)), framed(front(NEARLY_SHUT)), FACES["slow-blink"]],
    "pleased": [framed(front(HALF_SHUT)), FACES["pleased"]],
    "glance": [HALF_FLAT, FACES["glance"]],
    "fed-up": [HALF_FLAT, FACES["fed-up"]],
    "excuse-me": [framed(front((OPEN[0], HALF_SHUT[1]), FLAT)), FACES["excuse-me"]],
    "cross": [framed(front(HALF_SHUT, FLAT, "half")), FACES["cross"]],
    "play": [framed(front(ears="half")), FACES["play"]],
}

NAMES = {-1: "left", 0: "middle", 1: "right"}, {-1: "up", 0: "middle", 1: "down"}
GAZE = {f"{NAMES[0][x]}-{NAMES[1][y]}": framed(look(x, y)) for y in (-1, 0, 1) for x in (-1, 0, 1)}


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawings = {f"face-{name}": g for name, g in FACES.items()} | {f"look-{name}": g for name, g in GAZE.items()} | EXTRAS
    for name, frames in POSES.items():
        drawings |= {f"{name}-{i}": g for i, g in enumerate(frames)}
    for name, steps in MOODS.items():
        drawings |= {f"into-{name}-{i}": g for i, g in enumerate(steps[:-1])}
    for name, g in drawings.items():
        (out / f"hazel-{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
