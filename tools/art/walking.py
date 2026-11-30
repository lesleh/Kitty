"""The cat walking right, side on with a three-quarter head, in a four-frame step cycle."""
import coat as coats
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
    c.capsule("tail", [(4, 21 + b), (2.2, 15 + b), (2.8, 10 + b), (5, 7.5 + b)], [1.8, 1.7, 1.6, 1.5])
    c.ellipse("body", 12.5, 21.5 + b, 9, 5)
    c.ellipse("body", 7.5, 21.5 + b, 5, 5.3)
    leg("nearback", back_x, near_back, "fur")
    leg("nearfront", front_x, near_front, "fur")
    c.ellipse("head", 22, 14.5 + b, 8.5, 7.3)
    c.poly("head", [(14.2, 12 + b), (15.2, 3.5 + b), (20.5, 8.2 + b)])
    c.poly("head", [(23.5, 7.8 + b), (28.5, 3 + b), (29.8, 11 + b)])
    g = c.render()

    # cream paws: the bottom rows of each near leg, above the outline
    for name in ("nearfront", "nearback"):
        rows = sorted({y for y in range(32) for x in range(32) if c.part[y][x] == name})
        for y in rows[-3:-1]:
            for x in range(32):
                if c.part[y][x] == name and g[y][x] not in "XS":
                    g[y][x] = "C" if y == rows[-3] else "c"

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
            g[y + b][x] = "M"
    if coat == "calico":
        coats.recolour(g, c.part, calico_patches(b))
    ground_shadow(g, 3, 27)
    return g


def frames(coat="ginger"):
    return [walk(i, coat) for i in range(len(POSES))]
