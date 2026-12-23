"""The cat side on with a three-quarter head, facing right: a four-frame step cycle, standing up from a sit, a
gallop, the wind-up to a pounce, the leap and a stretch."""
from cat import coat as coats
from cat.sitting import inner_ears
from pixels import grid, ground_shadow, stamp
from shapes import Canvas

GROUND = 30.5
# Foot offsets from each hip as (dx, lift): near front, far front, near back, far back.
POSES = [
    ((2.5, 0), (-2.0, 0), (-2.5, 0), (2.0, 0)),  # near front paw forward
    ((1.0, 1.5), (0.0, 0), (0.0, 0), (-1.0, 1.5)),  # passing
    ((-2.0, 0), (2.5, 0), (2.0, 0), (-2.5, 0)),  # far front paw forward
    ((0.0, 0), (1.0, 1.5), (-1.0, 1.5), (0.0, 0)),  # passing
]
# The body rises a pixel on the passing frames.
BOB = [0, -1, 0, -1]

NEAR_EYE = grid("""
.XXX.
XWggX
XGGkX
XGGkX
XGGGX
.XXX.
""")
FAR_EYE = grid("""
.XX.
XggX
XGkX
XGkX
XGGX
.XX.
""")
MUZZLE = grid("""
...PP.
.CCpCC
CCmCmC
.ccmc.
""")


def ginger_patches(b):
    """Ginger and white, side-on: white muzzle and chin, chest, belly and legs."""
    return [
        coats.patch("head", 26.5, 18.6 + b, 4.6, 3.2, coats.WHITE),
        coats.patch("body", 19.5, 22.5 + b, 3.8, 4.0, coats.WHITE),
        coats.patch("body", 12.5, 26.4 + b, 8.0, 2.4, coats.WHITE),
        coats.whole("nearfront", coats.WHITE),
        coats.whole("nearback", coats.WHITE),
        coats.whole("farfront", coats.WHITE_SHADED),
        coats.whole("farback", coats.WHITE_SHADED),
    ]


def calico_patches(b):
    """Orange on the near side of the head, a black far ear, a black saddle, orange hips and a black tail."""
    return [
        coats.patch("head", 19, 10 + b, 5.0, 4.5, coats.ORANGE),
        coats.patch("head", 27.5, 8 + b, 3.5, 3.5, coats.BLACK),
        coats.patch("body", 11, 18.5 + b, 5.5, 3.2, coats.BLACK),
        coats.patch("body", 5.5, 21.5 + b, 3.5, 3.5, coats.ORANGE),
        coats.whole("tail", coats.BLACK),
        coats.whole("farfront", coats.WHITE_SHADED),
        coats.whole("farback", coats.WHITE_SHADED),
    ]


def walk(i, coat="ginger"):
    near_front, far_front, near_back, far_back = POSES[i]
    b = BOB[i]
    c = Canvas(32, 32)
    hip_y = 24 + b
    front_x, back_x = 17, 7

    def leg(name, hip_x, foot, ramp):
        dx, lift = foot
        c.capsule(name, [(hip_x, hip_y), (hip_x + dx, GROUND - 1.2 - lift)], [2.0, 1.7], ramp=ramp)

    leg("farfront", front_x + 2, far_front, "furdark")
    leg("farback", back_x + 2, far_back, "furdark")
    c.capsule("tail", [(4, 21 + b), (2.2, 15 + b), (2.8, 10 + b), (5, 7.5 + b)], coats.tail([1.8, 1.7, 1.6, 1.5], coat))
    c.ellipse("body", 12.5, 21.5 + b, 9, 5)
    c.ellipse("body", 7.5, 21.5 + b, 5, 5.3)
    leg("nearback", back_x, near_back, "fur")
    leg("nearfront", front_x, near_front, "fur")
    c.ellipse("head", 22, 14.5 + b, 8.5, 7.3)
    ears = [coats.ear([(14.2, 12 + b), (15.2, 3.5 + b), (20.5, 8.2 + b)], coat),
            coats.ear([(23.5, 7.8 + b), (28.5, 3 + b), (29.8, 11 + b)], coat)]
    for ear in ears:
        c.poly("head", ear)
    g = c.render()

    # cream paws: the bottom rows of each near leg, above the outline
    for name in ("nearfront", "nearback"):
        rows = sorted({y for y in range(32) for x in range(32) if c.part[y][x] == name})
        for y in rows[-3:-1]:
            for x in range(32):
                if c.part[y][x] == name and g[y][x] not in "XS":
                    g[y][x] = "C" if y == rows[-3] else "c"

    if coats.big_ears(coat):
        inner_ears(c, g, ears)
    else:
        for x, y, ch in ((16, 7, "P"), (16, 8, "P"), (17, 8, "p"), (16, 9, "C"), (27, 6, "P"), (27, 7, "p"), (26, 7, "P")):
            if g[y + b][x] != ".":
                g[y + b][x] = ch
    stamp(g, NEAR_EYE, 18, 11 + b)
    stamp(g, FAR_EYE, 25, 11 + b)
    stamp(g, MUZZLE, 23, 16 + b)

    # cream chest under the chin
    for y in range(20 + b, 26 + b):
        for x in range(17, 22):
            if c.part[y][x] == "body" and g[y][x] in "HOM":
                g[y][x] = "c" if y >= 24 + b or x == 17 else "C"

    # tabby stripes: forehead, back and tail rings
    for x, y in ((21, 8), (22, 9), (23, 8), (8, 17), (8, 18), (11, 17), (11, 18), (14, 17), (14, 18),
                 (2, 12), (3, 12), (2, 15), (3, 15), (3, 9), (4, 9)):
        if g[y + b][x] in "HOM":
            g[y + b][x] = coats.STRIPE
    if coat == "calico":
        coats.recolour(g, c.part, calico_patches(b))
    elif coat == "ginger":
        coats.recolour(g, c.part, ginger_patches(b), base=coats.LIGHT_GINGER)
    elif coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat)
    ground_shadow(g, 3, 27)
    return g


def frames(coat="ginger"):
    return [walk(i, coat) for i in range(len(POSES))]


SIDE_CLOSED_NEAR = grid("""
.....
.....
.....
X...X
.XXX.
.....
""")
SIDE_CLOSED_FAR = grid("""
....
....
....
X..X
.XX.
....
""")

# Side-on poses built like the walk, facing right. Positions are in sprite pixels. `head` is how far
# the head sits from where it does in the walk; patches are where the calico's markings go.
STRETCH = dict(
    body=([(6.5, 18.5), (18, 24)], [5.2, 4.3]),
    head=(2, 7),
    legs=[("farfront", (19.5, 25), (29.8, 29.3), "furdark"), ("farback", (9, 21), (10, 29.3), "furdark"),
          ("nearback", (7, 21), (7.5, 29.3), "fur"), ("nearfront", (18, 25.5), (28.3, 29.3), "fur")],
    tail=([(3.5, 16), (2.2, 11), (3.5, 7), (6, 5.5)], [1.8, 1.7, 1.6, 1.5]),
    eyes=(SIDE_CLOSED_NEAR, SIDE_CLOSED_FAR),
    saddle=(12, 18.5), hips=(6, 17.5),
)
LEAP = dict(
    body=([(5, 15.5), (19, 16.5)], [4.6, 4.4]),
    head=(2, -2),
    legs=[("farfront", (20, 18), (30.5, 19.5), "furdark"), ("farback", (8, 18), (1.5, 20.5), "furdark"),
          ("nearback", (7, 18.5), (0.8, 22.5), "fur"), ("nearfront", (19, 18.5), (29, 21), "fur")],
    tail=([(3, 13.5), (1.2, 10), (1.5, 6.5)], [1.7, 1.6, 1.5]),
    eyes=(NEAR_EYE, FAR_EYE),
    saddle=(12, 13.5), hips=(5, 15),
)


# Standing up from a sit to walk: turned side on with the haunches still down, then half risen.
STAND_UP = [
    dict(
        body=([(9.0, 25.2), (16.0, 20.8)], [5.0, 4.4]),
        head=(-4, -1),
        legs=[("farfront", (18.0, 23.5), (18.8, 29.3), "furdark"), ("farback", (11.0, 27.5), (14.0, 29.3), "furdark"),
              ("nearback", (8.5, 27.5), (12.0, 29.3), "fur"), ("nearfront", (15.5, 23.5), (15.8, 29.3), "fur")],
        tail=([(5.0, 28.0), (2.6, 27.0), (1.8, 23.5), (3.0, 20.5)], [1.8, 1.7, 1.6, 1.5]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(11.0, 20.5), hips=(7.0, 24.0),
    ),
    dict(
        body=([(8.0, 23.4), (17.0, 21.0)], [5.0, 4.6]),
        head=(-2, 0),
        legs=[("farfront", (18.5, 24.0), (19.0, 29.3), "furdark"), ("farback", (9.5, 25.5), (11.0, 29.3), "furdark"),
              ("nearback", (7.5, 25.5), (8.5, 29.3), "fur"), ("nearfront", (16.5, 24.0), (17.0, 29.3), "fur")],
        tail=([(4.0, 24.0), (2.0, 20.5), (2.0, 16.0), (3.8, 13.0)], [1.8, 1.7, 1.6, 1.5]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(12.0, 19.0), hips=(6.5, 22.0),
    ),
]


def low(ears):
    """Knelt flat to the ground, legs folded under. `ears` is how far they are flattened."""
    return dict(
        body=([(6.0, 25.6), (17.0, 25.9)], [4.2, 4.0]),
        head=(1, 9),
        legs=[("farfront", (19.5, 27.5), (23.0, 29.3), "furdark"), ("farback", (8.5, 27.5), (11.0, 29.3), "furdark"),
              ("nearback", (6.5, 27.5), (9.5, 29.3), "fur"), ("nearfront", (17.5, 27.5), (21.5, 29.3), "fur")],
        tail=([(3.0, 26.0), (1.2, 27.8), (1.4, 29.3)], [1.7, 1.6, 1.4]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(11.5, 23.0), hips=(6, 23.0), ears=ears,
    )


def wiggle(shift, lift, flick):
    """Chest down and back end up. The hips move `shift` across and `lift` up, and the tail tip is at `flick`."""
    return dict(
        body=([(7.0 + shift, 19.6 + lift), (17.0, 25.6)], [4.4, 4.0]),
        head=(1, 9),
        legs=[("farfront", (19.5, 27.0), (23.0, 29.3), "furdark"),
              ("farback", (9.0 + shift, 22.5), (10.0 + shift / 2, 29.3), "furdark"),
              ("nearback", (7.5 + shift, 23.0), (8.5 + shift / 2, 29.3), "fur"),
              ("nearfront", (17.5, 27.0), (21.5, 29.3), "fur")],
        tail=([(3.5 + shift, 18.8 + lift), (1.6, 17.6), flick], [1.7, 1.6, 1.4]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(12.0 + shift / 2, 19.0), hips=(7 + shift, 17.0), ears=1,
    )


# Winding up to pounce: kneel, ears back, ears back further, then 4 frames of the back end wiggling.
POUNCE = [low(0), low(0.5), low(1),
          wiggle(-0.8, 0.0, (1.2, 14.0)), wiggle(0.0, -0.6, (0.6, 12.6)),
          wiggle(0.8, 0.0, (1.4, 13.4)), wiggle(0.0, -0.6, (0.8, 12.2))]

# Running flat out: gathered, with all four feet under it, then stretched out.
GALLOP = [
    dict(
        body=([(7.0, 19.8), (17.5, 20.4)], [4.6, 4.2]),
        head=(1, 2),
        legs=[("farfront", (19.0, 22.5), (15.5, 27.5), "furdark"), ("farback", (8.5, 22.5), (14.0, 27.0), "furdark"),
              ("nearback", (7.0, 23.0), (12.5, 28.0), "fur"), ("nearfront", (17.5, 23.0), (14.0, 28.5), "fur")],
        tail=([(3.5, 18.0), (1.4, 15.5), (1.2, 12.0)], [1.7, 1.6, 1.5]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(12.0, 17.5), hips=(6.5, 17.5), ears=1,
    ),
    dict(
        body=([(5.0, 21.0), (19.0, 21.5)], [4.4, 4.2]),
        head=(2, 3),
        legs=[("farfront", (20.0, 24.0), (30.0, 28.0), "furdark"), ("farback", (7.5, 24.0), (1.5, 28.0), "furdark"),
              ("nearback", (6.5, 24.5), (0.8, 29.3), "fur"), ("nearfront", (19.0, 24.5), (28.5, 29.3), "fur")],
        tail=([(3.0, 19.5), (1.0, 18.0), (0.8, 15.0)], [1.7, 1.6, 1.5]),
        eyes=(NEAR_EYE, FAR_EYE),
        saddle=(12.0, 19.0), hips=(5.0, 20.0), ears=1,
    ),
]


def flattened(ear, amount):
    """An ear triangle swung back and down by `amount`, from 0 (pricked) to 1 (flat)."""
    near, (x, y), far = ear
    # The back ear swings further than the front one, as it does when a cat flattens them.
    dx, dy = (5, 4.5) if x < 22 else (3.5, 4)
    return [near, (x - dx * amount, y + dy * amount), far]


def side(spec, coat="ginger"):
    """A side-on pose from a spec like STRETCH or LEAP. `ears` in the spec flattens them, from 0 to 1."""
    hx, hy = spec["head"]
    c = Canvas(32, 32)
    for name, hip, foot, ramp in spec["legs"][:2]:
        c.capsule(name, [hip, foot], [2.0, 1.7], ramp=ramp)
    path, radii = spec["tail"]
    c.capsule("tail", path, coats.tail(radii, coat))
    c.capsule("body", *spec["body"])
    for name, hip, foot, ramp in spec["legs"][2:]:
        c.capsule(name, [hip, foot], [2.0, 1.7], ramp=ramp)
    c.ellipse("head", 22 + hx, 14.5 + hy, 8.5, 7.3)
    flat = spec.get("ears", 0)
    ears = [[(14.2 + hx, 12 + hy), (15.2 + hx, 3.5 + hy), (20.5 + hx, 8.2 + hy)],
            [(23.5 + hx, 7.8 + hy), (28.5 + hx, 3 + hy), (29.8 + hx, 11 + hy)]]
    ears = [coats.ear(flattened(ear, flat), coat) for ear in ears]
    for ear in ears:
        c.poly("head", ear)
    g = c.render()

    # cream paws: the two pixels at the end of each near leg
    for name, hip, foot, _ in spec["legs"]:
        if name.startswith("near"):
            for y in range(32):
                for x in range(32):
                    if c.part[y][x] == name and g[y][x] not in "XS" and (x + .5 - foot[0]) ** 2 + (y + .5 - foot[1]) ** 2 <= 2.2:
                        g[y][x] = "C"
    if flat or coats.big_ears(coat):
        inner_ears(c, g, ears)
    else:
        for x, y, ch in ((16, 7, "P"), (16, 8, "P"), (17, 8, "p"), (16, 9, "C"), (27, 6, "P"), (27, 7, "p"), (26, 7, "P")):
            if 0 <= y + hy < 32 and g[y + hy][x + hx] != ".":
                g[y + hy][x + hx] = ch
    near, far = spec["eyes"]
    stamp(g, near, 18 + hx, 11 + hy)
    stamp(g, far, 25 + hx, 11 + hy)
    stamp(g, MUZZLE, 23 + hx, 16 + hy)
    # forehead stripes, and a stripe or two along the back
    for x, y in ((21 + hx, 8 + hy), (22 + hx, 9 + hy), (23 + hx, 8 + hy)):
        if g[y][x] in "HOM":
            g[y][x] = coats.STRIPE
    sx, sy = spec["saddle"]
    for x, y in ((int(sx) - 3, int(sy) - 2), (int(sx), int(sy) - 2), (int(sx) + 3, int(sy) - 1)):
        for yy in (y, y + 1):
            if g[yy][x] in "HOM":
                g[yy][x] = coats.STRIPE
    if coat == "calico":
        coats.recolour(g, c.part, [
            coats.patch("head", 19 + hx, 10 + hy, 5.0, 4.5, coats.ORANGE),
            coats.patch("head", 27.5 + hx, 8 + hy, 3.5, 3.5, coats.BLACK),
            coats.patch("body", spec["saddle"][0], spec["saddle"][1], 5.5, 3.2, coats.BLACK),
            coats.patch("body", spec["hips"][0], spec["hips"][1], 3.5, 3.5, coats.ORANGE),
            coats.whole("tail", coats.BLACK),
            coats.whole("farfront", coats.WHITE_SHADED),
            coats.whole("farback", coats.WHITE_SHADED),
        ])
    elif coat == "ginger":
        (rear_x, rear_y), (front_x, front_y) = spec["body"][0][0], spec["body"][0][-1]
        coats.recolour(g, c.part, [
            coats.patch("head", 26.5 + hx, 18.6 + hy, 4.6, 3.2, coats.WHITE),
            coats.patch("body", front_x + 1, front_y + 1.5, 3.8, 3.6, coats.WHITE),
            coats.patch("body", (rear_x + front_x) / 2, max(rear_y, front_y) + 4.2, 7.0, 2.4, coats.WHITE),
            coats.whole("nearfront", coats.WHITE),
            coats.whole("nearback", coats.WHITE),
            coats.whole("farfront", coats.WHITE_SHADED),
            coats.whole("farback", coats.WHITE_SHADED),
        ], base=coats.LIGHT_GINGER)
    elif coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat)
    ground_shadow(g, 3, 29)
    return g
