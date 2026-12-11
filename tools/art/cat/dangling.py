"""The cat held up by the scruff, limp, with its legs and tail dangling. The head stays under the hand while the
body swings below it, and the legs and tail swing again from the body.

The frames are a grid: every body lean, each with every limb swing. The app picks one from its swing physics,
as frame (lean + LEANS) * (2 * SWINGS + 1) + swing + SWINGS. The app draws the eyes.

Also the cat falling after it is let go: facing out, legs splayed down towards the ground and tail up.
"""
import math

from cat import coat as coats
from cat import sitting
from shapes import Canvas

# Leans each way of the body from the neck, and swings each way of the legs and tail.
LEANS = 2
SWINGS = 3
# The angle of one lean step and one swing step as drawn, in degrees. The app lets each step stand for a wider
# swing, so a lively swing still fits in the frames.
LEAN_STEP = 7
SWING_STEP = 11
# Where the hand holds the cat: the scruff, between the ears. The body swings from the bottom of the head.
SCRUFF = (16, 6)
NECK = (16, 17)


def rotated(point, degrees, about=NECK):
    """A point turned about the neck. Positive turns the body's lower end to the right."""
    a = math.radians(degrees)
    x, y = point[0] - about[0], point[1] - about[1]
    return (about[0] + x * math.cos(a) + y * math.sin(a), about[1] - x * math.sin(a) + y * math.cos(a))


def hanging(top, length, degrees):
    """A limb from `top`, `length` long, hanging at `degrees` from straight down."""
    a = math.radians(degrees)
    return (top[0] + length * math.sin(a), top[1] + length * math.cos(a))


def patches(coat, body_x):
    if coat == "ginger":
        return [
            coats.patch("head", 16, 17.1, 5.4, 3.0, coats.WHITE),
            coats.patch("body", body_x, 22.6, 4.4, 5.2, coats.WHITE),
            *(coats.whole(leg, coats.WHITE) for leg in ("legL", "legR", "legBL", "legBR")),
        ]
    # The calico's patches, as on the sitting cat: orange over one ear and black over the other, a black
    # haunch, an orange side and a black tail.
    return [
        coats.patch("head", 11, 7.5, 5.5, 5.0, coats.ORANGE),
        coats.patch("head", 21.5, 6.5, 5.0, 4.0, coats.BLACK),
        coats.whole("tail", coats.BLACK),
        coats.patch("body", body_x - 4.5, 25, 3.6, 3.2, coats.BLACK),
        coats.whole("legBL", coats.BLACK),
        coats.patch("body", body_x + 4.5, 21, 3.0, 3.5, coats.ORANGE),
    ]


def dangling(lean=0, swing=0, coat="ginger"):
    """One frame: the body leant `lean` steps and the legs and tail swung `swing` steps, both to the right."""
    body_angle = lean * LEAN_STEP
    limb_angle = swing * SWING_STEP
    body = rotated((16, 22), body_angle)
    hips = [rotated(p, body_angle) for p in ((12.8, 25.6), (19.2, 25.6))]
    shoulders = [rotated(p, body_angle) for p in ((13.4, 19.4), (18.6, 19.4))]
    root = rotated((20.2, 25.4), body_angle)
    # The tail hangs off to one side and curls under. Its tip swings furthest.
    mid = hanging(root, 3.3, -33 + limb_angle * 0.8)
    tip = hanging(mid, 3.0, limb_angle * 1.4)
    # The front legs are short and close to the neck, so they swing about halfway between body and back legs.
    front = (body_angle + limb_angle) / 2

    return drawn(
        coat, body, tail=[root, mid, tip],
        back=[(hips[0], hanging(hips[0], 5.2, limb_angle)), (hips[1], hanging(hips[1], 5.2, limb_angle))],
        front=[(shoulders[0], hanging(shoulders[0], 6.6, front)), (shoulders[1], hanging(shoulders[1], 6.6, front))])


# The falling frames' legs, in degrees out from straight down, front then back: reaching wide, then wider.
FALL_SPREADS = [(30, 18), (42, 28)]


def falling(i, coat="ginger"):
    """A falling frame: the body stretched long, the legs splayed out and down, reaching for the ground, and the
    tail streaming up beside it. The two frames paddle the legs and flick the tail."""
    front, back = FALL_SPREADS[i]
    body = (16, 22.6)
    shoulders = ((13.2, 19.6), (18.8, 19.6))
    hips = ((12.6, 26.2), (19.4, 26.2))
    root = (20.6, 25.0)
    tail = [root, (25.0, 22.6), (27.6, 18.4 - i * 0.4), (27.0 - i, 14.6 - i * 0.4)]
    return drawn(
        coat, body, tail=tail, tail_widths=[1.5, 1.4, 1.3, 1.2], body_size=(5.8, 6.2),
        back=[(hips[0], hanging(hips[0], 5.0, -back)), (hips[1], hanging(hips[1], 5.0, back))],
        front=[(shoulders[0], hanging(shoulders[0], 7.0, -front)),
               (shoulders[1], hanging(shoulders[1], 7.0, front))])


def drawn(coat, body, tail, back, front, tail_widths=(1.5, 1.4, 1.2), body_size=(6.0, 5.6)):
    """The front-facing cat from its body's middle, its tail's points, and its back and front legs as
    (top, foot) pairs, left leg first."""
    c = Canvas(32, 32)
    c.capsule("tail", tail, coats.tail(list(tail_widths), coat))
    c.capsule("legBL", list(back[0]), [1.9, 1.7])
    c.capsule("legBR", list(back[1]), [1.9, 1.7])
    c.ellipse("body", *body, *body_size)
    c.capsule("legL", list(front[0]), [1.7, 1.6])
    c.capsule("legR", list(front[1]), [1.7, 1.6])
    ears = [coats.ear(t, coat) for t in (sitting.EARS, sitting.mirrored(sitting.EARS))]
    c.ellipse("head", 16, 12.5, 9.6, 7.4)
    c.poly("head", ears[0])
    c.poly("head", ears[1])
    g = c.render()

    if coats.big_ears(coat):
        sitting.inner_ears(c, g, ears)
    else:
        for x, y in ((9, 4), (9, 5), (10, 5), (10, 6), (22, 4), (22, 5), (21, 5), (21, 6)):
            if g[y][x] != ".":
                g[y][x] = "P"
        for x, y in ((9, 6), (22, 6)):
            if g[y][x] != ".":
                g[y][x] = "C"
    # Cream paws on all four legs.
    for name in ("legL", "legR", "legBL", "legBR"):
        rows = sorted({y for y in range(32) for x in range(32) if c.part[y][x] == name})
        for y in rows[-3:-1]:
            for x in range(32):
                if c.part[y][x] == name and g[y][x] not in "XS":
                    g[y][x] = "C" if y == rows[-3] else "c"
    # The face sticks out, so its lower half catches the light.
    for y in range(12, 19):
        for x in range(9, 23):
            if c.part[y][x] == "head" and g[y][x] == "M":
                g[y][x] = "O"
    sitting.stamp_behind(g, sitting.MUZZLE, *sitting.MOUTH_AT, None)
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8), (7, 12), (8, 13), (24, 12), (23, 13)):
        if g[y][x] in "HOM":
            g[y][x] = coats.STRIPE
    sitting.tail_rings(c, g, tail)
    # The cream belly and chest: soft lines there are cream too.
    for y in range(32):
        for x in range(32):
            belly = ((x + .5 - body[0]) / 4.4) ** 2 + ((y + .5 - 22.6) / 5.2) ** 2 <= 1
            if belly and c.part[y][x] in ("body", "legL", "legR") and g[y][x] == "S":
                g[y][x] = "c"
    if coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat, front=True)
    else:
        coats.recolour(g, c.part, patches(coat, body[0]),
                       base=coats.LIGHT_GINGER if coat == "ginger" else coats.WHITE)
    return g


def fall_frames(coat="ginger"):
    return [falling(i, coat) for i in range(len(FALL_SPREADS))]


def frames(coat="ginger"):
    """Every frame, leaning left to right, and within each lean swinging left to right."""
    return [dangling(lean, swing, coat)
            for lean in range(-LEANS, LEANS + 1) for swing in range(-SWINGS, SWINGS + 1)]
