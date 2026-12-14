#!/usr/bin/env python3
"""Draws the poses the typing video needs and the app does not have: ginger flopped flat on the Dock with bored,
half-shut eyes, and the calico's leap turned head-down for her dive back into the Messages icon.

    python3 tools/video/stages/typing.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import walking  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import grid, png_bytes, sheet, to_rgba  # noqa: E402

# Side-on eyes with the lids half down: bored.
BORED_NEAR = grid("""
.....
.....
XXXXX
XGGkX
XGGkX
.XXX.
""")
BORED_FAR = grid("""
....
....
XXXX
XGkX
XGkX
.XX.
""")

# Flat out on the Dock, facing right: belly down, chin on the ground, front legs forward, back legs out behind.
SPLOOT = dict(
    body=([(6, 25.5), (19, 26)], [4.4, 4.2]),
    head=(3, 9),
    legs=[("farfront", (20, 27.5), (29.5, 29.3), "furdark"), ("farback", (8, 27.5), (1.5, 29.3), "furdark"),
          ("nearback", (7, 28), (0.8, 29.5), "fur"), ("nearfront", (19, 28), (28.5, 29.5), "fur")],
    tail=([(4, 24), (2, 22.5), (1, 20)], [1.7, 1.6, 1.5]),
    eyes=(BORED_NEAR, BORED_FAR),
    saddle=(12, 23), hips=(6, 24.5),
)


def without_shadow(g):
    return [["." if c == "_" else c for c in row] for row in g]


def turned_down(g):
    """The grid turned a quarter clockwise, so a cat leaping right dives head first."""
    size = len(g)
    return [[g[size - 1 - x][y] for x in range(size)] for y in range(size)]


def sprites():
    return {
        "cat-ginger-sploot": coats.eye_colours(walking.side(SPLOOT, "ginger"), "ginger"),
        "cat-calico-dive": coats.eye_colours(
            turned_down(without_shadow(walking.side(walking.LEAP, "calico"))), "calico"),
    }


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {name: to_rgba(g, COLOURS) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
