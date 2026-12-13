#!/usr/bin/env python3
"""Draws the sprites for the planet video that the app does not have: pixel grass, ginger low in the grass with
his ears flattening, the wiggle before the pounce, a gallop and a skid, and the eye close-ups.

    python3 tools/video/stages/planet.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye. The prowl and the eye
close-ups come from the catman video's script, so the two films match.
"""
import math
import sys
from contextlib import contextmanager
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import catman  # noqa: E402
from catman import NARROW_FAR, NARROW_NEAR, WIDE_FAR, WIDE_NEAR, ginger_eye, ginger_eyes, ginger_side  # noqa: E402
from catman import preview, prowl_spec  # noqa: E402
from cat import coat as coats  # noqa: E402
from cat import walking  # noqa: E402
from pixels import blank, png_bytes, to_rgba  # noqa: E402

PALETTE = dict(catman.CLOSE) | {
    "1": (170, 214, 96, 255),  # grass: lit tips
    "2": (104, 168, 64, 255),  # grass
    "3": (58, 116, 50, 255),  # grass: shadow
    "4": (30, 66, 38, 255),  # grass: roots
}


@contextmanager
def flattened_ears(amount):
    """Ears swung back and down by `amount`, from 0 (pricked) to 1 (flat), while drawing a side-on cat."""
    original = coats.ear

    def ear(triangle, coat):
        (ax, ay), (tx, ty), (cx, cy) = triangle
        # The back ear swings further than the front one, as it does when a cat flattens them.
        back = tx < 22
        tip = (tx - (5 if back else 3.5) * amount, ty + (4.5 if back else 4) * amount)
        return original([(ax, ay), tip, (cx, cy)], coat)

    coats.ear = ear
    try:
        yield
    finally:
        coats.ear = original


def low_spec(eyes=(NARROW_NEAR, NARROW_FAR)):
    """Flat in the grass, legs folded under, only the head and back showing above a low tuft."""
    return dict(
        body=([(6.0, 25.6), (17.0, 25.9)], [4.2, 4.0]),
        head=(1, 9),
        legs=[("farfront", (19.5, 27.5), (23.0, 29.3), "furdark"), ("farback", (8.5, 27.5), (11.0, 29.3), "furdark"),
              ("nearback", (6.5, 27.5), (9.5, 29.3), "fur"), ("nearfront", (17.5, 27.5), (21.5, 29.3), "fur")],
        tail=([(3.0, 26.0), (1.2, 27.8), (1.4, 29.3)], [1.7, 1.6, 1.4]),
        eyes=eyes,
        saddle=(11.5, 23.0), hips=(6, 23.0),
    )


def wiggle_spec(frame):
    """The wiggle: chest down, back end up, the hips shuffling side to side and the tail tip flicking."""
    shift = [-0.8, 0.0, 0.8, 0.0][frame]
    lift = [0.0, -0.6, 0.0, -0.6][frame]
    flick = [(1.2, 14.0), (0.6, 12.6), (1.4, 13.4), (0.8, 12.2)][frame]
    return dict(
        body=([(7.0 + shift, 19.6 + lift), (17.0, 25.6)], [4.4, 4.0]),
        head=(1, 9),
        legs=[("farfront", (19.5, 27.0), (23.0, 29.3), "furdark"),
              ("farback", (9.0 + shift, 22.5), (10.0 + shift / 2, 29.3), "furdark"),
              ("nearback", (7.5 + shift, 23.0), (8.5 + shift / 2, 29.3), "fur"),
              ("nearfront", (17.5, 27.0), (21.5, 29.3), "fur")],
        tail=([(3.5 + shift, 18.8 + lift), (1.6, 17.6), flick], [1.7, 1.6, 1.4]),
        eyes=(WIDE_NEAR, WIDE_FAR),
        saddle=(12.0 + shift / 2, 19.0), hips=(7 + shift, 17.0),
    )


def gallop_spec(frame):
    """2 frames of a gallop: gathered, all four feet under him, then stretched out, both touching down."""
    if frame == 0:
        return dict(
            body=([(7.0, 19.8), (17.5, 20.4)], [4.6, 4.2]),
            head=(1, 2),
            legs=[("farfront", (19.0, 22.5), (15.5, 27.5), "furdark"), ("farback", (8.5, 22.5), (14.0, 27.0), "furdark"),
                  ("nearback", (7.0, 23.0), (12.5, 28.0), "fur"), ("nearfront", (17.5, 23.0), (14.0, 28.5), "fur")],
            tail=([(3.5, 18.0), (1.4, 15.5), (1.2, 12.0)], [1.7, 1.6, 1.5]),
            eyes=(walking.NEAR_EYE, walking.FAR_EYE),
            saddle=(12.0, 17.5), hips=(6.5, 17.5),
        )
    return dict(
        body=([(5.0, 21.0), (19.0, 21.5)], [4.4, 4.2]),
        head=(2, 3),
        legs=[("farfront", (20.0, 24.0), (30.0, 28.0), "furdark"), ("farback", (7.5, 24.0), (1.5, 28.0), "furdark"),
              ("nearback", (6.5, 24.5), (0.8, 29.3), "fur"), ("nearfront", (19.0, 24.5), (28.5, 29.3), "fur")],
        tail=([(3.0, 19.5), (1.0, 18.0), (0.8, 15.0)], [1.7, 1.6, 1.5]),
        eyes=(walking.NEAR_EYE, walking.FAR_EYE),
        saddle=(12.0, 19.0), hips=(5.0, 20.0),
    )


def skid_spec():
    """Braking hard: front legs braced out ahead, back end sinking, leaning back, eyes wide."""
    return dict(
        body=([(7.0, 23.0), (17.0, 22.6)], [4.4, 4.0]),
        head=(-1, 1),
        legs=[("farfront", (19.0, 25.0), (28.5, 29.3), "furdark"), ("farback", (9.0, 25.5), (12.5, 29.3), "furdark"),
              ("nearback", (7.5, 26.0), (10.0, 29.3), "fur"), ("nearfront", (17.5, 25.5), (27.0, 29.3), "fur")],
        tail=([(3.5, 21.0), (1.6, 15.5), (2.4, 10.5), (4.6, 8.0)], [1.8, 1.7, 1.6, 1.5]),
        eyes=(WIDE_NEAR, WIDE_FAR),
        saddle=(12.0, 19.5), hips=(6.5, 20.0),
    )


def grass(seed, tall):
    """A strip of pixel grass, 64 by 16, for laying along the Dock. Blades lean and sway by `seed`, and `tall` sets
    how high the tallest reach."""
    w, h = 64, 16
    g = blank(w, h)
    for x in range(w):
        r = (math.sin(x * 12.9898 + 4.1) * 43758.5453) % 1
        height = int(tall * (0.45 + 0.55 * ((math.sin(x * 0.7) * 0.5 + 0.5) * 0.5 + r * 0.5)))
        lean = math.sin(seed + x * 0.35) * 0.18
        for i in range(height):
            y = h - 1 - i
            bx = int(round(x + lean * i))
            if not 0 <= bx < w:
                continue
            u = i / max(1, height - 1)
            g[y][bx] = "4" if i == 0 else "1" if u > 0.8 else "2" if u > 0.35 else "3"
    return g


def sprites():
    out = {}
    for frame in range(4):
        out[f"planet-stalk-{frame}"] = ginger_side(prowl_spec(frame))
        out[f"planet-wiggle-{frame}"] = ginger_side(wiggle_spec(frame))
    out["planet-low"] = ginger_side(low_spec())
    out["planet-low-wide"] = ginger_side(low_spec((WIDE_NEAR, WIDE_FAR)))
    for i, amount in ((1, 0.5), (2, 1.0)):
        with flattened_ears(amount):
            out[f"planet-low-flat-{i}"] = ginger_side(low_spec((WIDE_NEAR, WIDE_FAR)))
    with flattened_ears(1.0):
        out["planet-skid"] = ginger_side(skid_spec())
        out["planet-gallop-0"] = ginger_side(gallop_spec(0))
        out["planet-gallop-1"] = ginger_side(gallop_spec(1))
    for frame in range(2):
        out[f"planet-grass-back-{frame}"] = grass(frame * 1.3, 13)
        out[f"planet-grass-front-{frame}"] = grass(2.1 + frame * 1.3, 10)
    out["planet-eye-shut"] = ginger_eye(0)
    out["planet-eye-half"] = ginger_eye(0.45)
    out["planet-eye-open"] = ginger_eye()
    out["planet-eyes-narrow"] = ginger_eyes(0.5, 1.2)
    out["planet-eyes-wide"] = ginger_eyes(1.0, -6.5)
    return out


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {name: to_rgba(g, PALETTE) for name, g in sprites().items()}
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        preview(list(drawn.values()), Path(sys.argv[2]))


if __name__ == "__main__":
    main()
