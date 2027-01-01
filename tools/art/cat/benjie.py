"""Benjie, the ginger cat: his face, and every frame the app draws him with.

He was redrawn on 29 December 2026, with a kitten's body, tall ears and tufted cheeks. His sitting and side-on bodies are
2 drawings, below and in benjie_side.py, that the user picked. Every other pose is made by moving their parts, so
start from them for a new one. Bodies built from plain shapes were turned down. He is 5 months old, so his eyes are big for
his head. The faces and moods the app does not use are in tools/video/faces.

A drawing here is a dict of palette letters by (x, y), so its parts can move apart and go past the edges.
"""
from cat import benjie_side, dangling
from cat.benjie_side import closed, limb, outlined_shape, read, striped_tail
from pixels import blank, grid, ground_shadow, stamp


def rows(text):
    """A drawing from its rows, separated by spaces."""
    return [list(row) for row in text.split()]


# Sitting, facing you.
SITTING = read("""
......XX........XX..............
.....XhhX......XooX.............
....XhhhX.XX...XoooX............
....XhPhhXooX.XooPoX............
...XhPPphXXoXXXopPPoX...........
...XhPPPhoonnoooPPPoX...........
..XhPPPSooonnoooSPPPoX..........
..XhhPooooonnoooooPooX..........
..XhoooooooooooooooooX..........
..XooXXXXooooooXXXXooX..........
.XooXWWkkXooooXWWkkXooX.........
XoonXWkkkXooooXWkkkXnooX........
.XXoXkkkWXooooXkkkWXoXX.........
..XooG11GCCCCCCG11GooX..........
.XoooooCCCCPPCCCCoooooX.........
.XXooooCC5CCCC5CCooooXX..XXXX...
...XnooCCC5555CCCoonX...XhhhoX..
....XXnoCCCCCCCConXX....XhhoooX.
......XXccccccccXXX.....XhoooonX
......XnccccccccnnnX.....XXooooX
......XoCCCCCCCCoonnX......XnnnX
......XoCCCCCCCooooonX.....XnnnX
......XooCCCCCooooonooX....XoooX
......XoocCCCoooonnoonnX...XnnoX
......XnoocCcooonSoonnnX..XonnnX
.....XnXooocXoooXooooooXXXooonX.
....XccXCCcSXCCCXXnooooSnnnooX..
....XccXCCCSCCCCXCCCoooSnnnnX...
.....XXXCcCXCccCXCcCcooXXXXX....
........XXXXXXXXXXXXXXX.........
""")
# His head with 1 ear folded over.
FOLDED_EAR = read("""
......XX................
.....XhhX...............
....XhhhX.XX............
....XhPhhXooX...XXXX....
...XhPPphXXoXXXXooooXX..
...XhPPPhoonnonoXoooooX.
..XhPPPSooonnonooXXoooX.
..XhhPooooonnooooooXooX.
..XhooooooooooooooooXnnX
..XooXXXXooooooXXXXooXXX
.XooXWWkkXooooXWWkkXooX.
XoonXWkkkXooooXWkkkXnooX
.XXoXkkkWXooooXkkkWXoXX.
..XooG11GCCCCCCG11GooX..
.XoooooCCCCPPCCCCoooooX.
.XXooooCC5CCCC5CCooooXX.
...XnooCCC5555CCCoonX...
....XXnoCCCCCCCConXX....
""")

# Eye drawings. The glints stay on the left of both eyes, so a pair is the same drawing twice and not mirrored.
OPEN = grid("""
.XXXX.
XWWkkX
XWkkkX
XkkkWX
.G11G.
""")
SHUT = grid("""
......
XXXXXX
.S..S.
""")
SMILING = grid("""
.XXXX.
X....X
""")
BIG = grid("""
.XXXX.
XWWkkX
XWWkkX
XkkkkX
XkkkWX
.G11G.
""")
TALL = grid("""
.XXXX.
XWWkkX
XWkkkX
XkkkkX
XkkkkX
XkkkWX
.G11G.
""")

# Mouths, each with the nose.
SMILE = grid("""
...PP...
.5....5.
..5555..
""")
SMALL_MOUTH = grid("""
...PP...
..5..5..
...55...
""")
LAUGH = grid("""
...PP...
.m....m.
.mmmmmm.
..mPPm..
...mm...
""")
DASH = grid("""
...PP...
........
...55...
""")
OH = grid("""
...PP...
...mm...
...mm...
""")
TONGUE_2 = grid("""
...PP...
.5....5.
..5555..
....Pp..
....Pp..
""")

# Eyes, each with its top row on a head that sits straight, counted from 1 at the tips of his ears.
# The black slides left or right inside the eye, and the whole eye moves up or down. Straight ahead keeps its green
# strip.
LOOK_LEFT = rows(".XXXX. XWWkGX XWkkGX XkkkGX .11GG.")
LOOK_RIGHT = rows(".XXXX. XGWWkX XGWkkX XGkkkX .GG11.")
LOOK_UP = rows(".XXXX. XWWkkX XWkkkX XkkkWX XG11GX .GGGG.")
EYES = {
    (-1, -1): (LOOK_LEFT, 9), (0, -1): (LOOK_UP, 9), (1, -1): (LOOK_RIGHT, 9),
    (-1, 0): (LOOK_LEFT, 10), (0, 0): (OPEN, 10), (1, 0): (LOOK_RIGHT, 10),
    (-1, 1): (LOOK_LEFT, 11), (0, 1): (OPEN, 11), (1, 1): (LOOK_RIGHT, 11),
}
AHEAD = EYES[(0, 0)]
HUGE = rows(".XXXXX. XWWkkkX XWWkkkX XkkkkkX XkkkkWX XkkkkkX .G111G.")
HUNTING = (HUGE, 8)
WIDE = (BIG, 9)
SCARED = (TALL, 8)
LIDDED = (rows("XXXXXX XWkkkX XkkkWX .G11G."), 11)
FED_UP = (rows("XXXXXX XGkkGX .G11G."), 12)
HAPPY = (SMILING, 12)
CONTENT = (rows("X....X .XXXX."), 12)
NO_EYES = (blank(1, 1), 1)

YAWN = rows("...PP... ........ ...mm... ..mmmm.. ..mmmm.. ..mPPm.. ...mm...")

HEAD = {(x, y): ch for (x, y), ch in SITTING.items() if y < 18 and x < 24}
BODY = {(x, y): ch for (x, y), ch in SITTING.items() if y >= 18 and x < 24}
TAIL = {(x, y): ch for (x, y), ch in SITTING.items() if x >= 24}
SKULL = {(x, y): ch for (x, y), ch in HEAD.items() if y >= 8}
EARS = {
    "up": {(x, y): ch for (x, y), ch in HEAD.items() if y < 8},
    # stretched a pixel taller
    "perked": {(x, y - 1 if y <= 5 else y): ch for (x, y), ch in HEAD.items() if y < 8}
    | {(x, y): ch for (x, y), ch in HEAD.items() if y == 5},
    "half": read("""
..XXX..............XXX..
.XhhhX....XX......XoooX.
.XhPhhX..XooX....XooPoX.
.XhPPhXXXXXoXXXXXXoPPoX.
..XhPPhoooonnooooPPPoX..
..XhPPhoooonnoooooPPoX..
..XhhPooooonnoooooPooX..
""", 0, 1),
    "back": read("""
..........XX............
XXXX.....XooX.......XXXX
XhhhXX..XXXoXXXX..XXoooX
XhPPhhXXooonnoooXXooPPoX
.XhPPPhoooonnoooooPPPoX.
..XhPPhoooonnoooooPPoX..
""", 0, 2),
}


def puffed_tail(spikes):
    """His tail fluffed out a pixel all round, and with spikes when he has had a real fright."""
    def around(fur):
        return {(x + a, y + b) for x, y in fur for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(fur)

    fur = {(x, y): ch for (x, y), ch in TAIL.items() if ch != "X" and y <= 24}
    big = fur | {(x, y): "n" if y // 3 % 2 else "o" for x, y in around(fur) if x >= 25}
    if spikes:
        inside = set(big)
        big |= {(x, y): "o" for x, y in around(big)
                if y % 3 == 1 and (x >= 25 and (x + 1, y) in inside or (x - 1, y) in inside)}
    base = {(x, y): ch for (x, y), ch in TAIL.items() if y > 24}
    return base | big | {(x, y): "X" for x, y in around(big) if x >= 24}


TAILS = {
    "rest": TAIL,
    "up": {(x, y - 4 if y <= 20 else y): ch for (x, y), ch in TAIL.items()}
    | {(x, y - 3): ch for (x, y), ch in TAIL.items() if 20 <= y <= 23},
    "down": read("""
XXXXXX.....
nnoonnXXXX.
nnoonnoohhX
nnoonnoohhX
XXXXXXXXXX.
""", 24, 25),
    "half": puffed_tail(spikes=False),
    "puff": puffed_tail(spikes=True),
}


def with_paw_lifted(body, side, lift, floor=29):
    """The body with 1 front paw picked up off the ground. floor is the row under the paws."""
    left, right = (8, 10) if side == "left" else (13, 15)
    out = dict(body)
    for x in range(left, right + 1):
        for y in range(floor - 3 - lift, floor + 1):
            out.pop((x, y), None)
        out[(x, floor - 4 - lift)] = "S"
        out[(x, floor - lift)] = "X"
        for y in range(floor - 3, floor):
            out[(x, y - lift)] = body[(x, y)]
    for y in range(floor - 3 - lift, floor - lift):
        out[(left - 1, y)] = out[(right + 1, y)] = "X"
    out[(12, floor - 2)] = out[(12, floor - 1)] = "X"  # the edge of the paw still on the ground
    return out


def face(left=AHEAD, right=None, mouth=SMILE, ears="up", right_x=None, folded=False, lean=0, drop=0, tail="rest",
         lift=None, sway=0, jaw=0):
    """Benjie sitting and facing you.

    An eye is (drawing, its top row), and right is the same as left if left out. ears is a name in EARS, and folded flops
    one over. lean and drop move his head, and sway moves his body under it. lift is a front paw in the air, as (side,
    pixels). jaw lowers his chin by that many rows, for a mouth that is wide open.
    """
    right = right or left
    if right_x is None:
        right_x = 13 if right[0] is HUGE else 14
    head = dict(FOLDED_EAR) if folded else EARS[ears] | SKULL
    for x0 in (4, 14):
        for y in range(9, 14):
            for x in range(x0, x0 + 6):
                if head[(x, y)] != "C":
                    head[(x, y)] = "o"
    for y in range(14, 18):
        for x in range(8, 16):
            head[(x, y)] = "C"
    for row in range(jaw):  # his chin gets narrower on the way down, so it stays round
        for x in range(6 + row, 18 - row):
            edge = min(x - 6 - row, 17 - row - x)
            head[(x, 18 + row)] = "XoC"[min(edge, 2)]
    if jaw:
        head |= {(x, 18 + jaw): "c" for x in range(6 + jaw, 18 - jaw)}
    for drawing, x0, y0 in ((left[0], 4, left[1] - 1), (right[0], right_x, right[1] - 1), (mouth, 8, 14)):
        head |= read(drawing, x0, y0)

    body = with_paw_lifted(BODY, *lift) if lift else dict(BODY)
    if sway:
        body = {(x + sway if y < 25 else x, y): ch for (x, y), ch in body.items()}
    for y in range(18 + drop, 18):  # his neck, when his head is raised
        body |= {(x, y): "X" if x in (7, 16) else "c" for x in range(7, 17)}
    return TAILS[tail] | body | {(x + lean, y + drop): ch for (x, y), ch in head.items()}


def laughing(eyes=HAPPY):
    return face(eyes, mouth=LAUGH, jaw=2)


def yawning():
    return face(CONTENT, mouth=YAWN, jaw=3, drop=-2, ears="half")


def without_paw(g, side, floor=29):
    """Takes away the front paw that is in the air, leaving the fur behind it. floor is the row under the paws."""
    for x in range(8, 12) if side == "left" else range(13, 16):
        for up, ch in ((4, "C"), (3, "c"), (2, "c"), (1, "X")):
            g[(x, floor - up)] = ch
        g.pop((x, floor), None)
    return g


# Sinking, rearing up with a paw high, the swipe, the follow-through, and settling back. The paw is given for the left.
SWATS = [
    dict(drop=2, lean=1), dict(drop=-1, lean=1, paw=[(9.5, 22), (3, 19), (-1.5, 11)]),
    dict(drop=1, lean=-1, tail="up", paw=[(9.5, 22.5), (3, 21), (-4, 18)]),
    dict(drop=2, lean=-1, tail="up", paw=[(9.5, 23), (4, 24), (-2, 26)]), dict(drop=0, lean=0),
]


def swat(side, i):
    pose, way = SWATS[i], 1 if side == "left" else -1
    g = face(HUNTING if i < 4 else WIDE, ears="back" if i < 4 else "up", drop=pose["drop"], lean=pose["lean"] * way,
             # the right paw would tangle with the tail curled up that side
             tail=pose.get("tail", "rest") if side == "left" else "down")
    if "paw" in pose:
        limb(without_paw(g, side), [(x if way > 0 else 23.5 - x, y) for x, y in pose["paw"]])
    return g


# The front leg while he washes: 2 licks, then wiping his cheek and over his ear.
WASHING = [[(8, 24.5), (4.6, 23.4), (6.6, 19.6)], [(8, 24.5), (4.6, 23.4), (6.6, 21)],
           [(8.5, 24.5), (3.5, 21), (4.6, 15)], [(8.5, 24), (2.2, 17), (4.2, 8.5)]]


def groom(i):
    """Licking the paw (0 with the tongue out, 1 in), then wiping the cheek (2) and over the ear (3)."""
    g = face(CONTENT, drop=(2, 1, 2, 3)[i], lean=0 if i < 2 else 1, ears="half" if i == 3 else "up")
    limb(without_paw(g, "left"), WASHING[i], radii=(2.7, 2.5, 2.7), white=3.8)
    if i == 0:
        g |= read([".PPP", "PPp."], 8, 19)
    return g


BELLY = 11.8  # the middle of his body when he is off the ground


def off_the_ground(eyes, mouth, ears, sideways, legs, arms, tail, tail_width=2.2, arm_radii=(2.5, 2.4, 2.5)):
    """Facing you in the air. sideways(y) is how far his body is pushed over at that height."""
    g = {}
    striped_tail(g, tail, tail_width)
    for leg in legs:
        limb(g, leg, join=0)

    def fur(x, y):
        across = x + .5 - BELLY - sideways(y)
        if (across / 3.9) ** 2 + ((y - 23.5) / 7.5) ** 2 <= 1:
            return "C"
        return "n" if y in (21, 24, 27) and abs(across) > 4.8 else "o"

    outlined_shape(g, "capsule", [[(BELLY + sideways(y), y) for y in (17, 23, 28)], [5.6, 6.3, 6.6]], fur)
    for arm in arms:
        limb(g, arm, radii=arm_radii, white=3.2, join=2.6)
    head = {(x, y): ch for (x, y), ch in face(eyes, mouth=mouth, ears=ears).items()
            if y < 18 and x < 24 and (x, y) not in BODY}
    return closed(g | head)


def dangle(lean, swing):
    """Held up by the scruff, on the shared cats' grid of leans and swings. His body leans from the neck, and his legs
    and tail swing on from it."""
    def sideways(y, loose=1.0):
        return lean * .13 * max(0, y - 16) + swing * .19 * loose * max(0, y - 28)

    def at(x, y):
        return x + sideways(y), y

    def paw(x, y):  # his front legs are short, so they swing about half as far
        return x + lean * .13 * (y - 16) + swing * .15 * (y - 20), y

    return off_the_ground(
        FED_UP, DASH, "half", sideways,
        [[at(BELLY + 3.6 * way, 28), at(BELLY + 4 * way, 33), at(BELLY + 3.8 * way, 37)] for way in (-1, 1)],
        [[paw(BELLY + 4.2 * way, 20), paw(BELLY + 4.6 * way, 23), paw(BELLY + 3.4 * way, 26)] for way in (-1, 1)],
        [at(12, 29), at(12.5, 35), at(11.5, 40.5)])


def fall(i):
    """Let go: legs flung out and tail puffed up."""
    out = (.7, 1)[i]
    return off_the_ground(
        SCARED, OH, "back", lambda y: 0,
        [[(BELLY + 3.6 * way, 28), (BELLY + (4 + 3.5 * out) * way, 33 - 2 * out),
          (BELLY + (3.8 + 6.5 * out) * way, 37 - 4 * out)] for way in (-1, 1)],
        [[(BELLY + 4.2 * way, 20), (BELLY + (4.6 + 4 * out) * way, 23 - 2 * out),
          (BELLY + (3.4 + 8.5 * out) * way, 26 - 5 * out)] for way in (-1, 1)],
        [(16, 27), (23, 25), (27, 19), (26, 12)], 2.9, (3, 2.9, 2.9))


def asleep(breath, left=CONTENT, right=None, mouth=SMILE):
    """Curled up with his chin down and his tail round the front. breath is 0 or 1, and his back rises on 1."""
    def back(x, y):
        for sx, sy in ((23, 14), (27, 15), (31, 18)):
            if sx <= x <= sx + 1 and sy <= y + breath <= sy + 2:
                return "n"
        return "h" if y < 13 - breath and x < 27 else "o"

    def haunch(x, y):
        return "n" if (x, y + breath) in ((30, 19), (31, 19), (31, 20), (32, 20), (32, 23), (33, 23)) else "o"

    g = {}
    outlined_shape(g, "ellipse", [22, 21.2 - breath / 2, 14.6, 9.3 + breath / 2], back)
    outlined_shape(g, "ellipse", [28, 23 - breath / 2, 7.2, 6.4 + breath / 2], haunch, lambda x, y: x > 29 or y > 24)
    g |= {(x, y + 8): ch for (x, y), ch in face(left, right, mouth, ears="half").items()
          if y < 18 and x < 24 and (x, y) not in BODY}
    striped_tail(g, [(35, 24), (33, 28.2), (24, 28.6), (15, 28.8), (8, 28.6), (4.6, 27)], 2.4)
    return g


POSES = {
    "sit": [face(tail=tail) for tail in ("rest", "up", "down")] + [face(folded=True)],
    "swat-left": [swat("left", i) for i in range(5)],
    "swat-right": [swat("right", i) for i in range(5)],
    "sleep": [asleep(0), asleep(1)],
    "walk": [benjie_side.walk(i) for i in range(benjie_side.STEPS)],
    "groom": [groom(i) for i in range(4)],
    "knead": [face(HAPPY, lift=(side, 2)) for side in ("left", "right")],
    "crouch": [face(HUNTING, ears="back", drop=5, lean=lean, sway=-lean) for lean in (-1, 1)],
    "stretch": [benjie_side.stretch()],
    # Sinking, flat to the ground, then wiggling his bottom.
    "pounce": [benjie_side.crouch(down) for down in (.4, .7, 1)]
    + [benjie_side.crouch(1, rump, flick) for rump, flick in ((-1, 0), (0, 1), (1, 2), (0, 1))],
    "leap": [benjie_side.gallop(benjie_side.LEAP)],
    "run": [benjie_side.gallop(stride) for stride in benjie_side.GALLOP],
    "dangle": [dangle(lean, swing) for lean in range(-dangling.LEANS, dangling.LEANS + 1)
               for swing in range(-dangling.SWINGS, dangling.SWINGS + 1)],
    "fall": [fall(0), fall(1)],
}

# The app needs all his frames at 1 size: wide enough for him at full stretch, and tall enough to hang. Each pose goes on it
# with his middle in its middle, as (across, down, the columns that get a ground shadow).
FRAME = (56, 42)
FACING = (16, 12, (22, 48))
PLACES = {
    "sleep": (10, 11, (11, 47)), "walk": (12, 15, (14, 42)), "stretch": (9, 14, (11, 46)), "pounce": (13, 15, (14, 45)),
    "leap": (13, 15, (14, 45)), "run": (13, 15, (14, 45)), "dangle": (16, -1, None), "fall": (16, 5, None),
}
EYES_AT, EYES_SIZE = (4, 7), (16, 10)
# The part of his face that the app's mouths cover. It takes in his eyes, because a yawn closes them.
MOUTH_AT, MOUTH_SIZE = (4, 11), (16, 11)
SCRUFF = (27, 3)
HEART_AT, PURR_AT, ZS_AT = (24, 11), (36, 17), ((25, 24), (31, 15))
# The animations with his eyes already drawn, which the app must not draw again. It can draw the eyes only in the place they
# have when he sits, and his head is higher up when he is held.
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
    """His frames for the app, by its animation names, with no eyes where the app draws them."""
    drawn = POSES | {
        "sit": [face(NO_EYES, tail=tail) for tail in ("rest", "up", "down")] + [face(NO_EYES, folded=True)],
        "knead": [face(NO_EYES, lift=(side, 2)) for side in ("left", "right")],
    }
    return {name.replace("-", "."): [framed(g, name) for g in frames] for name, frames in drawn.items()}


def both_eyes(eyes):
    """A pair of eyes as 1 image for the app."""
    drawing, top = eyes
    g = blank(*EYES_SIZE)
    stamp(g, drawing, 0, top - 1 - EYES_AT[1])
    return stamp(g, drawing, (13 if drawing is HUGE else 14) - EYES_AT[0], top - 1 - EYES_AT[1])


def over_the_smile(g, eyes):
    """What the app draws over the sitting frame, with these eyes on it, to turn it into the drawing g."""
    before, out = face(eyes), blank(*MOUTH_SIZE)
    for y, row in enumerate(out):
        for x in range(len(row)):
            at = x + MOUTH_AT[0], y + MOUTH_AT[1]
            if at in g and g[at] != before.get(at):
                row[x] = g[at]
    return out


def face_parts():
    """His eyes and mouths for the app, by its names."""
    return {
        "eyes-open": {gaze: both_eyes(EYES[gaze]) for gaze in ((x, y) for x in (-1, 0, 1) for y in (-1, 0, 1))},
        "eyes": {"hunting": both_eyes(HUNTING), "happy": both_eyes(HAPPY), "closed": both_eyes((SHUT, 12)),
                 "fed-up": both_eyes(FED_UP), "scared": both_eyes(SCARED)},
        "mouths": {
            "open": over_the_smile(laughing(), HAPPY),
            # The app cannot tip his head back, so this is the yawn with his head level.
            "yawn": over_the_smile(face(CONTENT, mouth=YAWN, jaw=3), (SHUT, 12)),
            "tongue": over_the_smile(face(mouth=TONGUE_2), AHEAD),
            "flat": over_the_smile(face(FED_UP, mouth=DASH), FED_UP),
        },
        "eyes-at": [(EYES_AT[0] + FACING[0], EYES_AT[1] + FACING[1])],
        "mouth-at": (MOUTH_AT[0] + FACING[0], MOUTH_AT[1] + FACING[1]),
    }
