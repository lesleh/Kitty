"""Benjie, the ginger cat: his face, and the 76 frames the app draws him with.

His body is the ginger coat's from sitting.py, walking.py, sleeping.py and dangling.py, with glossy eyes and a
soft mouth in place of the usual ones. He is 5 months old, so his eyes are big for his head. The faces and moods the app does not
use, and the clips that try them out, are in tools/video/faces.
"""
from cat import dangling, sitting, sleeping, walking
from pixels import blank, grid, stamp


def rows(text):
    """A drawing from its rows, separated by spaces."""
    return [list(row) for row in text.split()]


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

# Eyes, each with its top row on a head that sits straight.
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

GRIN = rows("...PP... .mWmmWm. ..mPPm.. ...mm...")
YAWN = rows("...PP... .mmmmmm. .mWmmWm. .mPPPPm. ..mPPm.. ...mm...")


def clean_face(g, dx=0, dy=0):
    """Gives a frame that faces you a clean muzzle, and plainer forehead stripes than the other coats have."""
    for y in range(15 + dy, 19 + dy):
        for x in range(12 + dx, 20 + dx):
            if g[y][x] not in "XS":
                g[y][x] = "C"
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8)):
        g[y + dy][x + dx] = "o"
    for x, y in ((15, 6), (16, 6), (15, 7), (16, 7), (12, 6), (12, 7), (19, 6), (19, 7)):
        if g[y + dy][x + dx] not in "XSP":
            g[y + dy][x + dx] = "n"


def with_face(g, eyes, mouth, dx=0, dy=0):
    """The new face drawn over a frame that faces you, with the head dx, dy from where it sits straight."""
    g = [row[:] for row in g]
    clean_face(g, dx, dy)
    stamp(g, mouth, 12 + dx, 15 + dy)
    eye, top = eyes
    stamp(g, eye, 8 + dx, top + dy)
    stamp(g, eye, (17 if eye is HUGE else 18) + dx, top + dy)
    return g


def front(pose, eyes, mouth):
    """A sitting pose, as sitting.body takes it, with the new face."""
    c, g, ears = sitting.body(pose.get("tail", "rest"), pose)
    old_face = ("mouth", "tongue")
    g = sitting.finish(c, g, ears, {k: v for k, v in pose.items() if k not in old_face}, None)
    drawn = with_face(g, eyes, mouth, pose.get("lean", 0), pose.get("drop", 0))
    if pose.get("paw_in_front"):
        for y in range(32):
            for x in range(32):
                if c.part[y][x] == "swatleg":
                    drawn[y][x] = g[y][x]
    return drawn


def swat(side, i):
    pose = sitting.swat_pose(side, i)
    return front(pose, HUNTING, GRIN) if i < 4 else front(pose, WIDE, SMILE)


def groom(i):
    """Licking the paw (0 with the tongue out, 1 in), then wiping the cheek (2) and over the ear (3)."""
    pose = dict(sitting.GROOM_FRAMES[i], side="left")
    licking = i < 2
    if licking:
        pose["paw"] = [sitting.SHOULDER, (11.0, 20.6), (12.6, 18.4 + .6 * i)]
    c, _, _ = sitting.body("rest", pose)
    g = front(pose, CONTENT if licking else NO_EYES, rows("...PP...") if licking else SMALL_MOUTH)
    if not licking:  # the other eye is behind the paw
        stamp(g, CONTENT[0], 18 + pose["lean"], CONTENT[1])
    # The paw is white on a white muzzle, so it gets an edge.
    paw = {(x, y) for y in range(32) for x in range(32) if c.part[y][x] == "swatleg"}
    edge = {(x + dx, y + dy) for x, y in paw if g[y][x] not in "XS" for dx, dy in ((1, 0), (-1, 0), (0, -1))} - paw
    for x, y in edge:
        if y < 20 and g[y][x] not in ".X":
            g[y][x] = "S"
    if licking:
        tongue = ((14, 16, "P"), (15, 16, "P"), (13, 16, "P"), (13, 17, "P"), (14, 17, "p"))
        mouth = ((14, 16, "5"), (15, 17, "5"), (16, 17, "5"), (17, 16, "5"))
        for x, y, ch in tongue if i == 0 else mouth:
            g[y][x] = ch
    return g


# The side-on head: turned a little away, so the far eye is narrower.
SIDE_OPEN = (OPEN, (17, 10)), (rows(".XXX. XWkkX XkkkX XkkWX .G1G."), (25, 10))
# The front's huge eyes covered his ear and looked like sunglasses, so these are a size smaller.
SIDE_HUNTING = (BIG, (17, 9)), (rows(".XXX. XWWkX XWkkX XkkkX XkkWX .G1G."), (25, 9))
SIDE_SHUT = (rows("X....X .XXXX."), (17, 12)), (rows("X..X .XX."), (25, 12))
SIDE_SMILE = rows("...PP. 5....5 .5555.")
SIDE_GRIN = rows("...PP. .mWmm. .mPPm. ..mm..")
SIDE_SMALL_MOUTH = rows("...PP. ..55..")


def side(spec, eyes, mouth):
    """A side-on pose: a walking frame's number, or a spec that walking.side takes."""
    old = walking.NEAR_EYE, walking.FAR_EYE, walking.MUZZLE
    walking.NEAR_EYE, walking.FAR_EYE, walking.MUZZLE = blank(5, 6), blank(4, 6), blank(6, 4)
    try:
        if isinstance(spec, int):
            g, (dx, dy) = walking.walk(spec), (0, walking.BOB[spec])
        else:
            g, (dx, dy) = walking.side(dict(spec, eyes=(blank(5, 6), blank(4, 6)))), spec["head"]
    finally:
        walking.NEAR_EYE, walking.FAR_EYE, walking.MUZZLE = old
    for y, x0, x1 in ((15, 23, 28), (16, 22, 29), (17, 22, 29), (18, 22, 28), (19, 22, 27)):
        for x in range(x0 + dx, x1 + dx + 1):
            if g[y + dy][x] not in "XS._":
                g[y + dy][x] = "C"
    for eye, (x, y) in eyes:
        stamp(g, eye, x + dx, y + dy)
    stamp(g, mouth, 22 + dx, 15 + dy)
    # keep the outline whole down the front of the face
    for y in range(min(10, eyes[0][1][1]) + dy, 19 + dy):
        x = max(x for x in range(32) if g[y][x] not in "._")
        if x >= 27 + dx:
            g[y][x] = "X"
    return g


DOZING = rows("X...X .XXX.")
DROWSY = rows("XXXXX XkkWX .G1G.")
SLEEPING_MOUTHS = {
    "smile": rows("..PP.. 5....5 .5555."), "open": rows("..PP.. ..mm.. ..mm.."),
    "tongue": rows("..PP.. 5....5 .555P. ....P."),
}


def asleep(breath, left=DOZING, right=DOZING, mouth="smile"):
    old = sleeping.CLOSED_EYES, sleeping.MUZZLE
    sleeping.CLOSED_EYES, sleeping.MUZZLE = [], {}
    try:
        g = sleeping.sleeping(breath)
    finally:
        sleeping.CLOSED_EYES, sleeping.MUZZLE = old
    for y, x0, x1 in ((24, 8, 13), (25, 7, 14), (26, 7, 14), (27, 8, 13)):
        for x in range(x0, x1 + 1):
            if g[y][x] not in "XS.":
                g[y][x] = "C"
    stamp(g, left, 5, 22)
    stamp(g, right, 13, 22)
    return stamp(g, SLEEPING_MOUTHS[mouth], 8, 24)


POSES = {
    "sit": [front({"tail": tail}, AHEAD, SMILE) for tail in ("rest", "up", "down")]
    + [front({"ear_flick": True}, AHEAD, SMILE)],
    "swat-left": [swat("left", i) for i in range(5)],
    "swat-right": [swat("right", i) for i in range(5)],
    "sleep": [asleep(0), asleep(1)],
    "walk": [side(i, SIDE_OPEN, SIDE_SMILE) for i in range(4)],
    "groom": [groom(i) for i in range(4)],
    "knead": [front({"lift_legs": legs}, HAPPY, SMILE) for legs in ((3, 0), (0, 3))],
    "crouch": [front(dict(lean=lean, drop=1, ears_back=True), HUNTING, GRIN) for lean in (-1, 1)],
    "stretch": [side(walking.STRETCH, SIDE_SHUT, SIDE_SMALL_MOUTH)],
    "pounce": [side(spec, SIDE_HUNTING, SIDE_GRIN) for spec in walking.POUNCE],
    "leap": [side(walking.LEAP, SIDE_HUNTING, SIDE_GRIN)],
    "run": [side(spec, SIDE_HUNTING, SIDE_GRIN) for spec in walking.GALLOP],
    "dangle": [with_face(g, FED_UP, DASH) for g in dangling.frames()],
    "fall": [with_face(g, SCARED, OH) for g in dangling.fall_frames()],
}

# The app draws the eyes itself over these animations, and sometimes a mouth over his smile. Both his eyes are 1 image,
# because the huge ones are closer together than the rest.
EYES_AT, EYES_SIZE = (8, 8), (16, 10)
MOUTH_AT = (12, 15)
APP_MOUTHS = {
    "open": LAUGH,
    "yawn": YAWN,
    "tongue": TONGUE_2,
    "flat": rows("...PP... .CCCCCC. ..C55C.."),
}


def animations():
    """His frames for the app, by its animation names, with no eyes where the app draws them."""
    drawn = {name.replace("-", "."): frames for name, frames in POSES.items()}
    return drawn | {
        "sit": [front({"tail": tail}, NO_EYES, SMILE) for tail in ("rest", "up", "down")]
        + [front({"ear_flick": True}, NO_EYES, SMILE)],
        "knead": [front({"lift_legs": legs}, NO_EYES, SMILE) for legs in ((3, 0), (0, 3))],
        "dangle": [with_face(g, NO_EYES, DASH) for g in dangling.frames()],
        "fall": [with_face(g, NO_EYES, OH) for g in dangling.fall_frames()],
    }


def both_eyes(eyes):
    """A pair of eyes as 1 image for the app."""
    drawing, top = eyes
    left, first = EYES_AT
    g = blank(*EYES_SIZE)
    stamp(g, drawing, 0, top - first)
    return stamp(g, drawing, (17 if drawing is HUGE else 18) - left, top - first)


def face():
    """His eyes and mouths for the app, by its names."""
    return {
        "eyes-open": {gaze: both_eyes(EYES[gaze]) for gaze in ((x, y) for x in (-1, 0, 1) for y in (-1, 0, 1))},
        "eyes": {"hunting": both_eyes(HUNTING), "happy": both_eyes(HAPPY), "closed": both_eyes((SHUT, 12)),
                 "fed-up": both_eyes(FED_UP), "scared": both_eyes(SCARED)},
        "mouths": APP_MOUTHS,
        "eyes-at": [EYES_AT],
        "mouth-at": MOUTH_AT,
    }
