#!/usr/bin/env python3
"""Draws what the anvil video needs that the app does not have: the anvil, the loose rope that flops over it, and Benjie
side on, leaping, climbing and swatting, with the in-between poses that keep him smooth at 60 frames a second.

    python3 tools/video/stages/anvil.py <out-dir>

Each clip is a run of anvil-<clip>-<n>.png, at the clip's own rate from CLIPS. Its clock starts where AnvilCue in the
video's Swift file starts the clip, so the times in ARM and `flight` match the beats there. The climb comes in 2
halves, near and far, because the rope goes between them. They are only for the video, so they stay out of the app's
asset catalog.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat, dangling, sitting, walking  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import blank, grid, outlined, png_bytes, stamp, to_rgba  # noqa: E402
from shapes import Canvas  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (222, 190, 132, 255),  # rope
    "2": (168, 126, 78, 255),  # rope, its twist
    "4": (150, 158, 178, 255),  # iron, lit
    "5": (98, 106, 130, 255),  # iron
    "6": (66, 70, 94, 255),  # iron, shadow
    "7": (208, 216, 230, 255),  # iron, its top edge
    "8": (44, 44, 64, 255),  # the square hole
}


# Timing


def ease(v):
    k = max(0.0, min(1.0, v))
    return k * k * (3 - 2 * k)


def lerp(a, b, k):
    return a + (b - a) * k


def mix(a, b, k):
    """Any 2 poses, blended number by number."""
    if isinstance(a, dict):
        return {name: mix(a.get(name, 0), b.get(name, 0), k) for name in {**a, **b}}
    if isinstance(a, (int, float)):
        return lerp(a, b, k)
    if isinstance(a, (list, tuple)):
        return type(a)(mix(x, y, k) for x, y in zip(a, b))
    return a


def keyed(keys, t):
    """The value at `t` from (time, value) keys, eased between them."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t < t1:
            return mix(a, b, ease((t - t0) / (t1 - t0)))
    return keys[-1][1]


def clean(g):
    """Without the soft shadow the app's cats have under them."""
    return [["." if c == "_" else c for c in row] for row in g]


def flipped(g):
    return [row[::-1] for row in g]


# Props


def inside(x, y, points):
    hit = False
    for i, (x1, y1) in enumerate(points):
        x2, y2 = points[i - 1]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


# A flat top with a square heel on the right, a horn to the left, a narrow waist and a wide foot.
ANVIL = [(0, 3), (5, 1.6), (13, 1), (52, 1), (52, 9), (42, 11), (37, 15), (36, 19), (40, 23), (46, 25), (46, 30),
         (10, 30), (10, 25), (16, 23), (20, 19), (19, 15), (14, 11), (6, 7.5)]

KNOT = grid("""
..XXXXX..
.X11211X.
X1121121X
X2112112X
.X12112X.
..XXXXX..
""")


def iron(x, y):
    if y <= 2:
        return "7"
    if y <= 4:
        return "4"
    if y >= 27 or x > 46 or (11 <= y <= 24 and x > 31):
        return "6"
    if y in (25, 26) or (11 <= y <= 24 and x < 24):
        return "4"
    return "6" if y in (9, 10) else "5"


def anvil():
    """The anvil, 56 by 38, with the rope brought round its middle and knotted on top."""
    g = [[iron(x, y) if inside(x + .5, y + .5, ANVIL) else "." for x in range(54)] for y in range(31)]
    stamp(g, ["88", "88"], 44, 5)
    for x, y in ((30, 14), (31, 15), (26, 20), (16, 6), (17, 6), (35, 7)):
        g[y][x] = "4"
    out = stamp(blank(56, 38), outlined(g), 0, 5)
    for y in range(28):
        for i in range(5):
            if out[y + 6][26 + i] != ".":
                out[y + 6][26 + i] = "X" if i in (0, 4) else "2" if (i + y) % 4 == 0 else "1"
    return stamp(out, KNOT, 24, 1)


# Where the loose rope starts in the anvil video's sprite grid, and how far above the anvil its frames begin.
LOOSE_X, LOOSE_UP, LOOSE_TALL = 52, 46, 76


def loose(b):
    """The cut end of the rope: it stands above the knot, then flops over the anvil's right side and stays."""
    way = [(60, 1), (62, -1), (68, 3), (82, 3), (87.5, 7), (88.5, 23)]

    def resting(s):
        for (x0, y0), (x1, y1) in zip(way, way[1:]):
            n = math.hypot(x1 - x0, y1 - y0)
            if s <= n:
                return x0 + (x1 - x0) * s / n, y0 + (y1 - y0) * s / n
            s -= n
        return way[-1]

    points = []
    for q in range(83):
        s = q / 2
        k = ease((b - .02 - (1 - s / 41) * .06) / .26)
        x, y = resting(s)
        lift = math.sin(math.pi * k) * s / 41
        points.append((lerp(60.5, x, k) + 7 * lift, lerp(1 - s, y, k) - 6 * lift, s))
    g = blank(46, LOOSE_TALL)
    for j in range(LOOSE_TALL):
        for i in range(46):
            x, y = LOOSE_X + i + .5, j - LOOSE_UP + .5
            d, s, side = min((math.hypot(x - px, y - py), s, x - px + y - py) for px, py, s in points)
            nicked = abs(s - 21) < 1.2 and d > .6  # the first cut still shows
            if d > 2.5 or (nicked and d > 1.6):
                continue
            g[j][i] = "X" if d > 1.6 or nicked else "2" if math.floor(s + side) % 4 == 0 else "1"
    return g


def smear():
    """The sweep of a paw over his head, for the frames where it is too fast to see."""
    g = blank(40, 26)
    for y in range(4, 26):
        for x in range(40):
            dx, dy = (x + .5 - 20) / 16.5, (y + .5 - 22) / 14.5
            k = 1 - math.atan2(-dy, dx) / math.pi  # 0 at the back, 1 at the front
            if dy < .15 and .42 < k <= .97 and 1 - .3 * (k - .4) < math.hypot(dx, dy) < 1.03:
                g[y][x] = "w"
    return g


# The leap to the left edge, and off it


def running(spec):
    return clean(walking.side(dict(spec, head=tuple(round(v) for v in spec["head"]))))


def braced(d):
    """Back feet flat on the left edge, squashed `d` towards it, head up and looking right."""
    return dict(
        body=([(8.5 - d, 23.5), (15 - d, 20.5)], [5.0, 4.6]), head=(-3 - d, 1),
        legs=[("farfront", (18 - d, 23), (25 - d, 23.5), "furdark"), ("farback", (8 - d, 21), (1.6, 17.5), "furdark"),
              ("nearback", (8 - d, 25), (1.6, 27.5), "fur"), ("nearfront", (16 - d, 24.5), (22.5 - d, 26.5), "fur")],
        tail=([(7 - d, 27), (8.5 - d, 30), (12 - d, 30.4)], [1.7, 1.6, 1.4]),
        eyes=(walking.NEAR_EYE, walking.FAR_EYE), saddle=(11 - d, 19), hips=(7, 22), ears=0.5)


def flight(u):
    """`u` seconds after he jumps: over to the edge by 0.5, off it at 0.66, and at the rope by 1."""
    gather, leap = walking.GALLOP[0], walking.LEAP
    if u < .5:
        v = u / .5
        return flipped(running(mix(gather, leap, ease(v / .35)) if v < .7 else mix(leap, gather, ease((v - .7) / .3))))
    if u < .66:
        return running(braced(2.6 * math.sin(math.pi * (u - .5) / .16)))
    return running(mix(braced(0), leap, ease((u - .66) / .34 / .3)))


# The climb

WIDE, TALL = 40, 52


def climbing(p):
    """Side on, holding a rope that runs down columns 26 to 30. Returns what is behind the rope, and what is in front."""
    hx, hy = round(p["head"][0]), round(p["head"][1])
    (rx, ry), (fx, fy) = p["body"]
    c = Canvas(WIDE, TALL)
    c.capsule("farfront", [(fx + 3, fy), p["ff"]], [2.0, 1.7], ramp="furdark")
    c.capsule("farback", [(rx + 3, ry), p["fb"]], [2.1, 1.7], ramp="furdark")
    wag = p["wag"]
    c.capsule("tail", [(rx - 2, ry + 2), (rx - 6.5, ry + 6.5), (rx - 10 + wag * .5, ry + 4), (rx - 10 + wag, ry - 2)],
              [1.8, 1.7, 1.6, 1.5])
    c.capsule("body", p["body"], [6.0, 5.4])
    knee = ((rx + p["nb"][0]) / 2, max(ry, p["nb"][1]) + 1)
    c.capsule("nearback", [(rx + 1, ry + 1), knee, p["nb"]], [2.6, 2.1, 1.8])
    # A swatting arm goes behind his head, and a climbing one in front.
    if p["swat"]:
        c.capsule("nearfront", [(fx + 1, fy + 1)] + p["arm"], [2.2, 2.1, 2.0])
    c.ellipse("head", 22 + hx, 14.5 + hy, 8.5, 7.3)
    for ear in ([(14.2, 12), (15.2, 3.5), (20.5, 8.2)], [(23.5, 7.8), (28.5, 3), (29.8, 11)]):
        c.poly("head", [(x + hx, y + hy) for x, y in ear])
    if not p["swat"]:
        c.capsule("nearfront", [(fx + 3, fy + .5)] + p["arm"], [2.2, 2.1, 2.0])
    g = c.render()

    for x, y, ch in ((16, 7, "P"), (16, 8, "P"), (17, 8, "p"), (16, 9, "C"), (27, 6, "P"), (27, 7, "p"), (26, 7, "P")):
        g[y + hy][x + hx] = ch
    for sprite, x, y in ((walking.NEAR_EYE, 18, 11), (walking.FAR_EYE, 25, 11), (walking.MUZZLE, 23, 16)):
        for j, row in enumerate(sprite):
            for i, ch in enumerate(row):
                if ch != "." and c.part[y + hy + j][x + hx + i] == "head":
                    g[y + hy + j][x + hx + i] = ch
    for x, y in ((21, 8), (22, 9), (23, 8)):
        if g[y + hy][x + hx] in "HOM":
            g[y + hy][x + hx] = "T"
    for y in range(TALL):
        for x in range(WIDE):
            if g[y][x] in "HOM":
                stripe = c.part[y][x] == "body" and y % 4 < 2 and x < rx - 1
                if stripe or (c.part[y][x] == "tail" and (x + y) % 5 < 2):
                    g[y][x] = "T"
    coat.recolour(g, c.part, [
        coat.patch("head", 26.5 + hx, 18.6 + hy, 4.6, 3.2, coat.WHITE),
        coat.patch("body", fx + 4, (fy + ry) / 2, 3.4, 9, coat.WHITE),
        coat.whole("nearfront", coat.WHITE), coat.whole("nearback", coat.WHITE),
        coat.whole("farfront", coat.WHITE_SHADED), coat.whole("farback", coat.WHITE_SHADED),
    ], base=coat.LIGHT_GINGER)

    px, py = p["arm"][-1]
    for y in range(TALL):
        for x in range(WIDE):
            for name, (ex, ey) in (("nearfront", (px, py)), ("nearback", p["nb"])):
                if c.part[y][x] == name and g[y][x] != "X" and (x + .5 - ex) ** 2 + (y + .5 - ey) ** 2 <= 2.7:
                    g[y][x] = "C"
            if p["claws"] and c.part[y][x] == "nearfront" and g[y][x] == "X" and x + .5 - px > .6 \
                    and abs(y + .5 - py) < 1.6:
                g[y][x] = "W"
                if x + 1 < WIDE and g[y][x + 1] == ".":
                    g[y][x + 1] = "X"
    behind = {"farback", "tail"} | (set() if p["swat"] else {"farfront"})
    return [[[ch if (part in behind) == far else "." for ch, part in zip(row, parts)] for row, parts in zip(g, c.part)]
            for far in (True, False)]


# The swatting arm, as its elbow and paw, and how far he leans. Times are from the jump. The paw lands at 2.5 and 3,
# which both miss, then at 3.75 and 4, which knock the blades shut.
GRIP = ([(24.5, 31.5), (28, 32)], 0)
WIND = ([(9, 27), (4.6, 19)], -1.6)
HIT = ([(27, 23), (35, 17.5)], 1.4)
PAST = ([(28, 28.5), (34, 28)], 1.2)
ARM = [(2.22, GRIP), (2.42, WIND), (2.45, WIND), (2.5, HIT), (2.6, PAST), (2.68, PAST), (2.9, WIND), (2.95, WIND),
       (3.0, HIT), (3.08, PAST), (3.11, PAST), (3.2, GRIP), (3.56, GRIP), (3.67, WIND), (3.69, WIND), (3.733, HIT),
       (3.8, PAST), (3.9, WIND), (3.95, WIND), (3.995, HIT)]
CLAWS = [(2.485, 2.56), (2.985, 3.06), (3.72, 3.79), (3.985, 9)]


def climb(a):
    """On the rope, `a` seconds after he grabs it, 1 second after the jump: he lands flat out, his back end swings in,
    he pulls himself up twice, then swats. His paws stay put on the rope, as `anvilClimbTop` moves the whole sprite."""
    u = a + 1
    far_paw, near_paw, near_foot, far_foot, rear = 27, 32, 40, 37, (17.5, 38)
    head = 10
    if a < .28:
        k = ease(a / .28)
        rear = mix((10, 32.5), rear, k)
        feet = mix((6, 40), (28, near_foot), k), mix((9, 38), (28.5, far_foot), k)
        if keyed([(0, 32), (.13, 41), (.28, 38)], a) > 39:
            head = 11
    else:
        if a < 1.23:
            c = min(1.9999, (a - .28) / .95 * 2)
            second, f = c >= 1, c % 1
            pull = 7 * ease((f - .45) / .55)
            far_paw = 27 - 7 * ease(f / .28) + pull
            near_paw = (39 if second else 32) - 7 * ease((f - .16) / .29) * second + pull
            near_foot += pull + (7 * (1 - ease(f / .3)) if second else 0)
            far_foot += pull + (7 * (1 - ease((f - .1) / .3)) if second else 0)
        else:
            d = a - 1.2
            near_foot += 7 * (1 - ease(d / .15))
            far_foot += 7 * (1 - ease((d - .05) / .15))
            far_paw = 27 + 5 * ease(d / .18)
            near_paw = 32 + 7 * (1 - ease(d / .05))
        feet = (28, near_foot), (28.5, far_foot)
    arm, lean = keyed(ARM, u)
    swat = u > 2.23 and not 3.2 <= u <= 3.56
    if not swat:
        w = max(0, min(1, (31 - near_paw) / 6))
        arm = [mix((24.5, near_paw - .5), (27, 26.5), w), (28, near_paw)]
    return climbing(dict(
        ff=(28.5, far_paw), nb=feet[0], fb=feet[1], body=[rear, (18.5 + lean * .7, 29)], head=(-3 + lean, head),
        wag=2.2 * math.sin(u * 7), arm=arm, swat=swat, claws=any(t0 < u < t1 for t0, t1 in CLAWS)))


# The rest


def windup(a):
    """The app's own wiggle before a pounce, facing the edge he is about to jump at."""
    return flipped(clean(walking.side(walking.POUNCE[1] if a < .05 else walking.POUNCE[3 + int((a - .05) / .034) % 4])))


def fall(a):
    """The app's 2 falling frames, and everything between them. He watches the scissors until the anvil goes."""
    front, back = mix(*dangling.FALL_SPREADS, .5 - .5 * math.cos(math.pi * a / .12))
    flick = .5 - .5 * math.cos(math.pi * a / .12)
    shoulders, hips = ((13.2, 19.6), (18.8, 19.6)), ((12.6, 26.2), (19.4, 26.2))
    hang = dangling.hanging
    g = clean(dangling.drawn(
        "ginger", (16, 22.6), body_size=(5.8, 6.2), tail_widths=[1.5, 1.4, 1.3, 1.2],
        tail=[(20.6, 25), (25, 22.6), (27.6, 18.4 - flick * .4), (27 - flick, 14.6 - flick * .4)],
        back=[(hip, hang(hip, 5, way * back)) for hip, way in zip(hips, (-1, 1))],
        front=[(shoulder, hang(shoulder, 7, way * front)) for shoulder, way in zip(shoulders, (-1, 1))]))
    for x, y in sitting.EYES:
        stamp(g, sitting.eye(*((1, -1) if a < .42 else (0, 1))), x, y)
    return g


REST = [sitting.GROOM_FRAMES[0]["paw"][0], (13.4, 24), (13.6, 27)]  # a paw back on the ground


def posed(pose, eye):
    c, g, ears = sitting.body("rest", pose, "ginger")
    return clean(sitting.finish(c, g, ears, pose, [eye] * 2, "ginger"))


def wash(a):
    """2 seconds of washing: 3 licks of the paw, then 3 wipes of his face."""
    frames = sitting.GROOM_FRAMES
    wave = .5 - .5 * math.cos(2 * math.pi * a * 3)
    lick, wipe = (mix(frames[i]["paw"], frames[i + 1]["paw"], wave) for i in (0, 2))
    lick = [lick[0], mix(lick[1], (13.4, 21.4), wave * .6), mix(lick[2], (14.2, 19.6), wave * .6)]
    over = ease((a - .95) / .12)
    paw = mix(REST, mix(lick, wipe, over), ease(a / .14))
    paw = mix(paw, REST, ease((a - 1.84) / .16))
    pose = dict(paw=paw, paw_in_front=True, side="left", lean=-1 if .5 < over and a < 1.9 else 0)
    if a > .1 and over < .3 and wave < .5:
        pose["tongue"] = frames[0]["tongue"]
    return posed(pose, sitting.EYE_CLOSED)


def look(a):
    """After the wash: he looks at the arrow, looks away to think, and up comes the paw."""
    if a < 1.6:
        return clean(sitting.sitting(1 if .5 <= a < 1.05 else 0, 0))
    k = ease((a - 1.6) / .55)
    up = sitting.SWAT_FRAMES[1]["paw"]
    rest = [up[0]] + REST[1:]
    paw = mix(mix(rest, [up[0], (11.5, 22), (9, 21)], ease(k * 2)), up, ease(k * 2 - 1))
    return posed(dict(paw=sitting.mirrored(paw), side="right", lean=0, pads=k > .9), sitting.eye(1, 0))


# Each clip's frames a second and its length in seconds. AnvilClip in the Swift file has the same rates.
CLIPS = {
    "windup": (windup, 30, .25), "flight": (flight, 60, 1), "climb": (climb, 60, 3.15), "fall": (fall, 30, 1.2),
    "wash": (wash, 30, 2), "look": (look, 30, 2.75), "loose": (loose, 60, .5),
}


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("anvil-*.png"):
        old.unlink()

    def write(name, g):
        (out / f"anvil-{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))

    write("anvil", anvil())
    write("smear", smear())
    write("up", clean(sitting.sitting(0, -1)))  # looking up at the anvil
    write("snips", clean(sitting.sitting(1, -1)))  # up at the scissors
    write("stare", clean(sitting.sitting(0, 0)))
    write("low", clean(sitting.crouch(0)))
    for name, (draw, rate, length) in CLIPS.items():
        for n in range(math.ceil(length * rate - 1e-6)):
            g = draw(n / rate)
            if name == "climb":
                write(f"climb-far-{n}", g[0])
                write(f"climb-{n}", g[1])
            else:
                write(f"{name}-{n}", g)


if __name__ == "__main__":
    main()
