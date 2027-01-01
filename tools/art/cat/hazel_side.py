"""Hazel side on, facing right: her walk, her gallop, the leap, the stretch and the crouch before a pounce.

They are made as Benjie's are in benjie_side.py, whose head, steps and strides she shares, on a longer body with longer legs.
Her fur's colours and the brushes that draw it are here too, for hazel.py.
"""
import math

from cat import benjie_side
from cat.benjie_side import STEPS, closed, foot, outlined_shape, read, running_leg, tidied, walking_leg  # noqa: F401

ORANGE = {"n": "o"}  # no stripes: her patches are plain
WHITE = {"h": "C", "o": "C", "n": "C"}
BLACK = {"h": "E", "o": "D", "n": "F"}
AMBER = {"G": "I", "1": "2"}


def calico(g, patches):
    """Turns ginger fur into white, with each patch, an (ellipse, colours), in its own colours. Green eyes turn amber."""
    def colours(x, y):
        for (cx, cy, rx, ry), patch in patches:
            if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                return patch
        return WHITE

    return {(x, y): colours(x, y).get(ch, ch) if ch in "hon" else AMBER.get(ch, ch) for (x, y), ch in g.items()}


def plume(g, path, widths, light=(.9, .45)):
    """Her big dark tail along a path from its root: lit from the top left, and in shadow on the other side. light is how
    much of the light comes from the left and from above. A tail that lies flat needs more from above."""
    points = [(ax + (bx - ax) * k / 12, ay + (by - ay) * k / 12)
              for (ax, ay), (bx, by) in zip(path, path[1:]) for k in range(13)]

    def fur(x, y):
        px, py = min(points, key=lambda p: math.dist(p, (x + .5, y + .5)))
        lit = (px - x - .5) * light[0] + (py - y - .5) * light[1]
        return "E" if lit > .9 else "F" if lit < -1.2 else "D"

    outlined_shape(g, "capsule", [path, widths], fur)


def limb(g, points, radii=(2.9, 2.6, 2.7), far=False, thigh="C", join=2.8):
    """A white leg through points from the hip to the paw. thigh is the colour of its top, and a far one is in shadow."""
    hip, paw = points[0], points[-1]
    top = math.dist(hip, paw) * .5

    def fur(x, y):
        return "c" if far else thigh if math.dist((x + .5, y + .5), hip) < top else "C"

    outlined_shape(g, "capsule", [points, list(radii)[-len(points):]], fur,
                   None if far else lambda x, y: math.dist((x + .5, y + .5), hip) < join)


FLAT_LIGHT = (.2, .95)


def without_specks(g):
    """Fills in the dots of outline left inside her white fur where a leg joins her body."""
    def beside(x, y):
        return [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]

    seen = set()
    for start in [at for at, ch in g.items() if ch == "X"]:
        if start in seen:
            continue
        line, todo = {start}, [start]
        while todo:
            for at in beside(*todo.pop()):
                if g.get(at) == "X" and at not in line:
                    line.add(at)
                    todo.append(at)
        seen |= line
        if len(line) <= 3 and all(at in g for dot in line for at in beside(*dot)):
            for at in line:
                g[at] = "C"
    return g


# Her body alone, with the fur her head, tail and legs cover filled in.
BODY = calico(read("""
.....XXXXXX....XXXXXXXXXXXXX...
...XXooooooXXXXooooooooooooCX..
..XooooooooooooooooooooooooCCX.
..XoooooooooooooooooooooooCCCCX
.XXooooooooooooooooooooooCCCCCX
.XoooooooooooooooooooooooCCcCCX
.XooooooooooooooooooooooCCCCcX.
.XooooooooCCCCCCCoooooooCCCcCX.
.XoooooooCCCCCCCCCoooooCCCCXX..
.XXooooocccccccccCCCCCCCCXX....
...XXXXXXXXXXXXXXXXXXXXXXX.....
""", 0, 13), [((4, 16.5, 6.4, 6.6), BLACK), ((16.5, 14, 6.4, 4.4), ORANGE)]) | {(3, 15): "E", (4, 15): "E", (3, 16): "E"}
LONG = 29  # columns from her bottom to her chest
GROUND = benjie_side.GROUND + 3
HEAD_AT = (2, -3)  # where Benjie's head goes on her, from where it is on him

HEAD_PATCHES = [((18.5, 4.5, 6.6, 7.6), ORANGE), ((30, 4.5, 4.6, 6.2), BLACK)]


def without_tuft(head):
    """Benjie's head with the tuft of hair between his ears taken off."""
    out = {(x, y): ch for (x, y), ch in head.items() if not (23 <= x <= 26 and y <= 4)}
    return out | {(x, 4): "X" for x in range(23, 27)}


HEAD = calico(without_tuft(benjie_side.HEAD), HEAD_PATCHES)
CONTENT_HEAD = calico(without_tuft(benjie_side.CONTENT_HEAD), HEAD_PATCHES)
# Hunting, with both ears swept back. Benjie's far ear lies along the top of his head, which looks like a hat when it is black,
# so hers is further forward.
HUNTING_HEAD = calico(
    {(x, y): ch for (x, y), ch in benjie_side.HUNTING_HEAD.items() if y > 3 or y == 3 and x <= 13},
    [((16.5, 5.5, 8.6, 6.6), ORANGE), ((29.5, 5, 5, 6), BLACK)]) | read("""
XXX......
XEDXXX...
.XPDDDXXX
""", 21, 1)


def with_head(g, head, across=0, down=0):
    return g | {(x + HEAD_AT[0] + across, y + HEAD_AT[1] + down): ch for (x, y), ch in head.items()}


def body(g, down, left=1, right=1 + LONG):
    """Her body from column left to right, each column moved down by down(u), with u from 0 at her bottom to 1 at her
    chest."""
    for x in range(round(left), round(right) + 1):
        u = (x - left) / (right - left)
        column = round(1 + u * LONG)
        for y in range(13, 24):
            ch = BODY.get((column, y))
            if ch:
                g[(x, y + round(down(u)))] = ch


def walk(i):
    t = i / STEPS

    def bounce(late):
        return round(.62 * math.cos(4 * math.pi * (t - late)) - .1)

    bob, nod = bounce(.05), bounce(.17)
    sway = 1.1 * math.sin(2 * math.pi * (t - .1))
    g = {}
    for hip, late in (((8.2, 20.6), .5), ((24, 20.6), .25)):
        walking_leg(g, hip, t - late, True, 0, bob, BODY, GROUND)
    plume(g, [(4.5, 16.5 + bob), (1, 12 + bob), (.2 + sway * .5, 6 + bob), (2.4 + sway, 1.2 + bob)], [2.0, 2.9, 3.4, 2.9])
    g |= {(x, y + bob): ch for (x, y), ch in BODY.items()}
    for hip, late in (((4.8, 20.4), 0), ((20.6, 20.6), .75)):
        walking_leg(g, hip, t - late, False, 0, bob, BODY, GROUND)
    return with_head(closed(g), HEAD, down=nod)


def longer(stride):
    """One of Benjie's strides with the paws lower, for her longer legs."""
    return tuple((x, y + GROUND - benjie_side.GROUND) for x, y in stride[:4]) + tuple(stride[4:])


GALLOP = [longer(stride) for stride in benjie_side.GALLOP]
LEAP, LANDING, SKID = (longer(stride) for stride in (benjie_side.LEAP, benjie_side.LANDING, benjie_side.SKID))


def gallop(stride):
    """Running, leaping, landing or skidding: an entry in GALLOP, or one like it."""
    near_back, far_back, near_front, far_front, lift, arch, stretched, nose, nod, ripple = stride
    left, right = 1 - stretched / 2, 1 + LONG + stretched / 2

    def down(u):
        return round(lift - arch * math.sin(math.pi * min(1, max(0, u))) + nose * (u - .5))

    hip, shoulder = (6.6 - stretched / 2, 20 + lift), (22 + stretched / 2, 20 + lift + nose * .3)
    g = {}
    running_leg(g, (shoulder[0] + 1.4, shoulder[1]), (far_front[0] - 1.4, far_front[1]), True, False)
    running_leg(g, (hip[0] + 1.4, hip[1]), (far_back[0] - 1.4, far_back[1]), True, True)
    root, phase = 4.5 - stretched / 2, math.pi * ripple / 3
    plume(g, [(root, 17 + down(.1)), (root - 4, 15 + lift + .8 * math.sin(phase)),
              (root - 8.5, 13.6 + lift + 1.6 * math.sin(phase - 1.1)), (root - 12, 12.3 + lift + 2.2 * math.sin(phase - 2.2))],
          [2.2, 2.8, 3.0, 2.6], FLAT_LIGHT)
    body(g, down, left, right)
    running_leg(g, hip, near_back, False, True, thigh="D")
    running_leg(g, shoulder, near_front, False, False, thigh="C")
    return tidied(with_head(closed(g), HUNTING_HEAD, round(stretched / 2), down(.95) + nod))


def stretch(far=1.0):
    """Front down and bottom up. far runs from 0 to 1 as she sinks into it."""
    g = {}
    limb(g, [(25, 21 + 4 * far), (30, 25 + far), (32 + 4 * far, 28)], far=True)
    limb(g, [(8.5, 19), (8.8, 24), (9.5, 28.3)], far=True)
    plume(g, [(4.5, 15 - far), (1.4, 10 - 2 * far), (1.4, 4 - 2 * far), (3.6, 1 - 2 * far)], [2.0, 2.9, 3.3, 2.8])
    body(g, lambda u: far * (-2 + 8 * u ** 1.3))
    limb(g, [(5.6, 19 - far), (4.4, 24), (5.2, 28.3)], thigh="D")
    limb(g, [(22.5, 21 + 3.5 * far), (27, 27), (30 + 4 * far, 28.3)])
    return with_head(closed(g), CONTENT_HEAD, round(far), round(8 * far))


def crouch(down, rump=0, flick=0):
    """Sinking flat to the ground as down goes from 0 to 1. rump sways her bottom, and flick lifts the tip of her tail."""
    sunk = 6.4 * down

    def haunch(x, y):
        return "E" if x - rump < 5 and y < 23 else "D"

    g = {}
    limb(g, [(25, 25), (28, 27), (29, 27.3)], far=True)
    plume(g, [(4.5 + rump, 18 + 6 * down), (-1 + rump, 21 + 5 * down), (-5.5, 22 + 4.4 * down),
              (-9, 21.4 + 4 * down - flick)], [2.0, 2.6, 2.8, 2.5], FLAT_LIGHT)
    body(g, lambda u: sunk - 1.4 * down * (1 - u), 1 + rump)
    outlined_shape(g, "ellipse", [7 + rump, 24.6, 6.2, 5.2], haunch, lambda x, y: y < 24)
    limb(g, [(8 + rump, 28.2), (12.5 + rump, 28.4)], radii=(1.9, 2.0), join=0)
    limb(g, [(22.5, 26), (25, 28), (27.5, 28.4)], radii=(2.6, 2.2, 2.0))
    return with_head(closed(g), HUNTING_HEAD, 1, round(9 * down))
