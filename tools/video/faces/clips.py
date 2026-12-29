#!/usr/bin/env python3
"""Animates the drawings in poses.py as silent preview clips, with the app's own timings and speeds where it has them.

    python3 tools/video/faces/clips.py <out-dir> [clip ...]    gaze, hunt, facing-you, side-on or moods; all by default

These are for judging the movement, not for posting. They need ffmpeg.
"""
import math
import subprocess
import sys
from pathlib import Path

import faces as f
import poses as p
from cat.benjie import DASH, FRAME, OH, SCARED, SCRUFF, face, framed
from pixels import to_rgba

FPS = 60
BACKGROUND = (116, 146, 158)
BLINK = [("half", .05), ("shut", .08), ("half", .05)]
SPRITES = {
    "ahead": framed(face()), "half": framed(face(f.half)), "shut": framed(face(f.shut)),
    "shut-flat": framed(face(f.shut, mouth=DASH)), "scared": framed(face(SCARED, mouth=OH)),
}
SPRITES |= {f"{name}{i}": g for name, frames in p.POSES.items() for i, g in enumerate(frames)}
SPRITES |= {f"look {name}": g for name, g in p.GAZE.items()} | p.EXTRAS
SPRITES |= {f"{name}>{i}": g for name, steps in p.MOODS.items() for i, g in enumerate(steps)}
WIDTH, HEIGHT = FRAME
MARGIN = 12  # the columns to the left of his frame's middle 32, which is about where he is when he sits
HUNTING, SULKING = "hunting>1", "fed-up>1"


def cursor(scale=4):
    """The macOS arrow as pixels. It is always smooth, so it is drawn with soft edges."""
    points = [(0, 0), (0, 17), (3.9, 13.2), (6.6, 19.4), (9.4, 18.2), (6.8, 12.2), (12.2, 12.2)]
    sides = list(zip(points, points[1:] + points[:1]))

    def inside(x, y):
        return sum((b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a for (a, b), (c, d) in sides) % 2

    def distance(x, y):
        def to(a, b, c, d):
            along = ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2)
            along = max(0, min(1, along))
            return math.hypot(x - a - along * (c - a), y - b - along * (d - b))
        return min(to(a, b, c, d) for (a, b), (c, d) in sides)

    def pixel(i, j):
        black = white = 0
        for n in range(9):
            x, y = (i + (n % 3 + .5) / 3) / scale - 1.2, (j + (n // 3 + .5) / 3) / scale - 1.2
            if inside(x, y):
                black += 1
            elif distance(x, y) < 1:
                white += 1
        shown = black + white
        return (255 * white // shown,) * 3 + (255 * shown // 9,) if shown else (0, 0, 0, 0)

    return [[pixel(i, j) for i in range(15 * scale)] for j in range(23 * scale)]


def film(path, shots, width, height, scale, palette=f.PALETTE):
    """Writes a clip from one (sprite name, x, y, cursor point or None) for each frame. A name ending in "<" is
    flipped to face left."""
    ffmpeg = subprocess.Popen([
        "ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{width}x{height}",
        "-r", str(FPS), "-i", "-", "-vf", "format=yuv420p", "-c:v", "libx264", "-crf", "14", "-movflags", "+faststart",
        str(path)], stdin=subprocess.PIPE)
    empty = bytes(BACKGROUND) * width
    sprites, arrow = {}, cursor()

    def over(colour, under):
        r, g, b, a = colour
        return bytes((c * a + u * (255 - a)) // 255 for c, u in zip((r, g, b), under))

    for name, x, y, pointer in shots:
        if name not in sprites:
            g = SPRITES[name.rstrip("<")]
            sprites[name] = to_rgba([r[::-1] for r in g] if name.endswith("<") else g, palette)
        x, y = round(x), round(y)
        rows = [empty] * height
        for j, colours in enumerate(sprites[name]):
            row = bytearray(empty)
            for i, colour in enumerate(colours):
                left, right = max(0, x + i * scale), min(width, x + (i + 1) * scale)
                if colour[3] and left < right:
                    row[left * 3:right * 3] = over(colour, BACKGROUND) * (right - left)
            for at in range(max(0, y + j * scale), min(height, y + (j + 1) * scale)):
                rows[at] = row
        if pointer:
            px, py = round(pointer[0]), round(pointer[1])
            for j, colours in enumerate(arrow):
                if 0 <= py + j < height:
                    row = rows[py + j] = bytearray(rows[py + j])
                    for i, colour in enumerate(colours, px):
                        if colour[3] and 0 <= i < width:
                            row[i * 3:i * 3 + 3] = over(colour, row[i * 3:i * 3 + 3])
        ffmpeg.stdin.write(b"".join(rows))
    ffmpeg.stdin.close()
    if ffmpeg.wait():
        sys.exit(f"ffmpeg could not write {path}")


def hold(steps, x, y, pointer=None):
    return [(name, x, y, pointer) for name, seconds in steps for _ in range(round(seconds * FPS))]


def eased(u):
    u = max(0, min(1, u))
    return u * u * (3 - 2 * u)


def gaze(path):
    """The cursor comes off his face, goes once round and comes back."""
    scale, length, shots = 20, 8, []
    for n in range(length * FPS):
        t = n / FPS
        out = 400 * min(1, max(0, t - .6) / .7, max(0, length - .5 - t) / .7)
        angle = -math.pi / 2 + 2 * math.pi * max(0, min(1, (t - 1.3) / 5.5))
        dx, dy = math.cos(angle), math.sin(angle)
        # The app's own slices: sin(22.5 degrees) either side of each direction.
        x, y = ((d > .38) - (d < -.38) if out >= 120 else 0 for d in (dx, dy))
        name = f"look {p.NAMES[0][x]}-{p.NAMES[1][y]}"
        shots.append((name, 540 - WIDTH * scale // 2, 20, (540 + out * dx, 20 + 24 * scale + out * dy)))
    film(path, shots, 1080, 1080, scale)


def hunt(path):
    """He spots the cursor, crouches, wiggles (longer than in the app), leaps and lands."""
    scale, width, height = 13, 1080, 640
    ground, start = height - 60 - HEIGHT * scale, 40 - MARGIN * scale
    end = width - (32 + MARGIN) * scale - 130
    parked = 950, height - 60 - 9 * scale
    shots = hold([("ahead", .5), ("look right-middle", .9), ("half", .05), (HUNTING, .55), ("pounce0", .2),
                  ("pounce1", .13), ("pounce2", .3)] + [(f"pounce{3 + i % 4}", .1) for i in range(14)], start, ground)
    for n, (name, x, y, _) in enumerate(shots):
        u = eased((n / FPS - .35) / .6)
        shots[n] = name, x, y, (1180 + (parked[0] - 1180) * u, 300 + (parked[1] - 300) * u)
    leap = round(.4 * FPS)
    for n in range(leap):
        u = n / leap
        shots.append(("leap0", start + (end - start) * u, ground - 6 * scale * math.sin(math.pi * u), parked))
    after = len(shots)
    shots += hold([("crouch1", .14), ("crouch0", .14)] * 5 + [(HUNTING, .6), *BLINK, ("ahead", .6)], end, ground)
    for n in range(after, len(shots)):  # the cursor gets away
        t = (n - after) / FPS
        shots[n] = *shots[n][:3], (parked[0] + 900 * t, parked[1] - 260 * t)
    film(path, shots, width, height, scale)


def facing_you(path):
    """An ear flick, a yawn, swats, a wash, kneading, then he is picked up, dropped and sulks."""
    scale, width, height, lift = 20, 900, 1300, 400
    x, ground = (width - WIDTH * scale) // 2, height - 50 - HEIGHT * scale
    shots = hold([("sit0", .6), ("sit3", .12), ("sit0", .4), *BLINK, ("sit0", .3), ("yawn>0", .25), ("yawn>1", .9),
                  ("yawn>0", .2), *BLINK, ("sit0", .3), (HUNTING, .5)], x, ground)
    for side, rest in (("left", .5), ("right", .4), ("left", .3)):
        for i, (seconds, lunge) in enumerate(zip((.08, .13, .08, .15, .12), (-1, -1, 2, 2, 0))):
            shots += hold([(f"swat-{side}{i}", seconds)], x + lunge * scale * (1 if side == "right" else -1), ground)
        shots += hold([(HUNTING, rest)], x, ground)
    shots += hold([*BLINK, ("sit0", .4)] + [(f"groom{i}", .22) for i in (0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2)]
                  + [("sit0", .4)] + [(f"knead{i % 2}", .3) for i in range(6)] + [("sit0", .4)], x, ground)

    def scruff(y, below=0):
        return x + (SCRUFF[0] + .5) * scale, y + (SCRUFF[1] + below) * scale

    reach = 10  # his head is this much lower when he sits than when he hangs
    for n in range(27):
        away = (1 - n / 27) ** 2
        at = scruff(ground, reach)
        shots.append(("sit0" if n < 14 else "scared", x, ground, (at[0] + 300 * away, at[1] - 500 * away)))
    for n in range(round(3.4 * FPS)):  # a swing that dies away: the app works its own out from the cursor
        t = n / FPS
        y = round(ground - lift * eased(t / .4))
        size = min(1, t / .3) * math.exp(-t / 2)
        lean = max(-2, min(2, round(2.4 * size * math.sin(t * 5.2))))
        swing = max(-3, min(3, round(3.6 * size * math.sin(t * 5.2 - .6))))
        shots.append((f"dangle{(lean + 2) * 7 + swing + 3}", x, y, scruff(y, reach * max(0, 1 - t / .12))))
    let_go = scruff(ground - lift)
    n = 0
    while (y := ground - lift + 1440 * (n / FPS) ** 2) < ground:
        shots.append((f"fall{int(n / FPS / .12) % 2}", x, y, let_go))
        n += 1
    shots += hold([("crouch0", .15), ("crouch1", .15), (SULKING, 1.6), ("shut-flat", .12), (SULKING, .6)], x, ground,
                  let_go)
    film(path, shots, width, height, scale)


def side_on(path):
    """A walk, a stretch, the zoomies, and a walk back."""
    scale, width, height = 12, 1080, 520
    ground, off = height - 50 - HEIGHT * scale, width + 400
    shots = []

    def go(name, frames, every, x0, x1, speed):
        """speed is in sprite pixels a second: 10 walking and 42.5 running, as in the app."""
        length = abs(x1 - x0) / (speed * scale)
        x0, x1 = x0 - MARGIN * scale, x1 - MARGIN * scale
        flip = "<" if x1 < x0 else ""
        shots.extend((f"{name}{int(n / FPS / every) % frames}{flip}", round(x0 + (x1 - x0) * n / FPS / length),
                      ground, None) for n in range(round(length * FPS)))

    go("walk", 8, .125, 60, 480, 10)
    shots += hold([("ahead", .3), ("stretch0", 1.6), *BLINK, ("ahead", .7), (HUNTING, .6)], 480 - MARGIN * scale, ground)
    go("run", 6, .055, 480, width + 20, 42.5)
    shots += hold([("run0", .25)], off, ground)
    go("run", 6, .055, width + 20, -400, 42.5)
    shots += hold([("run0", .25)], off, ground)
    go("run", 6, .055, -400, 340, 42.5)
    shots += hold([(HUNTING, .5), *BLINK, ("ahead", .3)], 340 - MARGIN * scale, ground)
    go("walk", 8, .125, 340, 180, 10)
    shots += hold([("ahead", .7)], 180 - MARGIN * scale, ground)
    film(path, shots, width, height, scale)


def moods(path):
    """He peeks, wakes and yawns, then goes through every mood by way of its in-betweens."""
    steps = [("sleep0", .8), ("sleep1", .8), ("sleep0", .8), ("asleep-one-eye-open", .9), ("sleep0", .5),
             ("sleep1", .4), ("waking", .5), ("shut", .1), ("half", .3)]
    for mood, drawings in p.MOODS.items():
        into = [(f"{mood}>{i}", .07) for i in range(len(drawings) - 1)]
        steps += [("ahead", .55), *into, (f"{mood}>{len(into)}", 1.1), *into[::-1]]
    film(path, hold(steps + [("ahead", .5), *BLINK, ("ahead", .6)], 400 - WIDTH * 11, 752 - HEIGHT * 22), 800, 800, 22)


CLIPS = {"gaze": gaze, "hunt": hunt, "facing-you": facing_you, "side-on": side_on, "moods": moods}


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
