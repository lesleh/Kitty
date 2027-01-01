"""Hazel, the calico cat: her face, and every frame the app draws her with.

She was redrawn on 1 January 2027 to match Benjie's new body. SITTING_BODY and hazel_side.BODY are the 2
drawings the user picked, with Benjie's head on them in her colours. Every other pose is made by moving their parts, so start
from them for a new one. She is a grown cat and his mum: taller, with longer legs, a chest ruff and a big dark tail, and no
tuft of hair between her ears. Her other expressions are in tools/video/faces/hazel.py.

A drawing is a dict of palette letters by (x, y), as in benjie.py.
"""
from cat import benjie, dangling, hazel_side
from cat.benjie import rows
from cat.benjie_side import closed, outlined_shape, read
from cat.hazel_side import BLACK, FLAT_LIGHT, ORANGE, calico, limb, plume, without_specks
from pixels import blank, ground_shadow, stamp

SITTING_BODY = read("""
.......XXccccccXX........
......XCCccccccCCXX......
.....XCCCCCCCCCCCooX.....
....XXCCCCCCCCCCCoooX....
.....XcCCCCCCCCCCooooX...
......XCCcCCCCcCcooooX...
......XcCCcCCcCCcooooXX..
......XcCCCccCCCcCoooDX..
......XcCCCCCCCCcCDDDDDX.
......XcCCCcCCCCcCDEEDDDX
......XcCCCSCCCCSDEEDDDDX
.....XcXCCCSCCCCSDEDDDDDX
....XccXCCCSCCCCXDDDDDDFX
....XccXCCCSCCCCXCCCDDFFX
.....XXXCcCXCccCXCcCcFFXX
........XXXXXXXXXXXXXXXX.
""", 0, 18)
FLOOR = 33  # the row under her paws

# Her dark tail as she sits: its points from the root, and its width at each. It stays within 21 columns of her middle, so a
# cat sitting next to her in the app is not on top of it. Its tip is round: a pointed one was "too sharp".
TAIL_WIDTHS = [2.0, 2.8, 3.3, 3.4, 3.0]
TAILS = {
    "rest": [(22, 30.8), (26.2, 30.4), (29.2, 26), (29.4, 20.6), (27.4, 16.2)],
    "up": [(22, 30.8), (26, 30.2), (29, 25), (29.5, 19), (28.4, 14.2)],
    "down": [(22, 30.6), (24.6, 30.2), (27.2, 29.8), (29.2, 29.8), (31, 30)],
}
# Curled round her paws, for when she has settled and is ignoring somebody. The app does not use it.
WRAPPED_TAIL = read("""
.....................XXX....
..XXXXXXXXXXXXXXXXXXXEEDX...
.XEEEEEEEEEEEEEEEEEEEEDDX...
XEDDDDDDDDDDDDDDDDDDDDDFX...
XDDDDDDDDDDDDDDDDDDDDDFFX...
.XFFFFFFFFFFFFFFFFFFFFFX....
..XXXXXXXXXXXXXXXXXXXXX.....
""", 3, 27)


def without_tuft(ears):
    """Benjie's ears with the tuft of hair between them taken off."""
    out = {(x, y): ch for (x, y), ch in ears.items() if not (9 <= x <= 14 and y <= 4)}
    return out | {(x, 4): "X" for x in range(9, 15)}


EARS = {name: without_tuft(ears) for name, ears in benjie.EARS.items()}
EARS["flick"] = {at: ch for at, ch in EARS["up"].items() if at[0] < 14} | {
    at: ch for at, ch in EARS["back"].items() if at[0] >= 14}
HEAD_PATCHES = [((5.5, 5, 6.6, 8.2), ORANGE), ((18.5, 4.5, 6.8, 7.8), BLACK)]


def pair(drawing, top, lash=True):
    """Both eyes from 1 drawing, with their top row on a head that sits straight. She has a lash at each outer corner. The
    glints stay on the left of both eyes, so they are not mirrored."""
    left, right = [row[:] for row in drawing], [row[:] for row in drawing]
    if lash:
        left[0][0] = right[0][-1] = "X"
    return (left, top), (right, top)


OPEN_EYE = rows(".XXXX. XWWkkX XWkkkX XkkkWX .I22I.")
LOOK_LEFT = rows(".XXXX. XWWkIX XWkkIX XkkkIX .22II.")
LOOK_RIGHT = rows(".XXXX. XIWWkX XIWkkX XIkkkX .II22.")
LOOK_UP = rows(".XXXX. XWWkkX XWkkkX XkkkWX XI22IX .IIII.")
OPEN = pair(OPEN_EYE, 9)
HALF_SHUT = pair(rows("XXXXXX XWkkkX XkkkWX .I22I."), 10, lash=False)
NEARLY_SHUT = pair(rows("XXXXXX XkkkWX .I22I."), 11, lash=False)
SHUT = pair(rows("X....X .XXXX."), 11, lash=False)
PLEASED = pair(rows(".XXXX. X....X"), 11, lash=False)
FED_UP = pair(rows("XXXXXX XIkkIX .I22I."), 11, lash=False)
WIDE = pair(rows(".XXXX. XWWkkX XWWkkX XkkkkX XkkkWX .I22I."), 8)
BIG = pair(rows(".XXXXX. XWWkkkX XWWkkkX XkkkkkX XkkkkWX XkkkkkX .I222I."), 7)
CROSS = (rows("XX.... XXXXX. XWkkXX XkkkWX .I22I."), 9), (rows("....XX .XXXXX XXWkkX XkkkWX .I22I."), 9)
GLANCING = pair(rows("XXXXXX XIIWkX XIIkkX .II22."), 10, lash=False)
UNIMPRESSED = WIDE[0], NEARLY_SHUT[1]
NO_EYES = (blank(1, 1), 0), (blank(1, 1), 0)
GAZE = {
    (x, y): pair(LOOK_LEFT if x < 0 else LOOK_RIGHT if x > 0 else LOOK_UP if y < 0 else OPEN_EYE, 9 + y)
    for x in (-1, 0, 1) for y in (-1, 0, 1)
}
GAZE[(0, -1)] = pair(LOOK_UP, 8)

SMILE, SMALL_SMILE, FLAT = benjie.SMILE, benjie.SMALL_MOUTH, benjie.DASH
LAUGH, YAWN, TONGUE = benjie.LAUGH, benjie.YAWN, benjie.TONGUE_2
SMIRK = rows("...PP.5. .....5.. ..555...")
POUT = rows("...PP... ...55... ..5..5..")


def head(eyes=OPEN, mouth=SMILE, ears="up", jaw=0):
    """Her head facing you. jaw lowers her chin by that many rows, for a mouth that is wide open."""
    g = dict(EARS[ears]) | benjie.SKULL
    for x0 in (4, 14):
        for y in range(9, 14):
            for x in range(x0, x0 + 6):
                if g[(x, y)] != "C":
                    g[(x, y)] = "o"
    for y in range(14, 18):
        for x in range(8, 16):
            g[(x, y)] = "C"
    for row in range(jaw):
        for x in range(6 + row, 18 - row):
            g[(x, 18 + row)] = "X" if x in (6 + row, 17 - row) else "C"
    if jaw:
        g |= {(x, 18 + jaw): "c" for x in range(6 + jaw, 18 - jaw)}
    g = calico(g, HEAD_PATCHES)
    (left, left_top), (right, right_top) = eyes
    right_x = 20 - len(right[0]) if len(right[0]) > 1 else 14
    for drawing, x0, y0 in ((left, 4, left_top), (right, right_x, right_top), (mouth, 8, 14)):
        g |= read(drawing, x0, y0)
    return g


def front(eyes=OPEN, mouth=SMILE, ears="up", lean=0, drop=0, tail="rest", lift=None, sway=0, jaw=0, paw=None,
          side="left", tongue=False):
    """Hazel sitting and facing you.

    lean and drop move her head, and sway moves her body under it. lift is a front paw picked up, as (side, pixels). paw is
    the points of a raised front leg, from the shoulder, given for the left side.
    """
    body = benjie.with_paw_lifted(SITTING_BODY, *lift, floor=FLOOR) if lift else dict(SITTING_BODY)
    if sway:
        body = {(x + sway if y < FLOOR - 4 else x, y): ch for (x, y), ch in body.items()}
    for y in range(18 + drop, 18):  # her neck, when her head is raised
        body |= {(x, y): "X" if x in (7, 16) else "c" for x in range(7, 17)}
    g = {}
    if tail == "wrapped":
        body |= WRAPPED_TAIL
    else:
        flat = tail == "down"
        plume(g, TAILS[tail], [2.0, 2.6, 2.9, 2.9, 2.6] if flat else TAIL_WIDTHS, FLAT_LIGHT if flat else (.9, .45))
    g = closed(g | body) | {(x + lean, y + drop): ch for (x, y), ch in head(eyes, mouth, ears, jaw).items()}
    if paw:
        limb(benjie.without_paw(g, side, floor=FLOOR), [(x if side == "left" else 23.5 - x, y) for x, y in paw])
        without_specks(g)
    if tongue:
        g |= read([".PPP", "PPp."], 8, 17 + drop)
    return g


def look(x, y):
    """Her looking 1 of 9 ways, with x and y each -1, 0 or 1."""
    return front(GAZE[(x, y)])


def laughing(eyes=PLEASED):
    return front(eyes, LAUGH, jaw=2)


def yawning(drop=-2, ears="half"):
    return front(SHUT, YAWN, ears, drop=drop, jaw=3)


# Sinking, rearing up with a paw high, the swipe, the follow-through, and settling back. The paw is given for the left.
SWATS = [
    dict(drop=2, lean=1),
    dict(drop=-1, lean=1, paw=[(9.5, 24), (3, 20), (-1.5, 11.5)]),
    dict(drop=1, lean=-1, tail="up", paw=[(9.5, 24.5), (3, 22.5), (-4, 19.5)]),
    dict(drop=2, lean=-1, tail="up", paw=[(9.5, 25), (4, 27), (-2, 29.5)]),
    dict(eyes=WIDE, mouth=SMILE, ears="up"),
]


def swat(side, i):
    pose = dict(eyes=BIG, mouth=SMIRK, ears="back") | SWATS[i]
    if side == "right":  # the right paw would tangle with the tail curled up that side
        pose |= dict(lean=-pose.get("lean", 0), tail="down")
    return front(side=side, **pose)


# The front leg while she washes: 2 licks, then wiping her cheek and over her ear.
WASHING = [[(8, 26.5), (4.2, 25), (6.6, 20)], [(8, 26.5), (4.2, 25), (6.6, 21.4)],
           [(8.5, 26.5), (3, 22.5), (4.6, 15)], [(8.5, 26), (2, 18), (4.2, 8.5)]]


def groom(i):
    """Licking the paw (0 with the tongue out, 1 in), then wiping the cheek (2) and over the ear (3)."""
    return front(SHUT, drop=(2, 1, 2, 3)[i], lean=0 if i < 2 else 1, ears="half" if i == 3 else "up",
                 paw=WASHING[i], tongue=i == 0)


BELLY = benjie.BELLY


def off_the_ground(eyes, mouth, ears, sideways, legs, arms, tail, tail_widths, arm_radii=(2.5, 2.4, 2.5)):
    """Facing you in the air. sideways(y) is how far her body is pushed over at that height."""
    g = {}
    plume(g, tail, tail_widths)
    for leg, thigh in zip(legs, "Do"):
        limb(g, leg, thigh=thigh, join=0)

    def fur(x, y):
        across = x + .5 - BELLY - sideways(y)
        if across < -2.4 and y > 25:
            return "D"
        if across > 3 and 24 < y < 30:
            return "o"
        return "c" if y > 31 else "C"

    outlined_shape(g, "capsule", [[(BELLY + sideways(y), y) for y in (17, 24, 30)], [5.6, 6.2, 6.5]], fur)
    for arm in arms:
        limb(g, arm, arm_radii, join=2.6)
    return closed(without_specks(g) | head(eyes, mouth, ears))


def dangle(lean, swing, eyes=FED_UP):
    """Held up by the scruff, on the shared cats' grid of leans and swings. She does not fight it."""
    def sideways(y, loose=1.0):
        return lean * .13 * max(0, y - 16) + swing * .17 * loose * max(0, y - 29)

    def at(x, y):
        return x + sideways(y), y

    def paw(x, y):
        return x + lean * .13 * (y - 16) + swing * .14 * (y - 20), y

    return off_the_ground(
        eyes, FLAT, "half", sideways,
        [[at(BELLY + 3.4 * way, 30), at(BELLY + 3.9 * way, 35.5), at(BELLY + 3.7 * way, 40)] for way in (-1, 1)],
        [[paw(BELLY + 4.2 * way, 20.5), paw(BELLY + 4.6 * way, 24), paw(BELLY + 3.2 * way, 28)] for way in (-1, 1)],
        [at(12, 31), at(12.4, 36), at(12, 39.5), at(11.6, 42.4)], [2.2, 3.0, 3.0, 2.5])


def fall(i, eyes=OPEN):
    """Let go: legs flung out, tail up, and not impressed."""
    out = (.7, 1)[i]
    return off_the_ground(
        eyes, FLAT, "half", lambda y: 0,
        [[(BELLY + 3.6 * way, 29), (BELLY + (4 + 3.5 * out) * way, 34.5 - 2 * out),
          (BELLY + (3.8 + 6.5 * out) * way, 39 - 4 * out)] for way in (-1, 1)],
        [[(BELLY + 4.2 * way, 20.5), (BELLY + (4.6 + 4 * out) * way, 23.5 - 2 * out),
          (BELLY + (3.4 + 8.5 * out) * way, 27 - 5 * out)] for way in (-1, 1)],
        [(16, 29), (23.5, 27.5), (28.5, 21), (27.3, 14.6)], [2.2, 3.3, 3.5, 3.0], (3, 2.9, 2.9))


def asleep(breath, eyes=SHUT, mouth=SMILE):
    """Curled up with her chin down and her tail round the front. breath is 0 or 1, and her back rises on 1."""
    rise = breath / 2

    def back(x, y):
        if ((x + .5 - 24) / 6) ** 2 + ((y + .5 - 12 + breath) / 5) ** 2 <= 1:
            return "o"
        return "C"

    def haunch(x, y):
        return "E" if x < 29 and y < 20 - breath else "F" if x > 34 else "D"

    g = {}
    outlined_shape(g, "ellipse", [22.6, 20.8 - rise, 15.6, 9.9 + rise], back)
    outlined_shape(g, "ellipse", [29.4, 22.6 - rise, 7.6, 7.2 + rise], haunch, lambda x, y: x > 31 or y > 24)
    g |= {(x, y + 8): ch for (x, y), ch in head(eyes, mouth, "half").items() if y < 18}
    plume(g, [(36.6, 24), (34.4, 28.4), (25, 29), (15, 29), (8, 29), (4.6, 28.8)], [2.4, 2.7, 2.7, 2.7, 2.7, 2.5], FLAT_LIGHT)
    return g


POSES = {
    "sit": [front(tail=tail) for tail in ("rest", "up", "down")] + [front(ears="flick")],
    "swat-left": [swat("left", i) for i in range(5)],
    "swat-right": [swat("right", i) for i in range(5)],
    "sleep": [asleep(0), asleep(1)],
    "walk": [hazel_side.walk(i) for i in range(hazel_side.STEPS)],
    "groom": [groom(i) for i in range(4)],
    "knead": [front(PLEASED, lift=(side, 2)) for side in ("left", "right")],
    "crouch": [front(BIG, SMIRK, "back", drop=6, lean=lean, sway=-lean) for lean in (-1, 1)],
    "stretch": [hazel_side.stretch()],
    # Sinking, flat to the ground, then wiggling her bottom.
    "pounce": [hazel_side.crouch(down) for down in (.4, .7, 1)]
    + [hazel_side.crouch(1, rump, flick) for rump, flick in ((-1, 0), (0, 1), (1, 2), (0, 1))],
    "leap": [hazel_side.gallop(hazel_side.LEAP)],
    "run": [hazel_side.gallop(stride) for stride in hazel_side.GALLOP],
    "dangle": [dangle(lean, swing) for lean in range(-dangling.LEANS, dangling.LEANS + 1)
               for swing in range(-dangling.SWINGS, dangling.SWINGS + 1)],
    "fall": [fall(0), fall(1)],
}

# The app needs all her frames at 1 size. Each pose goes on it with her middle in its middle, as (across, down, the columns
# that get a ground shadow).
FRAME = (60, 46)
FACING = (18, 12, (24, 51))
PLACES = {
    "sleep": (10, 14, (11, 49)), "walk": (14, 15, (15, 48)), "stretch": (10, 15, (11, 52)), "pounce": (13, 15, (13, 50)),
    "leap": (13, 15, (14, 50)), "run": (13, 15, (14, 50)), "dangle": (18, -1, None), "fall": (18, 4, None),
}
EYES_AT, EYES_SIZE = (4, 7), (16, 10)
# The part of her face that the app's mouths cover. It takes in her eyes, because a yawn closes them.
MOUTH_AT, MOUTH_SIZE = (4, 11), (16, 11)
SCRUFF = (29, 3)
HEART_AT, PURR_AT, ZS_AT = (26, 11), (38, 17), ((25, 27), (31, 18))
# The animations with her eyes already drawn, because her head is not where it is when she sits.
OWN_EYES = ("dangle", "fall")


def framed(g, pose="sit"):
    """A drawing at the app's size, with its ground shadow. Poses that are not in PLACES sit facing you."""
    across, down, shadow = PLACES.get(pose, FACING)
    out = blank(*FRAME)
    for (x, y), ch in g.items():
        x, y = x + across, y + down
        assert 0 <= x < FRAME[0] and 0 <= y < FRAME[1], f"{pose} does not fit its frame: {x}, {y}"
        out[y][x] = ch
    if shadow:
        ground_shadow(out, *shadow)
    return out


def animations():
    """Her frames for the app, by its animation names, with no eyes where the app draws them."""
    drawn = POSES | {
        "sit": [front(NO_EYES, tail=tail) for tail in ("rest", "up", "down")] + [front(NO_EYES, ears="flick")],
        "knead": [front(NO_EYES, lift=(side, 2)) for side in ("left", "right")],
    }
    return {name.replace("-", "."): [framed(g, name) for g in frames] for name, frames in drawn.items()}


def both_eyes(eyes):
    """A pair of eyes as 1 image for the app."""
    g = blank(*EYES_SIZE)
    (left, left_top), (right, right_top) = eyes
    stamp(g, left, 0, left_top - EYES_AT[1])
    return stamp(g, right, EYES_SIZE[0] - len(right[0]), right_top - EYES_AT[1])


def over_the_smile(g, eyes):
    """What the app draws over the sitting frame, with these eyes on it, to turn it into the drawing g."""
    before, out = front(eyes), blank(*MOUTH_SIZE)
    for y, row in enumerate(out):
        for x in range(len(row)):
            at = x + MOUTH_AT[0], y + MOUTH_AT[1]
            if at in g and g[at] != before.get(at):
                row[x] = g[at]
    return out


def face_parts():
    """Her eyes and mouths for the app, by its names."""
    return {
        "eyes-open": {gaze: both_eyes(eyes) for gaze, eyes in GAZE.items()},
        "eyes": {"hunting": both_eyes(BIG), "happy": both_eyes(PLEASED), "closed": both_eyes(SHUT),
                 "fed-up": both_eyes(FED_UP), "scared": both_eyes(OPEN)},
        "mouths": {
            "open": over_the_smile(laughing(), PLEASED),
            # The app cannot tip her head back, so this is the yawn with her head level.
            "yawn": over_the_smile(yawning(0, "up"), SHUT),
            "tongue": over_the_smile(front(mouth=TONGUE), OPEN),
            "flat": over_the_smile(front(FED_UP, FLAT), FED_UP),
        },
        "eyes-at": [(EYES_AT[0] + FACING[0], EYES_AT[1] + FACING[1])],
        "mouth-at": (MOUTH_AT[0] + FACING[0], MOUTH_AT[1] + FACING[1]),
    }
