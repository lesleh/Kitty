#!/usr/bin/env python3
"""Draws what the duel video needs that the app does not have: the router the cats fight over, and a ball of paper from
the Trash.

    python3 tools/video/stages/duel.py <out-dir> [preview.png]

Writes duel-router-<n>.png, with its lights blinking on 0 and 1 and all red on 2, and duel-paper.png. They are only for
the video, so they stay out of the app's asset catalog. With a second path, it also writes every sprite side by side,
scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat.palette import COLOURS  # noqa: E402
from pixels import grid, png_bytes, sheet, to_rgba  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (246, 244, 250, 255),  # case, lit
    "2": (212, 210, 226, 255),  # case
    "3": (160, 156, 184, 255),  # case, shadow
    "4": (74, 66, 92, 255),  # aerial
    "5": (112, 236, 132, 255),  # light, on
    "6": (58, 96, 84, 255),  # light, off
    "7": (255, 92, 84, 255),  # light, red
}

# a, b and c are the 3 lights.
ROUTER = """
.XX..............XX.
.X4X............X4X.
.X4X............X4X.
.X4X............X4X.
.X4X............X4X.
.X4X............X4X.
.XXXXXXXXXXXXXXXXXX.
X111111111111111111X
X122222222222222221X
X22a2b2c22222233332X
X333333333333333333X
.XXXXXXXXXXXXXXXXXX.
"""

LIGHTS = ["565", "655", "777"]

PAPER = grid("""
..XXXX..
.X11X1X.
X121112X
X112121X
X211312X
.X3212X.
..XXXX..
""")


def router(lights):
    text = ROUTER
    for slot, light in zip("abc", lights):
        text = text.replace(slot, light)
    return grid(text)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    sprites = {f"duel-router-{n}": router(lights) for n, lights in enumerate(LIGHTS)} | {"duel-paper": PAPER}
    drawn = {name: to_rgba(g, PALETTE) for name, g in sprites.items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()))))


if __name__ == "__main__":
    main()
