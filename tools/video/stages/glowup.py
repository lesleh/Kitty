#!/usr/bin/env python3
"""Draws the sprites for the glow-up video: the old sleeping pose from before 4 December 2026, and the new
pose part way built, one shape at a time.

    python3 tools/video/stages/glowup.py <out-dir>

Writes cat-before-sleep-<breath>.png and cat-build-<stage>.png to out-dir, with their ground shadow drawn
in. They are only for the video, so they stay out of the app's asset catalog.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import sleeping  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from cat.sitting import inner_ears  # noqa: E402
from pixels import ground_shadow, png_bytes, to_rgba  # noqa: E402
from shapes import Canvas  # noqa: E402

# The old pose, ginger only, as tools/art/cat/sleeping.py drew it before the curled-up pose replaced it.
OLD_EARS_INNER = [((4, 19), "P"), ((4, 20), "p"), ((5, 20), "P"), ((12, 19), "P"), ((13, 19), "p"), ((12, 20), "p")]
OLD_FACE = {
    (5, 24): "X", (6, 25): "X", (7, 25): "X", (8, 24): "X",
    (11, 24): "X", (12, 25): "X", (13, 25): "X", (14, 24): "X",
    (9, 26): "P", (10, 26): "P", (9, 27): "p",
    (8, 27): "C", (10, 27): "C", (7, 27): "C", (11, 27): "C", (8, 28): "C", (9, 28): "c", (10, 28): "C",
    (7, 28): "c", (11, 28): "c",
}
OLD_BACK_STRIPES = [(18, 21), (18, 22), (21, 20), (21, 21), (24, 20), (24, 21), (27, 22), (27, 23)]
OLD_TAIL_RINGS = [16, 17, 21, 22, 26, 27]
OLD_PATCHES = [
    coats.patch("head", 9.5, 28.2, 3.8, 2.2, coats.WHITE),
    coats.patch("body", 19.5, 30.4, 9.0, 1.8, coats.WHITE),
]


def before(breath):
    c = Canvas(32, 32)
    b = breath * 0.6
    c.ellipse("body", 19.5, 26 - b / 2, 9, 4.5 + b / 2)
    c.ellipse("body", 21.5, 25 - b / 2, 6.5, 5 + b / 2)
    c.ellipse("paw", 9.5, 29, 3, 1.6, ramp="cream")
    c.capsule("tail", [(31, 27.5), (27.5, 29.4), (18, 29.6), (12, 29.2)], [1.5, 1.8, 1.8, 1.5])
    c.ellipse("head", 9.5, 24.6, 6.6, 5.2)
    c.poly("head", [(3.4, 22.2), (3.9, 16.7), (8.7, 20.2)])
    c.poly("head", [(9.7, 19.7), (13.5, 16.2), (14.8, 21.6)])
    g = c.render()
    for (x, y), ch in OLD_EARS_INNER + list(OLD_FACE.items()):
        g[y][x] = ch
    for x, y in OLD_BACK_STRIPES:
        if g[y - breath][x] in "HOM":
            g[y - breath][x] = coats.STRIPE
    for x in OLD_TAIL_RINGS:
        for y in (28, 29):
            if g[y][x] in "HOM":
                g[y][x] = coats.STRIPE
    coats.recolour(g, c.part, OLD_PATCHES, base=coats.LIGHT_GINGER)
    ground_shadow(g, 5, 30)
    return g


class Partial(Canvas):
    """A canvas that keeps only its first `shapes` shapes, to show a pose being built."""
    shapes = 99

    def __init__(self, w, h):
        super().__init__(w, h)
        self.drawn = 0

    def _paint(self, name, ramp, test):
        self.drawn += 1
        if self.drawn <= self.shapes:
            super()._paint(name, ramp, test)


# Each build stage: how many of the pose's shapes are drawn, and whether the face is on. The shapes come in
# the order sleeping.py draws them: the body in 2, the haunch, the paw, the head, 2 ears, the tail.
STAGES = [(2, False), (3, False), (4, False), (5, False), (7, False), (8, False), (8, True)]


def build(shapes, face):
    """The new pose, ginger, breathing in, with only its first `shapes` shapes, and its face only if `face`.
    Stripes and the white chin and tail tip come last, with the finished pose from the app."""
    Partial.shapes = shapes
    saved = (sleeping.Canvas, sleeping.inner_ears, sleeping.MUZZLE, sleeping.CLOSED_EYES,
             sleeping.BACK_STRIPES, sleeping.TAIL_RINGS, sleeping.GINGER_PATCHES)
    sleeping.Canvas = Partial
    sleeping.BACK_STRIPES, sleeping.TAIL_RINGS, sleeping.GINGER_PATCHES = [], [], []
    if not face:
        sleeping.MUZZLE, sleeping.CLOSED_EYES = {}, []
        sleeping.inner_ears = lambda *_: None
    try:
        return sleeping.sleeping(0)
    finally:
        (sleeping.Canvas, sleeping.inner_ears, sleeping.MUZZLE, sleeping.CLOSED_EYES,
         sleeping.BACK_STRIPES, sleeping.TAIL_RINGS, sleeping.GINGER_PATCHES) = saved


def write(out, name, g):
    # The ground shadow is drawn in, so the video gives these no shadow of its own.
    (out / f"{name}.png").write_bytes(png_bytes(to_rgba(g, COLOURS, transparent=".")))


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for breath in (0, 1):
    write(out, f"cat-before-sleep-{breath}", before(breath))
for i, (shapes, face) in enumerate(STAGES):
    write(out, f"cat-build-{i}", build(shapes, face))
