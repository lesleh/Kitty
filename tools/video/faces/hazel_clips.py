#!/usr/bin/env python3
"""Animates the drawings in hazel.py as silent preview clips, with the app's own timings where it has them.

    python3 tools/video/faces/hazel_clips.py <out-dir> [clip ...]    facing-you, side-on, moods or excuse-me; all by default

These are for judging the movement, not for posting. They need ffmpeg.
"""
import math
import sys
from pathlib import Path

import clips
import faces as f
import hazel as z
from clips import FPS, eased, hold
from pixels import blank, stamp

# Her drawings go in beside Benjie's, with names of their own.
clips.SPRITES |= {f"hazel {name}{i}": g for name, frames in z.POSES.items() for i, g in enumerate(frames)}
clips.SPRITES |= {f"hazel {name}": g for name, g in z.FACES.items()}
clips.SPRITES |= {f"hazel {name}>{i}": g for name, steps in z.MOODS.items() for i, g in enumerate(steps)}
BLINK = [("slow-blink", .12)]


def film(path, shots, width, height, scale):
    clips.film(path, [(f"hazel {name}", x, y, pointer) for name, x, y, pointer in shots], width, height, scale,
               z.PALETTE)


def facing_you(path):
    """Her tail, swats, a wash, kneading, then she is picked up, dropped and not amused."""
    scale, width, height, lift = 18, 860, 1160, 380
    x, ground = (width - 34 * scale) // 2, height - 40 - 36 * scale
    shots = hold([("sit0", .6), ("sit3", .12), ("sit0", .4), *BLINK, ("sit1", .4), ("sit0", .4), ("sit2", .4),
                  ("sit0", .3), ("play", .4)], x, ground)
    for side, rest in (("left", .5), ("right", .4), ("left", .3)):
        for i, (seconds, lunge) in enumerate(zip((.08, .13, .08, .15, .12), (-1, -1, 2, 2, 0))):
            shots += hold([(f"swat-{side}{i}", seconds)], x + lunge * scale * (1 if side == "right" else -1), ground)
        shots += hold([("play", rest)], x, ground)
    shots += hold([*BLINK, ("sit0", .4)] + [(f"groom{i}", .22) for i in (0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2)]
                  + [("sit0", .4)] + [(f"knead{i % 2}", .3) for i in range(6)] + [("sit0", .4)], x, ground)

    def scruff(y):
        return x + 17.5 * scale, y + 6.5 * scale

    for n in range(27):
        away = (1 - n / 27) ** 2
        at = scruff(ground)
        shots.append(("sit0" if n < 14 else "excuse-me", x, ground, (at[0] + 300 * away, at[1] - 500 * away)))
    for n in range(round(3.4 * FPS)):  # a swing that dies away: the app works its own out from the cursor
        t = n / FPS
        y = round(ground - lift * eased(t / .4))
        size = min(1, t / .3) * math.exp(-t / 2)
        lean = max(-2, min(2, round(2.4 * size * math.sin(t * 5.2))))
        swing = max(-3, min(3, round(3.6 * size * math.sin(t * 5.2 - .6))))
        shots.append((f"dangle{(lean + 2) * 7 + swing + 3}", x, y, scruff(y)))
    let_go = scruff(ground - lift)
    n = 0
    while (y := ground - lift + 1440 * (n / FPS) ** 2) < ground:
        shots.append((f"fall{int(n / FPS / .12) % 2}", x, y, let_go))
        n += 1
    shots += hold([("crouch0", .15), ("crouch1", .15), ("excuse-me", 1.6), *BLINK, ("fed-up", .8)], x, ground, let_go)
    film(path, shots, width, height, scale)


def side_on(path):
    """A walk, a stretch, a pounce, the zoomies and a nap."""
    scale, width, height = 12, 1080, 560
    ground, off = height - 40 - 36 * scale, width + 400
    seated = 6 * scale  # her sitting frames are 12 columns narrower than the side-on ones
    shots = []

    def go(name, frames, every, x0, x1, speed):
        """speed is in sprite pixels a second."""
        length = abs(x1 - x0) / (speed * scale)
        flip = "<" if x1 < x0 else ""
        shots.extend((f"{name}{int(n / FPS / every) % frames}{flip}", round(x0 + (x1 - x0) * n / FPS / length),
                      ground, None) for n in range(round(length * FPS)))

    go("walk", 4, .15, -60, 330, 12)
    shots += hold([("sit0", .4)], 330 + seated, ground) + hold([("stretch0", 1.4)], 330, ground)
    shots += hold([*BLINK, ("sit0", .4)], 330 + seated, ground)
    go("walk", 4, .15, 330, 20, 12)
    shots += hold([("play", .5)], 20 + seated, ground)
    shots += hold([("pounce0", .2), ("pounce1", .13), ("pounce2", .3)]
                  + [(f"pounce{3 + i % 4}", .1) for i in range(14)], 20, ground)
    shots += [("leap0", 20 + 430 * n / 24, ground - 6 * scale * math.sin(math.pi * n / 24), None) for n in range(24)]
    shots += hold([("crouch1", .14), ("crouch0", .14)] * 2 + [("play", .4)], 450 + seated, ground)
    go("run", 2, .07, 450, width + 20, 42.5)
    shots += hold([("run0", .25)], off, ground)
    go("run", 2, .07, width + 20, -600, 42.5)
    shots += hold([("run0", .2)], off, ground)
    go("walk", 4, .15, -580, 260, 24)
    shots += hold([("sit0", .5), *BLINK, ("sit0", .3)], 260 + seated, ground)
    shots += hold([("sleep0", .8), ("sleep1", .8)] * 2, 260 + 4 * scale, ground)
    film(path, shots, width, height, scale)


def through(mood, seconds):
    """Into an expression by way of its in-betweens, a hold, and back out."""
    step = .12 if mood == "slow-blink" else .07
    into = [(f"{mood}>{i}", step) for i in range(len(z.MOODS[mood]) - 1)]
    return [*into, (mood, seconds), *into[::-1]]


def moods(path):
    steps = [("normal", .5)]
    for mood in z.MOODS:
        steps += [*through(mood, 1), ("normal", .5)]
    film(path, hold(steps, 40, 40), 800, 800, 20)


def excuse_me(path):
    """Benjie's brain cell logs off beside her. She glances, looks at you, and blinks slowly."""
    tongue = "dazed-tongue-long"
    his = [("normal", .6), *f.ANIMATIONS["brain-cell-logging-off"][:-3], (tongue, 3.4), ("dazed-tongue-swung", .18),
           (tongue, .8)]
    hers = [("normal", 2.3), *through("glance", 1.1), ("normal", .45), *through("excuse-me", 2.3), ("normal", .3),
            *through("slow-blink", .9), ("normal", .8)]
    his, hers = ([name for name, *_ in hold(steps, 0, 0)] for steps in (his, hers))
    longest = max(len(his), len(hers))
    shots = []
    for left, right in zip(his + his[-1:] * (longest - len(his)), hers + hers[-1:] * (longest - len(hers))):
        name = f"hazel {left} + {right}"
        if name not in clips.SPRITES:
            both = blank(74, 38)
            stamp(both, f.FACES[left], 1, 6)
            stamp(both, clips.SPRITES[f"hazel {right}"], 36, 2)
            clips.SPRITES[name] = both
        shots.append((f"{left} + {right}", 59, 90, None))
    film(path, shots, 1080, 660, 13)


CLIPS = {"facing-you": facing_you, "side-on": side_on, "moods": moods, "excuse-me": excuse_me}


def main():
    wanted = sys.argv[2:] or list(CLIPS)
    if len(sys.argv) < 2 or sys.argv[1].startswith("-") or not set(wanted) <= set(CLIPS):
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name in wanted:
        CLIPS[name](out / f"{name}.mp4")


if __name__ == "__main__":
    main()
