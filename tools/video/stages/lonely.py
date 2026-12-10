#!/usr/bin/env python3
"""Draws the sad faces and props for the lonely video: sad and teary eyes, a frown, ginger lying awake with his
eyes open, and a small rain cloud.

    python3 tools/video/stages/lonely.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import sleeping  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import grid, png_bytes, sheet, stamp, to_rgba  # noqa: E402

PALETTE = dict(COLOURS) | {
    "~": (196, 230, 255, 255),  # tear
    "=": (120, 172, 236, 255),  # tear shadow
    "1": (196, 200, 212, 255),  # cloud highlight
    "2": (150, 156, 172, 255),  # cloud
    "3": (108, 114, 132, 255),  # cloud shadow
    "4": (66, 70, 88, 255),  # cloud outline
}

# The left eye, sitting. The lid slopes down to the outer corner and the pupil sits low: a sad look. The right eye
# is this one mirrored, which the video draws.
EYE_SAD = grid("""
.....
....X
..XXX
XXggX
XGkGX
.XXX.
""")
# The same, brimming: a tear along the lower lid and a wet glint.
EYE_TEARY = grid("""
.....
....X
..XXX
XXgWX
XGkGX
.~~=.
""")
# The muzzle with the mouth turned down.
MOUTH_FROWN = grid("""
..PP..
.CppC.
CCmmCC
CmCCmC
""")

# Lying down, as in the sleeping ring, with the eyes open. Each eye is 4 pixels square, its lid high by the nose.
LYING_SAD = [
    ((6, 21), grid("""
..XX
XXgX
XGkX
.XX.
""")),
    ((13, 21), grid("""
XX..
XgXX
XkGX
.XX.
""")),
]
# Lying down, looking up at something: wide open, pupils level.
LYING_LOOK = [
    ((6, 21), grid("""
.XX.
XWgX
XGkX
.XX.
""")),
    ((13, 21), grid("""
.XX.
XWgX
XkGX
.XX.
""")),
]

CLOUD = grid("""
.....4444.......
...44111144.....
..4112222214444.
.41222222221114.
4122222222222224
4322222222222234
.43333333333334.
..444444444444..
""")


def lying(breath, eyes, coat="ginger"):
    """The sleeping ring with its closed eyes painted out and open ones drawn on."""
    g = sleeping.sleeping(breath, coat)
    for x, y in sleeping.CLOSED_EYES:
        g[y][x] = g[20][x]
    for (x, y), eye in eyes:
        stamp(g, eye, x, y)
    return coats.eye_colours(g, coat)


def sprites():
    return {
        "cat-eyes-sad": EYE_SAD,
        "cat-eyes-sad-teary": EYE_TEARY,
        "cat-mouth-frown": MOUTH_FROWN,
        "cat-ginger-mope-0": lying(0, LYING_SAD),
        "cat-ginger-mope-1": lying(1, LYING_SAD),
        "cat-ginger-mope-look-0": lying(0, LYING_LOOK),
        "lonely-cloud": CLOUD,
    }


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {name: to_rgba(g, PALETTE) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=12, gap=4)))


if __name__ == "__main__":
    main()
