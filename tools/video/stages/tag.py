#!/usr/bin/env python3
"""Draws the mouse, his hole, and Benjie's paw and glowing eyes for the Tag video.

    python3 tools/video/stages/tag.py <out-dir>

Each sprite is tag-<name>.png on the same canvas as dinner.py's, which draws the rest of Benjie.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))
from cat import benjie as B, benjie_side as S  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from mouse import mouse as M, hole as H  # noqa: E402
from mouse.export import COLOURS as MOUSE  # noqa: E402
from pixels import write_png  # noqa: E402

WIDTH, HEIGHT, LEFT, GROUND = 110, 80, 25, 60
out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)

def save(name, g, down=0, colours=COLOURS):
    rows = [[(0, 0, 0, 0)] * WIDTH for _ in range(HEIGHT)]
    for (x, y), ch in g.items():
        x, y = x + LEFT, y + GROUND + down
        if 0 <= x < WIDTH and 0 <= y < HEIGHT and ch != ".":
            rows[y][x] = colours[ch]
    write_png(out / f"tag-{name}.png", rows)

def plain(grid):
    return {(x, y): ch for y, row in enumerate(grid) for x, ch in enumerate(row) if ch != "."}

def paw(toe):
    """A front leg straight down, seen from the front: a round mitten with 2 short toe lines. The middle toe is out."""
    g = {}
    def leg(x, y):
        edge = min(x - 5, 18 - x)
        if y > -15 + (1 if x % 4 < 2 else 0): return "C"
        band = (-y) % 11
        return "n" if band < 2 and edge < 5 - band else "h" if x < 8 and band > 5 else "o"
    S.outlined_shape(g, "capsule", [[(12, -30), (12, -10)], [6.6, 6.8]], leg)
    for (x, y) in [k for k in g if k[1] < -28]: del g[(x, y)]
    for y in range(-60, -28):
        for x in range(5, 19): g[(x, y)] = "X" if x in (5, 18) else leg(x, y)
    S.outlined_shape(g, "ellipse", [12, -7.5, 9.4, 7.4], lambda x, y: "c" if y > -3 and (x < 6 or x > 17) else "C", lambda x, y: y < -10)
    if toe:
        S.outlined_shape(g, "ellipse", [12, -3.6 + toe, 3.5, 4], lambda x, y: "C", lambda x, y: y < -2)
    for y in range(-5, -1):
        g[(8, y)] = g[(15, y)] = "X"
    return g

def raised(reach):
    hunting, S.HUNTING_HEAD = S.HUNTING_HEAD, S.HEAD
    try:
        return S.gallop(((-1, 25.3), (2, 25.3), reach, (1, 25.3), 0, 0, 0, 0, 0, 0))
    finally:
        S.HUNTING_HEAD = hunting

for i, grid in enumerate(M.RUN): save(f"mouse-run-{i}", plain(grid), -len(grid), MOUSE)
save("mouse", plain(M.ALERT), -len(M.ALERT), MOUSE)
# Drawn bigger than the app's, not stretched, so its pixels match the cats'.
H.WIDTH, H.HEIGHT, H.CENTRE = 18, 16, 9
frames = [H.hole(8, 7)]
save("hole", plain(frames[-1]), -len(frames[-1]), MOUSE)
save("paw-1", paw(1))
save("raise", raised((13, 15)), -28)
def eyes(name, look, ears="back"):
    bare, full = B.face(B.NO_EYES, mouth=B.DASH, ears=ears), B.face(look, mouth=B.DASH, ears=ears)
    save(name, {k: v for k, v in full.items() if bare.get(k) != v}, -30)
eyes("eyes", B.HUNTING)
