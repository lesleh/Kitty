"""The cat sitting and facing you: body, tail positions, swats, eyes and mouth."""
import math

from cat import coat as coats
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
# A rounded arch: a contented squint. Soft-outline pixels at the ends taper it off.
EYE_HAPPY = grid("""
.....
.....
.XXX.
X...X
S...S
.....
""")
# Half-closed and flat: the look of a cat held up by the scruff that has accepted this.
EYE_FED_UP = grid("""
.....
.....
XXXXX
XGkGX
.XXX.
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
# Drawn at the mouth position: the tip of the tongue poking out below a closed mouth.
TONGUE = grid("""
......
......
......
......
..Pp..
""")
# A big yawn, wider and deeper than the meow.
MOUTH_YAWN = grid("""
..PP..
.CppC.
CmmmmC
mmPPmm
.mPPm.
..mm..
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

EARS = [(7.2, 10), (8.2, 1.5), (13.8, 6.4)]
# Ears pinned back and out to the side, as a cat does when it is about to pounce.
EARS_BACK = [(7.0, 10.2), (3.6, 4.6), (12.6, 7.2)]
# The right-hand ear (on screen) flicked out and down, for an ear twitch.
EAR_FLICK_RIGHT = [(24.8, 10.5), (27.6, 3.6), (19.0, 6.9)]
SHOULDER = (13.2, 21.5)

# One swat with the paw on the left of the screen; the right-hand swat mirrors it.
# lean: pixels the head moves sideways, negative towards the cursor (the body follows half as far).
# drop: pixels the head and body dip. paw: the swatting leg from the shoulder, or None.
SWAT_FRAMES = [
    # anticipation: sink low and rock away from the cursor, ears back
    dict(lean=1, drop=2, ears_back=True),
    # wind-up: rear up tall, the paw raised high and clear of the head with its pads showing
    dict(lean=1, drop=-3, ears_back=True, paw=[SHOULDER, (8.4, 13.0), (4.6, 6.4)], pads=True),
    # the strike: lunging in and down, the paw flung wide with claws out, a motion blur arc and the tail up
    dict(lean=-2, drop=0, ears_back=True, paw=[SHOULDER, (7.2, 18.6), (2.6, 18.6)],
         claws=True, smear=True, mouth=True, tail="up"),
    # follow-through: crouched low, the paw held out low and wide
    dict(lean=-2, drop=2, ears_back=True, paw=[SHOULDER, (8.0, 23.0), (3.4, 26.6)], tail="up"),
    # settle back
    dict(lean=-1, drop=0, ears_back=False),
]
PAW_RADII = [2.0, 1.9, 1.8]
# Where the paw starts the swipe, for the motion blur arc.
RAISED_PAW = (4.6, 6.4)


def eye(gx=0, gy=0):
    """An open eye with the slit pupil moved gx, gy pixels from the middle."""
    e = [row[:] for row in EYE_OPEN]
    for y in (2 + gy, 3 + gy):
        if e[y][2 + gx] in "Gg":
            e[y][2 + gx] = "k"
    return e


def mirrored(points):
    return [(32 - x, y) for x, y in points]


def swat_pose(side, index):
    """The pose for one swat frame, mirrored for the right-hand paw."""
    pose = dict(SWAT_FRAMES[index])
    if side == "right":
        pose["lean"] = -pose["lean"]
        if pose.get("paw"):
            pose["paw"] = mirrored(pose["paw"])
        # the right paw would tangle with the tail curled up that side
        pose["tail"] = "down"
    pose["side"] = side
    return pose


def inside_triangle(px, py, triangle, shrink=1.0):
    """Whether a point is inside a triangle scaled by `shrink` towards its centre."""
    cx = sum(x for x, _ in triangle) / 3
    cy = sum(y for _, y in triangle) / 3
    (ax, ay), (bx, by), (qx, qy) = [(cx + (x - cx) * shrink, cy + (y - cy) * shrink) for x, y in triangle]

    def side(x1, y1, x2, y2):
        return (px - x2) * (y1 - y2) - (x1 - x2) * (py - y2)

    d1, d2, d3 = side(ax, ay, bx, by), side(bx, by, qx, qy), side(qx, qy, ax, ay)
    return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))


def inner_ears(c, g, ears):
    """Pink inside each ear, worked out from the ear's shape."""
    for y in range(len(g)):
        for x in range(len(g[0])):
            if c.part[y][x] == "head" and g[y][x] not in "XS" and any(
                    inside_triangle(x + .5, y + .5, ear, 0.45) for ear in ears):
                g[y][x] = "P"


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
                g[y][x] = coats.STRIPE


def body(tail="rest", pose=None, coat="ginger"):
    """Blocks out, outlines and shades the sitting cat. pose comes from swat_pose, or None to sit still."""
    pose = pose or {}
    hx, hy = pose.get("lean", 0), pose.get("drop", 0)
    tx, ty = hx / 2, hy / 2
    side = pose.get("side")
    paw = pose.get("paw")
    if paw:
        paw = [(paw[0][0] + tx, paw[0][1] + ty)] + paw[1:]
    ears = EARS_BACK if pose.get("ears_back") else EARS
    ears = [[(x + hx, y + hy) for x, y in ears], [(32 - x + hx, y + hy) for x, y in ears]]
    if pose.get("ear_flick"):
        ears[1] = [(x + hx, y + hy) for x, y in EAR_FLICK_RIGHT]
    ears = [coats.ear(triangle, coat) for triangle in ears]
    lift_left, lift_right = pose.get("lift_legs", (0, 0))

    c = Canvas(32, 32)
    path, radii = TAIL_PATHS[tail]
    c.capsule("tail", path, coats.tail(radii, coat))
    c.ellipse("body", 16 + tx, 23.5 + ty, 6.3, 6)
    c.ellipse("body", 11.2, 26.6, 4.3, 3.6)
    c.ellipse("body", 20.8, 26.6, 4.3, 3.6)
    if not (paw and side == "left"):
        c.capsule("legL", [(14.4, 24.6), (14.3, 29.2 - lift_left)], [2.0, 1.9])
    if not (paw and side == "right"):
        c.capsule("legR", [(17.6, 24.6), (17.7, 29.2 - lift_right)], [2.0, 1.9])
    c.ellipse("head", 16 + hx, 12.5 + hy, 9.6, 7.4)
    c.poly("head", ears[0])
    c.poly("head", ears[1])
    if paw:
        c.capsule("swatleg", paw, PAW_RADII)
    g = c.render()

    if paw:
        # cream paw at the end of the raised leg
        ex, ey = paw[-1]
        for y in range(32):
            for x in range(32):
                if c.part[y][x] == "swatleg" and g[y][x] not in "XS" and (x + .5 - ex) ** 2 + (y + .5 - ey) ** 2 <= 2.6:
                    g[y][x] = "C"
        if pose.get("paw_in_front"):
            # A small paw in front of the face would be all outline, so give it a solid cream pad.
            for y in range(32):
                for x in range(32):
                    if c.part[y][x] == "swatleg" and g[y][x] != "X" and (x + .5 - ex) ** 2 + (y + .5 - ey) ** 2 <= 2.0:
                        g[y][x] = "C"
        if pose.get("pads"):
            # pink pads on a paw turned towards you
            for y in range(32):
                for x in range(32):
                    if c.part[y][x] == "swatleg" and g[y][x] not in "XS" and (x + .5 - ex) ** 2 + (y + .5 - ey) ** 2 <= 0.8:
                        g[y][x] = "P"
        out = -1 if side == "left" else 1
        if pose.get("claws"):
            # claws: the outline pixels at the tip of the paw turn white, ringed by a new outline
            tips = [(x, y) for y in range(32) for x in range(32)
                    if c.part[y][x] == "swatleg" and g[y][x] == "X" and (x + .5 - ex) * out > 0.6
                    and abs(y + .5 - ey) < 1.6]
            for x, y in tips:
                g[y][x] = "W"
                if 0 <= x + out < 32 and g[y][x + out] == ".":
                    g[y][x + out] = "X"
        if pose.get("smear"):
            # motion blur: the path the paw tip swept around the shoulder since it was raised, as a crescent
            # that is thin where the swipe started and thickest just behind the paw
            sx, sy = paw[0]
            rx, ry = RAISED_PAW if side == "left" else mirrored([RAISED_PAW])[0]
            start, stop = math.atan2(ry - sy, rx - sx), math.atan2(ey - sy, ex - sx)
            if side == "left" and stop > start:
                stop -= 2 * math.pi
            if side == "right" and stop < start:
                stop += 2 * math.pi
            near, far = math.hypot(rx - sx, ry - sy), math.hypot(ex - sx, ey - sy)
            for y in range(32):
                for x in range(32):
                    if g[y][x] != ".":
                        continue
                    dx, dy = x + .5 - sx, y + .5 - sy
                    angle = math.atan2(dy, dx)
                    if side == "left" and angle > start:
                        angle -= 2 * math.pi
                    if side == "right" and angle < start:
                        angle += 2 * math.pi
                    t = (angle - start) / (stop - start)
                    track = near + (far - near) * t + 1.4
                    if 0.15 <= t <= 1 and track - 0.4 - 2.0 * t <= math.hypot(dx, dy) <= track + 0.6:
                        g[y][x] = "w"

    tail_rings(c, g, TAIL_PATHS[tail][0])

    # cream bib, painted onto the fur so it has no outline of its own; it runs down onto the leg tops
    for y in range(32):
        for x in range(32):
            inside = ((x + 0.5 - 16 - tx) / 3.3) ** 2 + ((y + 0.5 - 22.2 - ty) / 4.6) ** 2 <= 1
            if inside and c.part[y][x] in ("body", "legL", "legR") and g[y][x] != "X":
                edge = ((x + 0.5 - 16 - tx) / 3.3) ** 2 + ((y + 0.5 - 22.2 - ty) / 4.6) ** 2 > 0.55
                g[y][x] = "c" if g[y][x] == "S" or (edge and x >= 16 + tx) else "C"
    return c, g, ears


def ginger_patches(head_x, head_y):
    """Ginger and white: white muzzle, chin, chest, belly, legs and back feet; pale ginger everywhere else."""
    return [
        coats.patch("head", head_x, head_y + 4.6, 5.4, 3.0, coats.WHITE),
        coats.patch("body", 16, 24.6, 5.0, 6.2, coats.WHITE),
        coats.whole("legL", coats.WHITE),
        coats.whole("legR", coats.WHITE),
        coats.whole("swatleg", coats.WHITE),
        coats.patch("body", 11.2, 29.4, 3.4, 1.6, coats.WHITE),
        coats.patch("body", 20.8, 29.4, 3.4, 1.6, coats.WHITE),
    ]


def calico_patches(head_x, head_y):
    """Orange over the left ear, black over the right, a black haunch, an orange side and a black tail."""
    return [
        coats.patch("head", head_x - 5, head_y - 5, 5.5, 5.0, coats.ORANGE),
        coats.patch("head", head_x + 5.5, head_y - 6, 5.0, 4.0, coats.BLACK),
        coats.whole("tail", coats.BLACK),
        coats.patch("body", 10.5, 26.5, 4.2, 3.6, coats.BLACK),
        coats.patch("body", 21.5, 22.5, 3.5, 4.0, coats.ORANGE),
    ]


def finish(c, g, ears, pose, eye_sprites, coat="ginger"):
    """Adds the hand-placed details: inner ears, paws, muzzle, stripes and eyes."""
    hx, hy = pose.get("lean", 0), pose.get("drop", 0)

    def put(x, y, ch):
        if g[y][x] != ".":
            g[y][x] = ch

    # inner ears: hand-placed for upright ears, worked out from the ear's shape for any other
    if pose.get("ears_back") or coats.big_ears(coat):
        auto_ears = ears
    else:
        auto_ears = ears[1:] if pose.get("ear_flick") else []
    inner_ears(c, g, auto_ears)
    if not (pose.get("ears_back") or coats.big_ears(coat)):
        upright = [(x, y) for x, y in ((9, 4), (9, 5), (10, 5), (10, 6), (22, 4), (22, 5), (21, 5), (21, 6))
                   if x < 16 or not pose.get("ear_flick")]
        for x, y in upright:
            put(x + hx, y + hy, "P")
        for x, y in ((9, 6), (22, 6)):
            if x < 16 or not pose.get("ear_flick"):
                put(x + hx, y + hy, "C")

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
    for y in range(12 + hy, 19 + hy):
        for x in range(9 + hx, 23 + hx):
            if c.part[y][x] == "head" and g[y][x] == "M":
                g[y][x] = "O"
    # A paw raised in front of the face hides whatever of the face is behind it.
    behind = c.part if pose.get("paw_in_front") else None
    stamp_behind(g, MOUTH_OPEN if pose.get("mouth") else MUZZLE, MOUTH_AT[0] + hx, MOUTH_AT[1] + hy, behind)

    # forehead and cheek stripes
    for x, y in ((15, 6), (16, 6), (13, 7), (18, 7), (15, 8), (16, 8), (7, 12), (8, 13), (24, 12), (23, 13)):
        if g[y + hy][x + hx] in "HOM":
            g[y + hy][x + hx] = coats.STRIPE
    if eye_sprites:
        for (x, y), sprite in zip(EYES, eye_sprites):
            stamp_behind(g, sprite, x + hx, y + hy, behind)
    for x, y in pose.get("tongue", []):
        g[y][x] = "P"
    if coat == "calico":
        coats.recolour(g, c.part, calico_patches(16 + hx, 12.5 + hy))
    elif coat == "ginger":
        coats.recolour(g, c.part, ginger_patches(16 + hx, 12.5 + hy), base=coats.LIGHT_GINGER)
    elif coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat, front=True)
    ground_shadow(g, 6, 30)
    return g


def sitting(gx=0, gy=0, tail="rest", eyes=True, coat="ginger", ear_flick=False):
    """The sitting cat. With eyes=False the eyes are left for the app to draw."""
    pose = {"ear_flick": True} if ear_flick else {}
    c, g, ears = body(tail, pose, coat)
    return finish(c, g, ears, pose, [eye(gx, gy)] * 2 if eyes else None, coat)


def stamp_behind(g, sprite, x, y, parts):
    """Like stamp, but leaves alone any pixel that belongs to the raised paw."""
    for j, row in enumerate(sprite):
        for i, ch in enumerate(row):
            if ch != "." and 0 <= y + j < 32 and 0 <= x + i < 32:
                if parts is None or parts[y + j][x + i] != "swatleg":
                    g[y + j][x + i] = ch


# Grooming: the paw on the left of the screen comes up to the mouth to be licked, then wipes the face.
GROOM_FRAMES = [
    # licking, tongue on the paw
    dict(paw=[SHOULDER, (13.6, 19.6), (14.6, 17.4)], paw_in_front=True, tongue=[(16, 17), (16, 18)]),
    # licking, tongue in
    dict(paw=[SHOULDER, (13.6, 19.8), (14.5, 17.9)], paw_in_front=True),
    # wiping the cheek, head tipped into the paw
    dict(lean=-1, paw=[SHOULDER, (11.4, 17.6), (10.2, 13.8)], paw_in_front=True),
    # wiping over the ear
    dict(lean=-1, paw=[SHOULDER, (11.2, 16.0), (10.4, 10.6)], paw_in_front=True),
]


def groom(index, coat="ginger"):
    """One grooming frame, eyes closed in concentration."""
    pose = dict(GROOM_FRAMES[index], side="left")
    c, g, ears = body("rest", pose, coat)
    return finish(c, g, ears, pose, [EYE_CLOSED] * 2, coat)


def knead(index, coat="ginger"):
    """Kneading: one front paw lifted, then the other. The app draws the eyes."""
    pose = {"lift_legs": [(3, 0), (0, 3)][index]}
    c, g, ears = body("rest", pose, coat)
    return finish(c, g, ears, pose, None, coat)


def crouch(index, coat="ginger"):
    """Crouched low with ears back, shifting from side to side before a pounce."""
    pose = dict(lean=[-1, 1][index], drop=1, ears_back=True)
    c, g, ears = body("rest", pose, coat)
    return finish(c, g, ears, pose, [EYE_HUNTING] * 2, coat)


def sink(coat="ginger"):
    """Sinking down to sleep, eyes shut and head drooping to where it will lie."""
    pose = dict(lean=-2, drop=4)
    c, g, ears = body("down", pose, coat)
    return finish(c, g, ears, pose, [EYE_CLOSED] * 2, coat)


def swat(side, index, coat="ginger"):
    """One frame of a swat, with the wide hunting eyes drawn in, since the head moves."""
    pose = swat_pose(side, index)
    c, g, ears = body(pose.get("tail", "rest"), pose, coat)
    return finish(c, g, ears, pose, [EYE_HUNTING] * 2, coat)


def with_face(g, eye_sprite, mouth_open=False):
    """Draws the given eyes, and optionally the open mouth, onto a copy of an eyeless sitting frame."""
    g = [row[:] for row in g]
    for x, y in EYES:
        stamp(g, eye_sprite, x, y)
    if mouth_open:
        stamp(g, MOUTH_OPEN, *MOUTH_AT)
    return g
