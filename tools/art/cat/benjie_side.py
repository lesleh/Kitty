"""Benjie side on, facing right: his walk, his gallop, the leap, the stretch and the crouch before a pounce.

His head and body are parts of 1 drawing, STANDING, which the user picked. They are moved as they are, or stretched and
bent a column at a time. Only his legs and tail are drawn for each pose. A drawing is a dict of palette letters by (x, y).
"""
import math

from shapes import Canvas, closed_outline


def read(text, x0=0, y0=0):
    """A drawing from its rows, with its top-left corner at x0, y0."""
    lines = text.strip("\n").split("\n") if isinstance(text, str) else text
    return {(x + x0, y + y0): ch for y, row in enumerate(lines) for x, ch in enumerate(row) if ch != "."}


STANDING = read("""
....................XX...........
...................XhhX.....XX...
...XXXX...........XhhhX.XX.XooX..
..XhhhX...........XhPhhXooXXoPoX.
.XohhhX..........XhPPphXXoXooPPX.
.XoooX...........XhPPPhoonnoSPoX.
XnnoX...........XhPPPSooonnooooX.
XnnX............XhhPooooooooooX..
XooX..........XXXhoooooooooooooX.
XooX..........XooooooXXXXXooooXX.
XnnXX..........XnoooXXWWkkXooXWX.
XnnXX.........XXooooXXWkkkXooXWX.
XooXX.........XoooooXXkkkWXooXkX.
XoooX..XXXXX...XXXooooG11GCCPP1oX
.XonXXXonnoXXXXXXoooooooCC5CCC5CX
..XXoooonnoonnonXXXnooooCCC555CX.
...XooooonoonnoonnXXnoooCCCCCCX..
...XooooooooonooonoXXXnncCCCCXX..
..XXoooooooooooooooooocccXXXX....
..XXnoooooooooooooooooCCCcX......
..XoooooooooooooooooooCCCCX......
..XCooooocCCCoooooooooCCCXX......
.XXCCoooXcCCCCCCCnooooXCXX.......
.XCCCCCXXXXXcCCCCXooooXXXX.......
.XCCCXXccX..XXXXXXCCCXccX........
.XCCCCXccX.......XCCCCXccX.......
.XCCcCXXXX.......XCCcCXccX.......
..XXXX............XXXXXXX........
""")
# His body alone, with the fur his head, tail and legs cover filled in.
BODY = read("""
.......XXXXX...............
....XXXonnoXXXXXXXXXXXX....
..XXoooonnoonnoooooooooX...
...XooooonoonnoonnooooooX..
...XooooooooonooonoooooooX.
..XXoooooooooooooooooocccX.
..XXnoooooooooooooooooCCCcX
..XoooooooooooooooooooCCCCX
..XooooooCCCoooooooooooCCXX
..XXooooccCCCCCCCooooooCXX.
....XXXXXXXXXXXXXXXXXXXX...
""", 0, 13)
CHIN = {14: 15, 15: 16, 16: 18, 17: 19}  # where the lower rows of his head start
HEAD = {(x, y): ch for (x, y), ch in STANDING.items()
        if x >= 14 and y <= 13 or y in CHIN and x >= CHIN[y] or y == 18 and x >= 25}
TAIL = {(x, y): ch for (x, y), ch in STANDING.items() if x <= 6 and y <= 13 or y == 14 and x <= 3}
# Hunting: ears flat back and enormous pupils.
HUNTING_HEAD = {(x, y): ch for (x, y), ch in HEAD.items() if y >= 9} | read("""
...............XXXX...............
..............XnnnnXXX............
...........XXXXXXnnnnnXXXXXXX.....
..........XhhXXXXXXXXXoonnoooX....
..........XhPPhhhooooooonnooooX...
...........XXPPPPhoooooooooooooX..
.............XXPPSoooooooooooooX..
...............XXooooXXXXXoooXXX..
""", 0, 1) | read(["XXWWkkXooXWX", "XXWWkkXooXWX", "XXWkkkXooXkX", "XXkkkWXooXkX"], 20, 9)
# Eyes closed.
CONTENT_HEAD = HEAD | read("""
oooooooooooX
oooooooooooX
oXoooXoooooX
ooXXXooooXXX
ooooCCCCPPoo
""", 20, 9)

# Shapes are painted on a canvas with room for him to go past the drawing's edges.
MARGIN, ROOM = 40, (110, 100)


def outlined_shape(g, shape, args, fur, join=None):
    """Draws an outlined "ellipse" or "capsule" on top of g. fur(x, y) is its colour. Where join(x, y) is true and there is
    fur behind, its outline is left off, so the two run together."""
    c = Canvas(*ROOM)
    if shape == "ellipse":
        c.ellipse("part", args[0] + MARGIN, args[1] + MARGIN, *args[2:])
    else:
        c.capsule("part", [(x + MARGIN, y + MARGIN) for x, y in args[0]], args[1])
    for y, row in enumerate(c.render()):
        for x, ch in enumerate(row):
            at = x - MARGIN, y - MARGIN
            if ch != ".":
                g[at] = "X" if ch == "X" and not (join and at in g and join(*at)) else fur(*at)


def striped_tail(g, path, width=2.3):
    """A tail along a path from its root, striped, with a pale tip."""
    points = [(ax + (bx - ax) * k / 20, ay + (by - ay) * k / 20)
              for (ax, ay), (bx, by) in zip(path, path[1:]) for k in range(20)] + [path[-1]]
    along = [0]
    for a, b in zip(points, points[1:]):
        along.append(along[-1] + math.dist(a, b))

    def fur(x, y):
        nearest = min(range(len(points)), key=lambda i: math.dist(points[i], (x + .5, y + .5)))
        return "h" if along[-1] - along[nearest] < 3.2 else "n" if int(along[nearest] / 2.4) % 2 else "o"

    outlined_shape(g, "capsule", [path, width], fur)


def limb(g, points, radii=(2.9, 2.6, 2.7), white=3.6, far=False, join=2.8):
    """A leg through points from the hip to the paw, white near the paw. A far one is in shadow."""
    hip, paw = points[0], points[-1]

    def fur(x, y):
        return "c" if far else "C" if math.dist((x + .5, y + .5), paw) < white else "o"

    outlined_shape(g, "capsule", [points, list(radii)[-len(points):]], fur,
                   None if far else lambda x, y: math.dist((x + .5, y + .5), hip) < join)


def closed(g):
    """Closes the outline wherever a colour touches the background."""
    w, h = ROOM
    rows = [[g.get((x - MARGIN, y - MARGIN), ".") for x in range(w)] for y in range(h)]
    closed_outline(rows)
    return {(x - MARGIN, y - MARGIN): ch for y, row in enumerate(rows) for x, ch in enumerate(row) if ch != "."}


def body(g, down, left=2, right=26, plain=False):
    """His body from column left to right, each column moved down by down(u), with u from 0 at his bottom to 1 at his
    chest. plain leaves out his belly, for when he is bunched up."""
    for x in range(round(left), round(right) + 1):
        u = (x - left) / (right - left)
        column = round(2 + u * 24)
        for y in range(13, 24):
            ch = BODY.get((column, y))
            if ch:
                g[(x, y + round(down(u)))] = "o" if plain and ch in "Cc" and column < 20 else ch


# The walk: frames in a cycle, how far he goes in one, how much of it each foot is down, and how high it lifts.
STEPS, STRIDE, STANCE, LIFT = 8, 10, .62, 2.0
GROUND = 25.3  # where his paws are when they are down


def foot(t):
    """How far in front of the hip a foot is, and how high, at a point in its cycle."""
    t %= 1
    reach = STRIDE * STANCE / 2
    if t < STANCE:
        return reach * (1 - 2 * t / STANCE), 0
    u = (t - STANCE) / (1 - STANCE)
    return -reach * math.cos(math.pi * u), LIFT * math.sin(math.pi * u)


def walking_leg(g, hip, t, far, white, bob, body=BODY, ground=GROUND):
    """One leg of the walk, for the cat with this body. Its fur is white from the row white down."""
    ahead, up = foot(t)
    x, y = hip[0] + ahead, ground - up
    bend = -.9 if hip[0] < 12 else .5 * (up > .8)  # the hock points back, and a lifted wrist folds forward
    c = Canvas(*ROOM)
    c.capsule("leg", [(px + MARGIN, py + MARGIN) for px, py in (
        (hip[0], hip[1] + bob), ((hip[0] + x) / 2 + bend, (hip[1] + bob + y) / 2), (x, y))], [2.9, 2.3, 2.0])
    c.ellipse("leg", x + .5 + MARGIN, y + .2 + MARGIN, 2.8, 2.0)
    drawn = {(i - MARGIN, j - MARGIN): ch for j, row in enumerate(c.render()) for i, ch in enumerate(row) if ch != "."}
    for (px, py), ch in drawn.items():
        in_body = body.get((px, py - bob), "X") != "X"
        if not far and in_body and py - bob <= (22 if ch == "X" else 21):
            continue  # his leg runs into his body
        g[(px, py)] = "X" if ch == "X" else "c" if far else "C" if py >= white - up * .5 else "o"
    toe = int(x + 1.2), max(py for _, py in drawn) - 1
    if not far and up < .5 and g.get(toe) == "C":
        g[toe] = "c"


def walk(i):
    t = i / STEPS

    def bounce(late):
        return round(.62 * math.cos(4 * math.pi * (t - late)) - .1)

    bob, nod = bounce(.05), bounce(.17)
    g = {}
    walking_leg(g, (8.6, 20.6), t - .5, True, 0, bob)
    walking_leg(g, (23.0, 20.6), t - .25, True, 0, bob)
    sway = round(1.1 * math.sin(2 * math.pi * (t - .1)))
    g |= {(x + (sway if y <= 5 else 0), y + bob): ch for (x, y), ch in TAIL.items()}
    g |= {(x, y + bob): ch for (x, y), ch in BODY.items()}
    walking_leg(g, (5.6, 20.4), t, False, 21.6, bob)
    walking_leg(g, (19.6, 20.6), t - .75, False, 23, bob)
    return closed(g) | {(x, y + nod): ch for (x, y), ch in HEAD.items()}


# The gallop. Each frame has its feet, as (from the hip, height), for the near back, far back, near front and far front legs.
# Then how far he is off the ground, how much his back arches, how far he is stretched, how far his chest is below his
# bottom, how far his head nods and where the ripple in his tail has got to.
GALLOP = [
    ((-9, 22.4), (-7, 23.6), (9, 21.8), (7, 23.4), -2, -.4, 4, 0, 0, 0),  # flat out, off the ground
    ((-6, 21.8), (-4, 23.0), (4, 25.3), (7.5, 24.6), 0, 0, 2, 1, 1, 1),  # front paws land
    ((1, 23.4), (3, 23.0), (-3, 25.3), (.5, 25.3), 0, 1.4, 0, 1, 1, 2),  # back legs swing under
    ((7.5, 23.6), (5.5, 24.4), (-6, 23.2), (-4, 24.0), -2, 2.6, -4, 0, 0, 3),  # bunched up, off the ground
    ((4.5, 25.3), (7, 25.3), (-1, 22.8), (1.5, 22.0), 0, 2.0, -3, -1, 0, 4),  # back paws land
    ((-4, 25.3), (-1.5, 25.3), (6, 21.6), (7.5, 23.0), -1, .6, 1, -1, 0, 5),  # and shove
]
LEAP = ((-9, 23.4), (-7, 24.4), (9.5, 17.0), (8, 19.0), -2, -.4, 4, -4, 0, 0)
LANDING = ((-9, 19.5), (-7, 21), (6.5, 25.3), (8, 24.6), -1, -.4, 3, 4, 0, 0)
SKID = ((5, 25.3), (7.5, 25.3), (5.5, 25.3), (8, 25.3), 1, -.6, 0, -2, 0, 0)


def running_leg(g, hip, reach, far, hind, thigh="o"):
    x, y = hip[0] + reach[0], reach[1]
    straight = abs(reach[0]) >= 6
    middle = (hip[0] + x) / 2 + (0 if straight else -1.3 if hind else 1.0), (hip[1] + y) / 2 + (.8 if straight else 0)
    way = 1 if x >= hip[0] else -.4
    c = Canvas(*ROOM)
    c.capsule("leg", [(px + MARGIN, py + MARGIN) for px, py in (hip, middle, (x, y))], [3.0, 2.3, 1.9])
    c.ellipse("leg", x + .7 * way + MARGIN, y + .2 + MARGIN, 2.6, 2.0)
    length = math.dist(hip, (x, y))
    for j, row in enumerate(c.render()):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            at = i - MARGIN, j - MARGIN
            away = math.dist((at[0] + .5, at[1] + .5), hip)
            if ch == "X":
                if far or g.get(at, ".") not in "onCcEDF" or away >= 4.6:
                    g[at] = "X"
            else:
                g[at] = "c" if far else thigh if away < max(3.4, length * .5) else "C"


def tidied(g):
    """Takes off loose ends of outline that hang in the air."""
    while True:
        loose = [
            (x, y) for (x, y), ch in g.items()
            if ch == "X" and all(g.get(at, "X") == "X" for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
            and sum(g.get((x + a, y + b)) == "X" for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b) <= 1]
        if not loose:
            return g
        for at in loose:
            del g[at]


def gallop(stride):
    """Running, leaping, landing or skidding: an entry in GALLOP, or one like it."""
    near_back, far_back, near_front, far_front, lift, arch, stretched, nose, nod, ripple = stride
    left, right = 2 - stretched / 2, 26 + stretched / 2

    def down(u):
        return round(lift - arch * math.sin(math.pi * min(1, max(0, u))) + nose * (u - .5))

    hip, shoulder = (7 - stretched / 2, 20 + lift), (20.5 + stretched / 2, 20 + lift + nose * .3)
    g = {}
    running_leg(g, (shoulder[0] + 1.4, shoulder[1]), (far_front[0] - 1.4, far_front[1]), True, False)
    running_leg(g, (hip[0] + 1.4, hip[1]), (far_back[0] - 1.4, far_back[1]), True, True)

    root, phase = 5 - stretched / 2, math.pi * ripple / 3
    path = [(root, 17.4 + down(.1)), (root - 4.5, 15.6 + lift + .8 * math.sin(phase)),
            (root - 9.5, 14.6 + lift + 1.6 * math.sin(phase - 1.1)), (root - 14, 13.4 + lift + 2.2 * math.sin(phase - 2.2))]

    def fur(x, y):
        along = root - x - .5
        return "h" if along > 11.5 else "n" if int(along / 2.4) % 2 else "o"

    outlined_shape(g, "capsule", [path, [2.2, 2.2, 2.2, 2.1]], fur)
    body(g, down, left, right, plain=arch > 1)
    running_leg(g, hip, near_back, False, True)
    running_leg(g, shoulder, near_front, False, False)
    head = round(stretched / 2), down(.95) + nod
    return tidied(closed(g) | {(x + head[0], y + head[1]): ch for (x, y), ch in HUNTING_HEAD.items()})


def stretch(far=1.0):
    """Front down and bottom up. far runs from 0 to 1 as he sinks into it."""
    g = {}
    limb(g, [(24, 21 + 3 * far), (29, 23 + far), (31 + 4 * far, 25)], far=True)
    limb(g, [(8.5, 19), (8.8, 22), (9.5, 25.3)], far=True)
    striped_tail(g, [(5, 15 - far), (2, 10 - 2 * far), (2.5, 4 - 2 * far), (6, 1 - 2 * far)])
    body(g, lambda u: far * (-2 + 6.5 * u ** 1.3))
    limb(g, [(6, 19 - far), (4.8, 22), (5.6, 25.3)], white=4.2)
    limb(g, [(21.5, 21 + 2.5 * far), (26, 24.3), (29 + 4 * far, 25.3)], white=4.6)
    return closed(g) | {(x + round(far), y + round(6 * far)): ch for (x, y), ch in CONTENT_HEAD.items()}


def crouch(down, rump=0, flick=0):
    """Sinking flat to the ground as down goes from 0 to 1. rump sways his bottom, and flick lifts the tip of his tail."""
    def haunch(x, y):
        return "n" if (x - rump, y) in ((6, 20), (7, 20), (8, 21), (9, 21)) else "o"

    g = {}
    limb(g, [(24, 22), (27, 24), (28, 24.3)], far=True)
    striped_tail(g, [(5 + rump, 18 + 3 * down), (-1 + rump, 20 + 4 * down), (-6, 20 + 4.6 * down),
                     (-10, 19 + 4 * down - flick)])
    body(g, lambda u: 3.4 * down - 1.2 * down * (1 - u), 2 + rump)
    outlined_shape(g, "ellipse", [7.5 + rump, 22.2, 5.6, 4.6], haunch, lambda x, y: y < 21)
    limb(g, [(8 + rump, 25.2), (12 + rump, 25.4)], radii=(1.9, 2.0), white=9, join=0)
    limb(g, [(21, 23), (23.5, 25), (26, 25.4)], radii=(2.6, 2.2, 2.0), white=4.4)
    return closed(g) | {(x + 1, y + round(6 * down)): ch for (x, y), ch in HUNTING_HEAD.items()}
