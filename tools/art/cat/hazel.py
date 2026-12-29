"""Hazel, the calico cat: her face, and the 76 frames the app draws her with.

She is an adult, so she has a build of her own and is not Benjie in other colours: taller, with a smaller head, cheek
tufts, a longer back, longer legs and a big tail. POSES holds her frames by the app's animation names, in the app's
frame order, each drawn at the size it needs: 36x36 facing you, 48x36 side-on, 40x36 asleep, and 36x38 held or falling.
animations() lays them out at one size for the app. Her other expressions are in tools/video/faces/hazel.py.
"""
import math

from cat import coat as coats
from cat import dangling, walking
from cat.sitting import inner_ears
from pixels import blank, ground_shadow, stamp
from shapes import Canvas

MIDDLE = 17  # the column she is symmetrical about, facing you


def rows(text):
    """A drawing from its rows, separated by spaces."""
    return [list(row) for row in text.split()]


def mirrored(points):
    return [(2 * MIDDLE - x, y) for x, y in points]


def right_eye(eye):
    """A left eye mirrored, with its glints kept on the left."""
    result = [row[::-1] for row in eye]
    for new, old in zip(result, eye):
        glints = [ch for ch in old if ch in "Wk"]
        for i, ch in zip([i for i, ch in enumerate(new) if ch in "Wk"], glints):
            new[i] = ch
    return result


# Eyes facing you, as a left eye and a right eye, each with its top row on a head that sits straight.
def pair(eye, top):
    return (eye, top), (right_eye(eye), top)


OPEN = pair(rows("X..... .XXXX. .XWkkX .XkkkX .XkkWX ..I2I."), 9)
HALF_SHUT = pair(rows("XXXXXX .XWkkX .XkkWX ..I2I."), 10)
NEARLY_SHUT = pair(rows("XXXXXX .XkkWX ..I2I."), 11)
SHUT = pair(rows("X..... .X...X ..XXX."), 12)
PLEASED = pair(rows("..XXX. .X...X"), 13)
FED_UP = pair(rows("XXXXXX .XIkIX ..I2I."), 11)
BIG = pair(rows("X..... .XXXX. .XWWkX .XWkkX .XkkkX .XkkWX ..I2I."), 8)
CROSS = pair(rows("XX.... .XXXX. .XWkXX .XkkkX ..I2I."), 10)
GLANCING = (rows("XXXXXX .XWkIX .XkkIX ..2II."), 10), (rows("XXXXXX XWkIX. XkkIX. .2II.."), 10)
UNIMPRESSED = BIG[0], NEARLY_SHUT[1]
NO_EYES = (None, 0), (None, 0)
WASHING = (None, 0), SHUT[1]  # the paw covers the other eye

SMILE = rows("..PP.. 5....5 .5555.")
SMALL_SMILE = rows("..PP.. .5..5. ..55..")
FLAT = rows("..PP.. ...... ..55..")
SMIRK = rows("..PP.5 ....5. .555..")
POUT = rows("..PP.. ..55.. .5..5.")
NOSE = rows("..PP..")

EARS = [(8.6, 11), (9.0, 3.0), (14.8, 7.0)]
EARS_BACK = [(8.6, 11.2), (7.2, 4.0), (14.0, 7.2)]
EAR_FLICKED = [(25.4, 11), (28.0, 4.6), (19.6, 7.2)]
TAILS = {
    "rest": ([(22, 32), (28.0, 31.8), (31.2, 27.6), (31.4, 22.4), (30.2, 18.8)], [2.0, 2.9, 3.4, 3.2, 1.7]),
    "up": ([(22, 32), (28.0, 31.6), (31.4, 26.6), (31.6, 20), (30.6, 14.6)], [2.0, 2.9, 3.3, 3.1, 1.7]),
    "down": ([(22, 32), (26.6, 31.8), (30, 31.4), (33.4, 30.6)], [2.0, 2.7, 2.9, 1.7]),
}
CHEST_TUFTS = ((14, 21), (15, 22), (19, 21), (18, 22), (16, 24), (17, 25), (13, 23), (20, 23))


def every(g):
    return [(x, y) for y in range(len(g)) for x in range(len(g[0]))]


def draw_head(c, x, y, ears):
    c.ellipse("head", x, y, 8.8, 6.6)
    c.ellipse("head", x, y + 1.5, 7.4, 6.3)
    for way in (1, -1):  # 2 tufts on each cheek
        for tuft in ([(-7, .5), (-9.8, 3.6), (-4.5, 5.6)], [(-7.5, -1.5), (-10, 1.4), (-6, 3)]):
            c.poly("head", [(x + way * dx, y + dy) for dx, dy in tuft])
    for ear in ears:
        c.poly("head", ear)


def head_patches(x, y):
    return [coats.patch("head", x - 5.2, y - 5, 5.4, 5.6, coats.ORANGE),
            coats.patch("head", x + 5.4, y - 5.6, 5.2, 5.0, coats.BLACK)]


def clean_face(c, g, y_head):
    """Her white face is shaded only at the edge of the jaw."""
    for x, y in every(g):
        if c.part[y][x] == "head" and g[y][x] == "c" and y < y_head + 4.5:
            g[y][x] = "C"


def draw_features(g, eyes, mouth, dx=0, dy=0):
    for (eye, top), x in zip(eyes, (9, 19)):
        if eye:
            stamp(g, eye, x + dx, top + dy)
    stamp(g, mouth, 14 + dx, 15 + dy)


def closed_outline(g, c=None):
    """Closes the outline wherever a colour touches the background. Given the canvas, it leaves the head's tufts."""
    h, w = len(g), len(g[0])

    def empty(x, y):
        return not (0 <= x < w and 0 <= y < h) or g[y][x] == "."

    gaps = [(x, y) for x, y in every(g) if g[y][x] not in ".XSw" and not (c and c.part[y][x] == "head")
            and (empty(x + 1, y) or empty(x - 1, y) or empty(x, y + 1) or empty(x, y - 1))]
    for x, y in gaps:
        g[y][x] = "X"
    return g


def front(eyes=OPEN, mouth=SMILE, lean=0, drop=0, tail="rest", ears=EARS, flick=False, lifted=(0, 0),
          paw=None, side="left", smear=False, washing=False, pads=False, tongue=False):
    """Hazel sitting and facing you. `paw` is the elbow and paw of a raised front leg, given for the left side."""
    c = Canvas(36, 36)
    head_x, head_y, body_x, body_y = MIDDLE + lean, 12.6 + drop, lean / 2, drop / 2
    c.capsule("tail", *TAILS[tail])
    c.ellipse("body", 17 + body_x, 21.6 + body_y, 6.4, 5.4)
    c.ellipse("body", 17 + body_x / 2, 27 + body_y / 2, 7.2, 7)
    c.ellipse("body", 11.2, 30.4, 4.8, 4.1)
    c.ellipse("body", 22.8, 30.4, 4.8, 4.1)
    for name, x, lift in (("left", 15.2, lifted[0]), ("right", 18.8, lifted[1])):
        if not (paw and side == name):
            c.capsule(name, [(x, 25.5), (x, 33.2 - lift)], [1.9, 1.9])
    both_ears = [[(x + lean, y + drop) for x, y in ear] for ear in (ears, mirrored(ears))]
    if flick:
        both_ears[1] = EAR_FLICKED
    draw_head(c, head_x, head_y, both_ears)
    if paw:
        arm = [(13 + (body_x if side == "left" else -body_x), 23.4 + body_y)] + paw
        arm = arm if side == "left" else mirrored(arm)
        c.capsule("arm", arm, [2.5, 2.2, 2.0])
        c.ellipse("arm", *arm[-1], 2.75, 2.6)
    g = c.render()
    inner_ears(c, g, both_ears)
    coats.recolour(g, c.part, head_patches(head_x, head_y) + [
        coats.whole("tail", coats.BLACK),
        coats.patch("body", 10.6, 29.8, 5.2, 4.3, coats.BLACK),
        coats.patch("body", 22.6, 25.4, 3.6, 4.6, coats.ORANGE),
    ])
    for x, y in every(g):  # a white chest without hard lines at the tops of the legs, and white paws
        part = c.part[y][x]
        if part in ("left", "right", "body") and g[y][x] == "S" and y < 26.5:
            g[y][x] = "c"
        if part in ("left", "right") and y >= 33 and g[y][x] not in "XS":
            g[y][x] = "C"
    for x, y in CHEST_TUFTS:
        x, y = x + int(body_x), y + int(body_y)
        if c.part[y][x] == "body" and g[y][x] not in ".XS":
            g[y][x] = "c"
    clean_face(c, g, head_y)
    if paw:
        finish_arm(c, g, arm, washing, pads)
    behind = [row[:] for row in g]
    draw_features(g, eyes, mouth, lean, drop)
    if washing:
        arm_in_front(c, g, behind)
    if tongue:
        for x, y, ch in ((16, 16, "P"), (15, 16, "P"), (15, 17, "P"), (14, 17, "P"), (14, 18, "p"), (15, 18, "p")):
            g[y][x] = ch
    if smear:
        draw_smear(g, arm, side)
    return g


def finish_arm(c, g, arm, washing, pads):
    """Runs the shoulder into her chest, and puts toes or pads on the paw."""
    shoulder, paw = arm[0], arm[-1]
    for x, y in every(g):
        if c.part[y][x] != "arm":
            continue
        middle = x + .5, y + .5
        if g[y][x] == "S" and math.dist(middle, shoulder) < (2.3 if washing else 3.9):
            g[y][x] = "C"
        elif g[y][x] == "c" and math.dist(middle, paw) > 2:
            g[y][x] = "C"
    if washing:
        return
    x, y = int(paw[0]), int(paw[1])
    marks = ((-1, -1), (1, -1), (0, 1), (-1, 1), (1, 1)) if pads else ((-1, 1), (1, 1))
    for dx, dy in marks:
        if g[y + dy][x + dx] in "Cc":
            g[y + dy][x + dx] = "P" if pads else "S"


def arm_in_front(c, g, behind):
    """Brings the arm back over the features, with an edge so that it shows on her white face."""
    arm = {(x, y) for x, y in every(g) if c.part[y][x] == "arm"}
    for x, y in arm:
        g[y][x] = behind[y][x]
    for x, y in arm:
        if g[y][x] in "XS":
            continue
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y - 1)):
            if (nx, ny) not in arm and ny < 24 and g[ny][nx] not in ".X":
                g[ny][nx] = "S"


def draw_smear(g, arm, side):
    """The white sweep behind a fast swat, from where the paw was raised to where it is."""
    (sx, sy), paw = arm[0], arm[-1]
    raised, turn = ((5.4, 13), -1) if side == "left" else ((28.6, 13), 1)
    start, end = (math.atan2(y - sy, x - sx) for x, y in (raised, paw))
    if (end - start) * turn < 0:
        end += turn * 2 * math.pi
    first, last = math.dist(raised, arm[0]), math.dist(paw, arm[0])
    for x, y in every(g):
        if g[y][x] != ".":
            continue
        dx, dy = x + .5 - sx, y + .5 - sy
        angle = math.atan2(dy, dx)
        if (angle - start) * turn < 0:
            angle += turn * 2 * math.pi
        t = (angle - start) / (end - start)
        edge = first + (last - first) * t + 2.6
        if .15 <= t <= 1 and edge - .4 - 2 * t <= math.hypot(dx, dy) <= edge + .6:
            g[y][x] = "w"


# Swats as drawn for the left: wind up, raise, strike, follow through, settle.
SWAT = [
    dict(lean=1, drop=1, ears=EARS_BACK),
    dict(lean=1, drop=-2, ears=EARS_BACK, paw=[(8.6, 19), (5.4, 13)], pads=True),
    dict(lean=-2, ears=EARS_BACK, paw=[(8.4, 22.4), (4.0, 21.4)], smear=True, tail="up"),
    dict(lean=-2, drop=1, ears=EARS_BACK, paw=[(8.6, 25.8), (4.8, 29.4)], tail="up"),
    dict(lean=-1, eyes=HALF_SHUT, mouth=SMILE),
]


def swat(side, i):
    pose = dict(eyes=BIG, mouth=SMIRK) | SWAT[i]
    if side == "right":  # her tail is on the right, so it lies down out of the way
        pose |= dict(lean=-pose["lean"], tail="down")
    return front(side=side, **pose)


# Side-on. The body plans are Benjie's, from the app's art, stretched to her build.
SIDE_OPEN = (rows(".XXXX. XWkkX. XkkkX. XkkWX. .I2I.."), -3), (rows(".XXX. XWkX. XkkX. XkWX. .I2.."), -3)
SIDE_BIG = ((rows(".XXXX. XWWkX. XWkkX. XkkkX. XkkWX. .I2I.."), -4),
            (rows(".XXX. XWkX. XWkX. XkkX. XkWX. .I2.."), -4))
SIDE_SHUT = (rows("X...X .XXX."), 0), (rows("X..X .XX."), 0)
SIDE_SMILE = rows("..PP. 5...5 .555.")
SIDE_SMIRK = rows("..PP5 ...5. .55..")
# Each ear upright, then flat: it sweeps back but keeps its point, so her head stays round. Measured from the head.
SIDE_EARS = [
    ([(-7.2, -2.2), (-6.6, -9.8), (-1.4, -5.6)], [(-7.6, -.6), (-11.4, -6.8), (-3.2, -5.4)]),
    ([(1.4, -5.8), (5.8, -9.9), (7.0, -2.6)], [(.8, -5.6), (.6, -9.6), (6.0, -4.6)]),
]


def side(spec, eyes=SIDE_OPEN, mouth=SIDE_SMILE, taller=1.8):
    """Hazel from the side, from one of Benjie's body plans. `taller` is how far her longer legs lift her."""
    def across(x):
        return x * 1.2 + 6.6

    def up(y, share=1):
        return y + 4 - taller * share

    def leg(name, hip, foot, ramp):
        c.capsule(name, [(across(hip[0]), up(hip[1], .8)), (across(foot[0]), min(33.3, foot[1] + 4))], [2.2, 1.8],
                  ramp=ramp)

    c = Canvas(48, 36)
    hx, hy = min(38.6, 35.6 + spec["head"][0] * 1.1), 14.5 + 4 - taller * 1.25 + spec["head"][1]
    for far in spec["legs"][:2]:
        leg(*far)
    path, radii = spec["tail"]
    widths = [1.1, 1.6, 1.75, 1.1]
    if len(path) == 3:  # the short tail of his fast poses, drawn out to the length of hers
        widths = [1.1, 1.7, 1.2]
        (x0, y0) = path[0]
        path = [(x0 + (x - x0) * 1.75, y0 + (y - y0) * 1.75) for x, y in path]
    c.capsule("tail", [(max(3.4, across(x)), min(32.6, up(y))) for x, y in path],
              [r * wider for r, wider in zip(radii, widths)])
    spine, radii = spec["body"]
    c.capsule("body", [(across(x), up(y)) for x, y in spine], [r * 1.04 for r in radii])
    c.capsule("body", [(across(spine[-1][0]), up(spine[-1][1])), (hx - 1.5, hy + 3)], [4.3, 3.8])  # her neck
    for near in spec["legs"][2:]:
        leg(*near)
    c.ellipse("head", hx, hy, 7.8, 6.3)
    c.ellipse("head", hx + .6, hy + 1.4, 6.8, 6.0)
    c.poly("head", [(hx - 6.4, hy + .4), (hx - 8.8, hy + 4.4), (hx - 3.6, hy + 6)])
    flat = spec.get("ears", 0)
    ears = [[(hx + x + (u - x) * flat, hy + y + (v - y) * flat) for (x, y), (u, v) in zip(*ear)] for ear in SIDE_EARS]
    for ear in ears:
        c.poly("head", ear)
    g = c.render()
    inner_ears(c, g, ears)
    saddle, hips = spec["saddle"], spec["hips"]
    coats.recolour(g, c.part, [
        coats.patch("head", hx - 4.4, hy - 4.6, 5.2, 5.2, coats.ORANGE),
        coats.patch("head", hx + 4.8, hy - 5.6, 4.0, 4.4, coats.BLACK),
        coats.whole("tail", coats.BLACK),
        coats.patch("body", across(hips[0]) - 1, up(hips[1]) + .5, 5.2, 5.0, coats.BLACK),
        coats.patch("body", across(saddle[0]) + 3, up(saddle[1]) - .4, 5.4, 3.8, coats.ORANGE),
        coats.whole("farfront", coats.WHITE_SHADED),
        coats.whole("farback", coats.WHITE_SHADED),
    ])
    clean_face(c, g, hy)
    x, y = round(hx), round(hy)
    for (eye, top), dx in zip(eyes, (-6, 1)):
        stamp(g, eye, x + dx, y + top)
    stamp(g, mouth, x - 1, y + 2)
    return closed_outline(g)


def walk(i):
    bob, steps = walking.BOB[i], walking.POSES[i]

    def leg(name, x, step, ramp):
        return name, (x, 24 + bob), (x + step[0], 29.3 - step[1]), ramp

    return side(dict(
        body=([(7.5, 21.2 + bob), (16.5, 21.2 + bob)], [5.0, 4.8]), head=(0, bob),
        legs=[leg("farfront", 19, steps[1], "furdark"), leg("farback", 9, steps[3], "furdark"),
              leg("nearback", 7, steps[2], "fur"), leg("nearfront", 17, steps[0], "fur")],
        tail=([(4, 21 + bob), (2.4, 15 + bob), (2.8, 10 + bob), (4.6, 7 + bob)], [1.8, 1.7, 1.6, 1.5]),
        saddle=(12, 17.8 + bob), hips=(5.5, 20.5 + bob)))


def asleep(breath):
    """Curled up with her tail round the front. `breath` is 0 or 1."""
    c = Canvas(40, 36)
    rise = breath / 2
    c.ellipse("body", 22.5, 27.2 - rise, 13, 7.2 + rise)
    c.ellipse("body", 26, 29, 10.5, 5.2)
    c.ellipse("haunch", 29.4, 28.2 - rise, 6.8, 5.6 + rise)
    c.ellipse("head", 12.6, 26.6, 8.2, 6.2)
    c.ellipse("head", 12.6, 27.8, 7.2, 5.8)
    c.poly("head", [(5.6, 26.6), (2.8, 30.2), (8, 32)])
    ears = [[(5, 25), (5.4, 17), (10.8, 20.8)], [(14.4, 20.8), (19.6, 17), (20.4, 25)]]
    for ear in ears:
        c.poly("head", ear)
    c.capsule("tail", [(36, 28), (35, 32), (25, 33), (15, 33.2), (7.6, 32.8), (4.2, 31)],
              [2.0, 2.5, 2.6, 2.4, 2.2, 1.3])
    g = c.render()
    inner_ears(c, g, ears)
    coats.recolour(g, c.part, [
        coats.patch("head", 7.4, 21.4, 5.2, 5.0, coats.ORANGE),
        coats.patch("head", 18, 21, 4.8, 4.8, coats.BLACK),
        coats.whole("tail", coats.BLACK),
        coats.whole("haunch", coats.ORANGE),
        coats.patch("body", 22, 21, 6.0, 4.0, coats.BLACK),
    ])
    clean_face(c, g, 26.6)
    for x in (6, 14):
        stamp(g, SIDE_SHUT[0][0], x, 26)
    stamp(g, SMILE, 10, 28)
    return g


def upright(body, size, tail, back, arms, eyes, reaching, height=38):
    """Hazel off the ground and facing you, from her body's middle, her tail's points, and her back and front legs as
    (top, foot) pairs. Her arms are only drawn whole when they are `reaching`."""
    c = Canvas(36, height)
    bx, by = body
    c.capsule("tail", tail, [1.9, 2.7, 2.6, 1.4])
    c.capsule("legBL", back[0], [2.1, 1.8])
    c.capsule("legBR", back[1], [2.1, 1.8])
    c.ellipse("body", bx, by, *size)
    if reaching:
        for name, arm in zip(("legL", "legR"), arms):
            c.capsule(name, arm, [1.9, 1.8])
            c.ellipse(name, *arm[1], 2.5, 2.4)
    ears = [EARS, mirrored(EARS)]
    draw_head(c, MIDDLE, 12.6, ears)
    g = c.render()
    inner_ears(c, g, ears)
    coats.recolour(g, c.part, head_patches(MIDDLE, 12.6) + [
        coats.whole("tail", coats.BLACK),
        coats.patch("body", bx - 5, by + 2, 3.0, 4.2, coats.BLACK),
        coats.patch("body", bx + 5, by - 1, 2.8, 4.4, coats.ORANGE),
        coats.patch("legBL", *back[0][0], 3.4, 3.6, coats.BLACK),
        coats.patch("legBR", *back[1][0], 3.4, 3.6, coats.ORANGE),
    ])
    if reaching:
        paws = dict(zip(("legL", "legR"), (arm[1] for arm in arms)))
        for x, y in every(g):  # only the paws are outlined on her chest
            part = c.part[y][x]
            if part in paws and (g[y][x] == "c" or g[y][x] == "S" and y + .5 < paws[part][1] - 1.2):
                g[y][x] = "C"
    else:
        limp_paws(c, g, by, *(arm[1] for arm in arms))
    specks = [(x, y) for y in range(1, height - 1) for x in range(1, 35)
              if g[y][x] == "S" and c.part[y][x] in ("body", "legL", "legR") and y < by + 2.5
              and not any(g[ny][nx] in "XS" for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))]
    for x, y in specks:
        g[y][x] = "C"
    clean_face(c, g, 12.6)
    draw_features(g, eyes, FLAT)
    return closed_outline(g, c)


def limp_paws(c, g, body_y, left, right):
    """Her front paws hanging on her chest, placed by hand: they are too small to come out of the shapes cleanly."""
    for x, y in every(g):
        if c.part[y][x] == "body" and g[y][x] in "Cc":
            g[y][x] = "C" if y + .5 < body_y + .4 else "c"
    middle, top = round((left[0] + right[0]) / 2), round((left[1] + right[1]) / 2) - 2
    lower = right[1] - left[1]
    lower = (lower > .9) - (lower < -.9)  # the right one hangs a pixel lower or higher when she leans
    for x0, y0 in ((middle - 5, top), (middle + 1, top + lower)):
        for y, row in enumerate(rows("S..S SCCS SCCS .SS."), y0):
            for x, ch in enumerate(row, x0):
                if ch != "." and c.part[y][x] == "body" and g[y][x] != "X":
                    g[y][x] = ch


def dangle(lean, swing, eyes=FED_UP, height=38, lowest=99):
    """Held up by the scruff, on the same grid of leans and swings as the app's art. `lowest` holds up her feet
    and tail, to fit a shorter frame."""
    body, limbs = lean * dangling.LEAN_STEP, swing * dangling.SWING_STEP

    def leant(x, y):
        return dangling.rotated((x, y), body, about=(17, 18))

    tail = [leant(21.2, 27.4)]
    for length, angle in ((3.8, 40 + limbs * .7), (3.4, 12 + limbs), (2.4, -14 + limbs * 1.3)):
        x, y = dangling.hanging(tail[-1], length, angle)
        tail.append((x, min(y, lowest)))

    def foot(hip):
        x, y = dangling.hanging(hip, 5.8, limbs)
        return x, min(y, lowest)

    hips, shoulders = (leant(13.6, 28), leant(20.4, 28)), (leant(14.3, 20.4), leant(19.7, 20.4))
    return upright(leant(17, 23.6), (6.7, 6.8), tail, [(p, foot(p)) for p in hips],
                   [(p, dangling.hanging(p, 4.6, (body + limbs) / 2)) for p in shoulders], eyes, reaching=False, height=height)


def fall(i, eyes=OPEN, height=38):
    """Let go: legs out, tail up, and not impressed."""
    front_spread, back_spread = dangling.FALL_SPREADS[i]
    front_spread += 12
    tail = [(21.6, 27.6), (26.2, 25), (29.6, 20.6 - i * .4), (29.0 - i, 16.4 - i * .4)]
    return upright((17, 24.4), (5.9, 7), tail,
                   [((x, 28.6), dangling.hanging((x, 28.6), 5.4, way * back_spread))
                    for x, way in ((13.4, -1), (20.6, 1))],
                   [((x, 20.6), dangling.hanging((x, 20.6), 7, way * front_spread)) for x, way in ((14, -1), (20, 1))],
                   eyes, reaching=True, height=height)


# Looking around: the black slides left or right inside the eye, and the whole eye moves up or down a pixel.
LOOKS = {
    -1: (rows("X..... .XXXX. .XWkIX .XkkIX .XkkIX ..22I."), rows(".....X .XXXX. XWkIX. XkkIX. XkkIX. .22I..")),
    0: (OPEN[0][0], OPEN[1][0]),
    1: (rows("X..... .XXXX. .XIWkX .XIkkX .XIkkX ..I22."), rows(".....X .XXXX. XIWkX. XIkkX. XIkkX. .I22..")),
}
MORE_AMBER = rows("..III."), rows(".III..")


def gaze(x, y):
    """Her eyes looking 1 of 9 ways, with x and y each -1, 0 or 1."""
    left, right = LOOKS[x]
    if (x, y) == (0, -1):
        left, right = left + MORE_AMBER[0], right + MORE_AMBER[1]
    return (left, 9 + y), (right, 9 + y)


def look(x, y):
    return front(gaze(x, y))


POSES = {
    "sit": [front(tail=tail) for tail in ("rest", "up", "down")] + [front(flick=True)],
    "swat-left": [swat("left", i) for i in range(5)],
    "swat-right": [swat("right", i) for i in range(5)],
    "sleep": [asleep(0), asleep(1)],
    "walk": [walk(i) for i in range(4)],
    "groom": [front(SHUT, NOSE, paw=[(10.2, 22.8), (12.2, 18.2)], washing=True, tongue=True),
              front(SHUT, NOSE, paw=[(10.2, 22.8), (12.2, 19.0)], washing=True),
              front(WASHING, SMALL_SMILE, lean=-1, paw=[(10.6, 20), (11.8, 15.4)], washing=True),
              front(WASHING, SMALL_SMILE, lean=-1, paw=[(10.4, 18.6), (12.0, 12)], washing=True)],
    "knead": [front(PLEASED, lifted=lifted) for lifted in ((3, 0), (0, 3))],
    "crouch": [front(BIG, SMIRK, lean=lean, drop=2, ears=EARS_BACK) for lean in (-1, 1)],
    "stretch": [side(walking.STRETCH, SIDE_SHUT, taller=.6)],
    "pounce": [side(spec, SIDE_BIG, SIDE_SMIRK, taller=0) for spec in walking.POUNCE],
    "leap": [side(walking.LEAP, SIDE_BIG, SIDE_SMIRK)],
    "run": [side(spec, SIDE_BIG, SIDE_SMIRK, taller=1.2) for spec in walking.GALLOP],
    "dangle": [dangle(lean, swing) for lean in range(-dangling.LEANS, dangling.LEANS + 1)
               for swing in range(-dangling.SWINGS, dangling.SWINGS + 1)],
    "fall": [fall(0), fall(1)],
}

# The app needs all her frames at 1 size, so each goes on a 48x36 grid with her middle in its middle. It draws the eyes
# itself over some animations, both as 1 image because they mirror each other, and sometimes a mouth over her smile.
FRAME = (48, 36)
FACING_X, ASLEEP_X = 7, 4  # how far the frames that face you, and the sleeping ones, move across
EYES_AT, EYES_SIZE = (9 + FACING_X, 8), (16, 8)
MOUTH_AT = (14 + FACING_X, 15)
SCRUFF = (MIDDLE + FACING_X, 6)
HEART_AT, PURR_AT = (21, 3), (31, 7)
ZS_AT = (23, 18), (28, 10)
APP_MOUTHS = {
    "open": rows("..PP.. mmmmmm .mPPm. ..mm.."),
    "yawn": rows("..PP.. mmmmmm mWmmWm .mPPm. ..mm.."),
    "tongue": rows("..PP.. 5....5 .5555. ...Pp. ...Pp."),
    "flat": rows("..PP.. CCCCCC .C55C."),
}


def framed(g, x=0, shadow=None):
    """A frame at the app's size, moved across by x, with a ground shadow over a span of the bottom row."""
    out = stamp(blank(*FRAME), g, x, 0)
    if shadow:
        ground_shadow(out, *shadow)
    return out


def animations():
    """Her frames for the app, by its animation names, with no eyes where the app draws them."""
    steps = range(-dangling.LEANS, dangling.LEANS + 1), range(-dangling.SWINGS, dangling.SWINGS + 1)
    drawn = {name.replace("-", "."): frames for name, frames in POSES.items()} | {
        "sit": [front(NO_EYES, tail=tail) for tail in ("rest", "up", "down")] + [front(NO_EYES, flick=True)],
        "knead": [front(NO_EYES, lifted=lifted) for lifted in ((3, 0), (0, 3))],
        "dangle": [dangle(lean, swing, NO_EYES, FRAME[1], 33.1) for lean in steps[0] for swing in steps[1]],
        "fall": [fall(i, NO_EYES, FRAME[1]) for i in (0, 1)],
    }

    def laid_out(name, g):
        if name in ("dangle", "fall"):
            return framed(g, FACING_X)
        if name == "sleep":
            return framed(g, ASLEEP_X, (6, 42))
        return framed(g, FACING_X, (13, 42)) if len(g[0]) == 36 else framed(g, 0, (8, 42))

    return {name: [laid_out(name, g) for g in frames] for name, frames in drawn.items()}


def both_eyes(eyes):
    """A pair of eyes as 1 image for the app."""
    g = blank(*EYES_SIZE)
    for (drawing, top), x in zip(eyes, (0, 10)):
        stamp(g, drawing, x, top - EYES_AT[1])
    return g


def face_parts():
    """Her eyes and mouths for the app, by its names."""
    return {
        "eyes-open": {(x, y): both_eyes(gaze(x, y)) for x in (-1, 0, 1) for y in (-1, 0, 1)},
        "eyes": {"hunting": both_eyes(BIG), "happy": both_eyes(PLEASED), "closed": both_eyes(SHUT),
                 "fed-up": both_eyes(FED_UP), "scared": both_eyes(OPEN)},
        "mouths": APP_MOUTHS,
        "eyes-at": [EYES_AT],
        "mouth-at": MOUTH_AT,
    }
