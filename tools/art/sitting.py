"""The cat sitting and facing you: body, tail positions, swats, eyes and mouth."""
import math

from pixels import grid, ground_shadow, stamp
from shapes import Canvas

# Top-left corner of each eye, and of the open mouth.
EYES = [(9, 10), (18, 10)]
MOUTH_AT = (13, 15)

EYE_OPEN = grid("""
.XXX.
XWggX
XGGGX
XGGGX
XGGGX
.XXX.
""")
EYE_HUNTING = grid("""
.XXX.
XWggX
XkkkX
XkkkX
XGkGX
.XXX.
""")
EYE_HAPPY = grid("""
.....
.....
..X..
.X.X.
X...X
.....
""")
EYE_CLOSED = grid("""
.....
.....
.....
X...X
.XXX.
.....
""")
MUZZLE = grid("""
..PP..
.CppC.
CmCCmC
.cmmc.
""")
MOUTH_OPEN = grid("""
..PP..
.CppC.
CmmmmC
.mppm.
""")

TAIL_PATHS = {
    "rest": ([(21, 28.4), (26, 28.8), (28.4, 26.8), (29, 23), (27.8, 20)], [1.8, 1.8, 1.8, 1.7, 1.5]),
    "up": ([(21, 28.4), (26, 28.8), (28.6, 26.4), (29.4, 22), (29, 17.6), (26.8, 15.8)],
           [1.8, 1.8, 1.8, 1.7, 1.6, 1.4]),
    "down": ([(21, 28.4), (25.5, 29), (28.6, 29), (30.2, 27.4)], [1.8, 1.8, 1.7, 1.5]),
}

# Swatting leg paths for the paw on the left of the screen; the right paw mirrors them.
SWAT_PATHS = {
    "windup": ([(13.6, 22), (11.2, 18.6)], [2.0, 1.9]),
    "strike": ([(13.2, 21.6), (8.5, 18.6), (4.6, 16.6)], [2.0, 1.9, 1.8]),
}


def eye(gx=0, gy=0):
    """An open eye with the slit pupil moved gx, gy pixels from the middle."""
    e = [row[:] for row in EYE_OPEN]
    for y in (2 + gy, 3 + gy):
        if e[y][2 + gx] in "Gg":
            e[y][2 + gx] = "k"
    return e


def swat_path(side, phase):
    points, radii = SWAT_PATHS[phase]
    return ([(32 - x, y) for x, y in points] if side == "right" else points), radii


def tail_rings(c, g, path):
    """Tabby rings: every other 2.5px stretch along the tail, measured from where it leaves the body."""
    lengths = [0]
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        lengths.append(lengths[-1] + math.hypot(bx - ax, by - ay))
    for y in range(32):
        for x in range(32):
            if c.part[y][x] != "tail" or g[y][x] not in "HOM":
                continue
            best = None
            for i, ((ax, ay), (bx, by)) in enumerate(zip(path, path[1:])):
                dx, dy = bx - ax, by - ay
                t = max(0, min(1, ((x + .5 - ax) * dx + (y + .5 - ay) * dy) / (dx * dx + dy * dy)))
                d = (x + .5 - ax - t * dx) ** 2 + (y + .5 - ay - t * dy) ** 2
                if best is None or d < best[0]:
                    best = (d, lengths[i] + t * (lengths[i + 1] - lengths[i]))
            if best[1] > 5 and int(best[1] / 2.5) % 2 == 1:
                g[y][x] = "M"


def body(tail="rest", swat=None):
    """Blocks out, outlines and shades the sitting cat. swat is (side, phase) or None."""
    c = Canvas(32, 32)
    c.capsule("tail", *TAIL_PATHS[tail])
    c.ellipse("body", 16, 23.5, 6.3, 6)
    c.ellipse("body", 11.2, 26.6, 4.3, 3.6)
    c.ellipse("body", 20.8, 26.6, 4.3, 3.6)
    if not swat or swat[0] != "left":
        c.capsule("legL", [(14.4, 24.6), (14.3, 29.2)], [2.0, 1.9])
    if not swat or swat[0] != "right":
        c.capsule("legR", [(17.6, 24.6), (17.7, 29.2)], [2.0, 1.9])
    c.ellipse("head", 16, 12.5, 9.6, 7.4)
    c.poly("head", [(7.2, 10), (8.2, 1.5), (13.8, 6.4)])
    c.poly("head", [(24.8, 10), (23.8, 1.5), (18.2, 6.4)])
    if swat:
        c.capsule("swatleg", *swat_path(*swat))
    g = c.render()

    if swat:
        # cream paw at the end of the raised leg
        ex, ey = swat_path(*swat)[0][-1]
        for y in range(32):
            for x in range(32):
                if c.part[y][x] == "swatleg" and g[y][x] not in "XS" and (x + .5 - ex) ** 2 + (y + .5 - ey) ** 2 <= 2.6:
                    g[y][x] = "C"
        if swat[1] == "strike":
            # claws: the outline pixels at the tip of the paw turn white, ringed by a new outline
            out = -1 if swat[0] == "left" else 1
            tips = [(x, y) for y in range(32) for x in range(32)
                    if c.part[y][x] == "swatleg" and g[y][x] == "X" and (x + .5 - ex) * out > 0.6
                    and abs(y + .5 - ey) < 1.6]
            for x, y in tips:
                g[y][x] = "W"
                if 0 <= x + out < 32 and g[y][x + out] == ".":
                    g[y][x + out] = "X"

    tail_rings(c, g, TAIL_PATHS[tail][0])

    # cream bib, painted onto the fur so it has no outline of its own; it runs down onto the leg tops
    for y in range(32):
        for x in range(32):
            inside = ((x + 0.5 - 16) / 3.3) ** 2 + ((y + 0.5 - 22.2) / 4.6) ** 2 <= 1
            if inside and c.part[y][x] in ("body", "legL", "legR") and g[y][x] != "X":
                edge = ((x + 0.5 - 16) / 3.3) ** 2 + ((y + 0.5 - 22.2) / 4.6) ** 2 > 0.55
                g[y][x] = "c" if g[y][x] == "S" or (edge and x >= 16) else "C"
    return c, g


def sitting(gx=0, gy=0, tail="rest", eyes=True, swat=None):
    """The finished sitting cat. With eyes=False the eyes are left for the app to draw."""
    c, g = body(tail, swat)

    def put(x, y, ch):
        if g[y][x] != ".":
            g[y][x] = ch

    # inner ears
    for x, y in ((9, 4), (9, 5), (10, 5), (10, 6), (22, 4), (22, 5), (21, 5), (21, 6)):
        put(x, y, "P")
    for x, y in ((9, 6), (22, 6)):
        put(x, y, "C")

    # cream paws: the bottom rows of each front leg, above the outline
    for name in ("legL", "legR"):
        rows = sorted({y for y in range(32) for x in range(32) if c.part[y][x] == name})
        if not rows:
            continue
        for y in rows[-3:-1]:
            for x in range(32):
                if c.part[y][x] == name and g[y][x] not in "XS":
                    g[y][x] = "C" if y == rows[-3] else "c"

    # the face sticks out, so its lower half catches more light than the round-head shading gives it
    for y in range(12, 19):
        for x in range(9, 23):
            if c.part[y][x] == "head" and g[y][x] == "M":
                g[y][x] = "O"
    stamp(g, MUZZLE, 13, 15)

    # forehead and cheek stripes
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8), (7, 12), (8, 13), (24, 12), (23, 13)):
        if g[y][x] in "HOM":
            g[y][x] = "M"
    if eyes:
        for x, y in EYES:
            stamp(g, eye(gx, gy), x, y)
    ground_shadow(g, 6, 30)
    return g


def with_face(g, eye_sprite, mouth_open=False):
    """Draws the given eyes, and optionally the open mouth, onto a copy of an eyeless sitting frame."""
    g = [row[:] for row in g]
    for x, y in EYES:
        stamp(g, eye_sprite, x, y)
    if mouth_open:
        stamp(g, MOUTH_OPEN, *MOUTH_AT)
    return g
