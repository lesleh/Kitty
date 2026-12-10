#!/usr/bin/env python3
"""Draws the sprites for the catman video that the app does not have: ginger prowling, freezing, grinning and
squashed, the calico twitching an ear, Catman in his mask and cape, the fight, and the large
close-ups of eyes, claws and teeth.

    python3 tools/video/stages/catman.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.

Catman's sprites are 64 by 48, with the usual 32 by 32 cat frame at (16, 12), to leave room for the mask's tall
ears and the cape.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import coat as coats  # noqa: E402
from cat import sitting, sleeping, walking  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import blank, copy, grid, png_bytes, stamp, to_rgba  # noqa: E402
from shapes import Canvas  # noqa: E402

PALETTE = dict(COLOURS) | {
    "1": (136, 166, 228, 255),  # mask and cape: light
    "2": (88, 112, 178, 255),  # mask and cape: slate blue
    "3": (58, 72, 128, 255),  # mask and cape: shadow
    "5": (26, 30, 58, 255),  # cape lining
    "6": (178, 172, 184, 255),  # dust: light
    "7": (130, 126, 142, 255),  # dust
    "8": (90, 86, 104, 255),  # dust: shadow
    "9": (54, 52, 66, 255),  # dust: outline
}
# His ghost stripes are lost in the dark, and show only in a flash: see LIT.
PALETTE["U"] = PALETTE["K"]
# Catman in a flash of lightning: his rusty black lifts, and the ghost stripes show against it.
LIT = dict(PALETTE) | {
    "K": (112, 86, 82, 255),
    "J": (156, 146, 168, 255),
    "L": (72, 58, 62, 255),
    "U": (30, 24, 30, 255),
}

# Where the cat's 32 by 32 frame sits in a Catman sprite.
PAD_X, PAD_Y = 16, 12
WIDE, TALL = 64, 48


def flood(g, x, y, ch):
    if 0 <= y < len(g) and 0 <= x < len(g[0]) and g[y][x] != ".":
        g[y][x] = ch


def inside_poly(x, y, pts):
    c = False
    for i in range(len(pts)):
        (x1, y1), (x2, y2) = pts[i], pts[i - 1]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def shape(w, h, test, light="1", mid="2", dark="3", edge="X", lit_from=(-0.3, -1)):
    """A filled shape with the cats' dark outline, shaded from the top: the mask and the cape."""
    g = blank(w, h)
    filled = [[test(x + .5, y + .5) for x in range(w)] for y in range(h)]
    ys = [y for y in range(h) for x in range(w) if filled[y][x]]
    if not ys:
        return g
    top, bottom = min(ys), max(ys)
    for y in range(h):
        for x in range(w):
            if not filled[y][x]:
                continue
            border = any(
                not (0 <= y + dy < h and 0 <= x + dx < w and filled[y + dy][x + dx])
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if border:
                g[y][x] = edge
                continue
            u = (y - top) / max(1, bottom - top)
            g[y][x] = light if u < 0.25 else mid if u < 0.7 else dark
    return g


def padded(g):
    """A cat frame placed in a Catman-sized sprite."""
    out = blank(WIDE, TALL)
    return stamp(out, g, PAD_X, PAD_Y)


def over(base, top):
    return stamp(copy(base), top, 0, 0)


# MARK: - Catman's coat

coats.REPAINTS["catman"] = coats.BLACK_CAT
coats.STRIPES["catman"] = coats.tabby_stripes
coats.EYES["catman"] = coats.EYES["black"]
coats.CLOSED_EYES["catman"] = "J"

# His eyes, calm to the point of boredom: the lid low and level.
CALM = grid("""
.....
.....
XXXXX
XGGkX
XGGGX
.XXX.
""")
CALM_SIDE_NEAR = grid("""
.....
.....
XXXXX
XGGkX
XGGkX
.XXX.
""")
CALM_SIDE_FAR = grid("""
....
....
XXXX
XGkX
XGGX
.XX.
""")


def gold(g):
    return coats.eye_colours(g, "catman")


# MARK: - The mask

def front_mask(hx=0, hy=0, ears_up=True):
    """The mask on a cat facing you: a band over the eyes with pointed wings, and its own tall ears inside the real
    ones. Eye holes are left for the eyes, which are drawn over it."""
    ox, oy = PAD_X + hx, PAD_Y + hy

    def test(x, y):
        x -= ox
        y -= oy
        band = inside_poly(x, y, [(5.4, 8.6), (16, 6.2), (26.6, 8.6), (25.4, 14.6), (19.5, 15.4), (16, 13.6),
                                  (12.5, 15.4), (6.6, 14.6)])
        left = ears_up and inside_poly(x, y, [(9.2, 7.6), (10.4, -3.4), (15.0, 5.0)])
        right = ears_up and inside_poly(x, y, [(22.8, 7.6), (21.6, -3.4), (17.0, 5.0)])
        return band or left or right

    return shape(WIDE, TALL, test)


def side_mask(hx, hy):
    """The mask on a cat side on, facing right: a band round the eyes and two tall ears, the far one behind."""
    ox, oy = PAD_X + hx, PAD_Y + hy

    def test(x, y):
        x -= ox
        y -= oy
        band = inside_poly(x, y, [(15.0, 9.0), (22, 7.6), (30.6, 9.4), (30.6, 14.8), (26.4, 16.2), (22.4, 15.2),
                                  (17.0, 16.4), (14.6, 13.4)])
        near = inside_poly(x, y, [(16.8, 9.4), (17.8, -1.6), (22.4, 8.0)])
        far = inside_poly(x, y, [(24.2, 8.2), (27.4, -2.0), (29.4, 9.6)])
        return band or near or far

    return shape(WIDE, TALL, test)


def back_mask(hx=0, hy=0):
    """The mask from behind: the strap round the back of his head, and the tall ears' backs."""
    ox, oy = PAD_X + hx, PAD_Y + hy

    def test(x, y):
        x -= ox
        y -= oy
        strap = 8.4 <= y <= 11.0 and ((x - 16) / 9.7) ** 2 + ((y - 12.5) / 7.5) ** 2 <= 1
        left = inside_poly(x, y, [(9.2, 7.6), (10.4, -3.4), (15.0, 5.0)])
        right = inside_poly(x, y, [(22.8, 7.6), (21.6, -3.4), (17.0, 5.0)])
        return strap or left or right

    return shape(WIDE, TALL, test)


# MARK: - The cape

def front_cape(phase):
    """The cape behind a cat facing you, flaring out past both sides and billowing to the left."""
    ox, oy = PAD_X, PAD_Y

    def edge(y, side):
        u = max(0, (y - 18) / 13)
        wave = math.sin(phase + y * 0.55) * 1.6 * u
        if side < 0:
            return 9.5 - 9.5 * u ** 0.8 - 4.5 * u * u + wave
        return 22.5 + 5.5 * u ** 0.8 + wave * 0.6

    def test(x, y):
        x -= ox
        y -= oy
        if y < 17 or y > 31.5:
            return False
        # The hem lifts in a wave as it billows.
        hem = 31.5 - 2.6 * (0.5 + 0.5 * math.sin(phase * 1 + x * 0.45)) * max(0, (16 - x) / 22)
        return edge(y, -1) <= x <= edge(y, 1) and y <= hem

    return shape(WIDE, TALL, test, light="2", mid="3", dark="5")


def side_cape(phase, flying=False):
    """The cape streaming back from the shoulders of a cat side on, facing right."""
    ox, oy = PAD_X, PAD_Y
    length = 30 if flying else 22

    def test(x, y):
        x -= ox
        y -= oy
        along = (19 - x) / length
        if along < 0 or along > 1:
            return False
        middle = 14.5 + (2 if flying else 5) * along + math.sin(phase + along * 7) * (1.2 + 3.2 * along)
        half = 2.0 + (4.6 if flying else 4.0) * along
        return abs(y - middle) <= half

    return shape(WIDE, TALL, test, light="2", mid="3", dark="5")


def back_cape(phase):
    """The cape seen from behind, over his back from the shoulders to the ground, billowing out to the left."""
    ox, oy = PAD_X, PAD_Y

    def test(x, y):
        x -= ox
        y -= oy
        if y < 16.5 or y > 31.4:
            return False
        u = (y - 16.5) / 15
        wave = math.sin(phase + y * 0.5) * 2.2 * u
        left = 9.6 - 6.5 * u - 4 * u * u + wave
        right = 22.4 + 5 * u + wave * 0.5
        hem = 31.4 - 3 * (0.5 + 0.5 * math.sin(phase + x * 0.5)) * max(0, (12 - x) / 20)
        return left <= x <= right and y <= hem

    return shape(WIDE, TALL, test, light="1", mid="2", dark="3")


def tie(g, points):
    for x, y in points:
        g[PAD_Y + y][PAD_X + x] = "1"
    return g


# MARK: - Catman's poses

def catman_sit(eyes=CALM, tail="rest"):
    """Standing guard: sitting, facing you, in the mask. The cape is drawn behind him on its own."""
    c, g, ears = sitting.body(tail, {}, "catman")
    g = sitting.finish(c, g, ears, {}, [gold(copy(eyes))] * 2, "catman")
    out = over(padded(g), front_mask())
    for (x, y), eye in zip(sitting.EYES, [gold(copy(eyes))] * 2):
        stamp(out, eye, PAD_X + x, PAD_Y + y)
    # The cape's ties at his neck.
    return tie(out, [(12, 19), (13, 20), (19, 19), (18, 20)])


def catman_back(yawn=False):
    """From behind: the back of his head and body in fur, the strap, and the mask's ears. Yawning, his head
    tips back and his own ears flatten, but the mask's ears stay up."""
    pose = {"drop": -1, "ears_back": True} if yawn else {}
    c, g, ears = sitting.body("rest", pose, "catman")
    # Mirror the tail to his other side, as seen from behind, and paint out the face.
    g = [row[::-1] for row in g]
    parts = [row[::-1] for row in c.part]
    for y in range(32):
        for x in range(32):
            if g[y][x] in ".X":
                continue
            part = parts[y][x]
            if part == "head" and g[y][x] in "CcPpmS":
                g[y][x] = "O"
            if part in ("body", "legL", "legR") and g[y][x] in "Cc":
                g[y][x] = "O"
    coats.repaint(g, parts, "catman")
    if yawn:
        # The open jaw shows past his cheek as his head tips back.
        for x, y, ch in ((24, 13, "X"), (25, 13, "X"), (25, 14, "m"), (26, 14, "X"), (24, 14, "m")):
            g[y][x] = ch
    out = padded(g)
    return over(out, back_mask(0, -1 if yawn else 0))


def side_spec(base, head=None, legs=None, tail=None, eyes=None):
    spec = dict(base)
    if head is not None:
        spec["head"] = head
    if legs is not None:
        spec["legs"] = legs
    if tail is not None:
        spec["tail"] = tail
    if eyes is not None:
        spec["eyes"] = eyes
    return spec


# A walk frame for Catman, near front paw lifted: he freezes like this when she stirs.
WALK_FREEZE = dict(
    body=([(7.5, 21.5), (16.5, 21.5)], [5.0, 5.0]),
    head=(0, 0),
    legs=[("farfront", (19, 24), (19.5, 29.3), "furdark"), ("farback", (9, 24), (11, 29.3), "furdark"),
          ("nearback", (7, 24), (5, 29.3), "fur"), ("nearfront", (17, 24), (21.5, 24.8), "fur")],
    tail=([(4, 21), (2.2, 15), (2.8, 10), (5, 7.5)], [1.8, 1.7, 1.6, 1.5]),
    eyes=(CALM_SIDE_NEAR, CALM_SIDE_FAR),
    saddle=(12.5, 18.5), hips=(7.5, 18.5),
)


def catman_side(spec):
    """Catman side on, facing right, in the mask, with calm gold eyes."""
    spec = dict(spec, eyes=tuple(gold(copy(e)) for e in spec["eyes"]))
    g = walking.side(spec, "catman")
    hx, hy = spec["head"]
    out = over(padded(g), side_mask(hx, hy))
    near, far = spec["eyes"]
    stamp(out, near, PAD_X + 18 + hx, PAD_Y + 11 + hy)
    stamp(out, far, PAD_X + 25 + hx, PAD_Y + 11 + hy)
    return out


def catman_tackle():
    """The flying tackle, facing right: stretched flat out like the leap, front paws first, utterly calm."""
    spec = side_spec(walking.LEAP, eyes=(CALM_SIDE_NEAR, CALM_SIDE_FAR))
    return catman_side(spec)


def under(cape, cat):
    return stamp(copy(cape), cat, 0, 0)


# MARK: - Ginger

NARROW_NEAR = grid("""
.....
.....
XXXXX
XGGkX
XgGkX
.XXX.
""")
NARROW_FAR = grid("""
....
....
XXXX
XGkX
XgkX
.XX.
""")
# Narrowed, looking away to the left, at us.
AWAY_NEAR = grid("""
.....
.....
XXXXX
XkGGX
XkGgX
.XXX.
""")
AWAY_FAR = grid("""
....
....
XXXX
XkGX
XkgX
.XX.
""")
# Frozen: wide open, looking straight at her.
WIDE_NEAR = grid("""
.XXX.
XWggX
XGGkX
XGGkX
XGGGX
.XXX.
""")
WIDE_FAR = grid("""
.XX.
XggX
XGkX
XGkX
XGGX
.XX.
""")
# The grin spreads back along his cheek, then shows teeth.
GRINS = [
    grid("""
.....PP.
...CCpCC
..CCmCmC
...ccmc.
"""),
    grid("""
.....PP.
...CCpCC
.mCCmCmC
..mmcmm.
"""),
    grid("""
.....PP.
...CCpCC
mmCCmCmm
.mmmmmm.
"""),
    grid("""
.....PP.
...CCpCC
mmmmmmmm
mWWWWWWm
.mWmmWm.
..mmmm..
"""),
]

PROWL_HEAD = (1, 7)
PROWL_TAIL = ([(3, 23.5), (1.2, 26.0), (1.4, 28.6)], [1.7, 1.6, 1.4])
# Low and slow: the body near the ground, the head below the shoulders, each step held.
PROWL_FEET = [
    # (far front, far back, near back, near front) as (hip, foot)
    ((19.5, 25.5), (22.5, 29.3), (8.5, 25.5), (5.0, 29.3), (6.5, 26.0), (9.5, 29.3), (17.5, 26.0), (16.0, 29.3)),
    ((19.5, 25.5), (21.0, 29.3), (8.5, 25.5), (6.5, 29.3), (6.5, 26.0), (8.0, 28.4), (17.5, 26.0), (18.5, 28.4)),
    ((19.5, 25.5), (18.5, 29.3), (8.5, 25.5), (9.0, 29.3), (6.5, 26.0), (4.5, 29.3), (17.5, 26.0), (21.5, 29.3)),
    ((19.5, 25.5), (20.0, 28.4), (8.5, 25.5), (7.5, 28.4), (6.5, 26.0), (6.0, 29.3), (17.5, 26.0), (19.5, 29.3)),
]


def prowl_spec(frame, eyes=(NARROW_NEAR, NARROW_FAR), raised=False):
    ff, ffoot, fb, fbfoot, nb, nbfoot, nf, nffoot = PROWL_FEET[frame]
    if raised:
        nffoot = (22.0, 23.6)
    return dict(
        body=([(6.0, 23.0), (17.0, 23.4)], [4.2, 4.0]),
        head=PROWL_HEAD,
        legs=[("farfront", ff, ffoot, "furdark"), ("farback", fb, fbfoot, "furdark"),
              ("nearback", nb, nbfoot, "fur"), ("nearfront", nf, nffoot, "fur")],
        tail=PROWL_TAIL,
        eyes=eyes,
        saddle=(11.5, 20.5), hips=(6, 20.5),
    )


def ginger_side(spec, grin=None):
    g = walking.side(spec, "ginger")
    if grin is not None:
        hx, hy = spec["head"]
        stamp(g, GRINS[grin], 21 + hx, 16 + hy)
    return g


def glow(g):
    """Only the eyes of a frame, for drawing them over the dark unlit, so they shine."""
    out = blank(len(g[0]), len(g))
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch in "GgkW+=":
                out[y][x] = ch
    return out


def eyes_only(g):
    """Only the gold of his eyes, which catch what light there is."""
    out = blank(len(g[0]), len(g))
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch in "Qq":
                out[y][x] = ch
    return out


SQUEEZE_LEFT = grid("""
.....
.....
XX...
..XX.
XX...
.....
""")
SQUEEZE_RIGHT = grid("""
.....
.....
...XX
.XX..
...XX
.....
""")


def ginger_squashed():
    """Struck mid-swat: head knocked to the left, eyes squeezed shut, mouth open, the paw still raised."""
    pose = sitting.swat_pose("right", 2)
    pose = dict(pose, lean=-3, drop=1, smear=False)
    c, g, ears = sitting.body("down", pose, "ginger")
    return sitting.finish(c, g, ears, dict(pose, mouth=True), [SQUEEZE_LEFT, SQUEEZE_RIGHT], "ginger")


# MARK: - The calico

def calico_twitch():
    """Asleep, with the back ear flicked."""
    saved = sleeping.EARS
    sleeping.EARS = [saved[0], [(12.6, 17.0), (19.8, 15.4), (18.6, 20.2)]]
    try:
        return coats.eye_colours(sleeping.sleeping(0, "calico"), "calico")
    finally:
        sleeping.EARS = saved


# MARK: - The fight

def fight(frame):
    """A cloud of dust with bits of both cats sticking out: paws, a tail, a corner of cape."""
    g = blank(WIDE, TALL)
    centre = (32, 27)

    def rnd(i):
        return (math.sin(i * 12.9898 + frame * 78.233) * 43758.5453) % 1

    puffs = [(centre[0] + 18 * (rnd(i) - 0.5), centre[1] + 10 * (rnd(i + 50) - 0.5), 6 + 5 * rnd(i + 99))
             for i in range(9)]

    c = Canvas(WIDE, TALL)
    # The bits sticking out, drawn first so the cloud overlaps where they join it.
    limbs = [
        ("legG", [(22, 24), (8 + 3 * math.sin(frame * 2.1), 18 + 4 * math.cos(frame * 1.7))], "fur"),
        ("legK", [(40, 22), (54 + 2 * math.cos(frame * 1.3), 14 + 4 * math.sin(frame * 2.3))], "fur"),
        ("tailG", [(28, 34), (20, 42 - frame % 2), (12, 43)], "fur"),
        ("legK2", [(38, 33), (50, 41 + frame % 2)], "fur"),
    ]
    for name, pts, ramp in limbs:
        c.capsule(name, pts, [2.2, 1.9, 1.6][: len(pts)], ramp=ramp)
    for i, (x, y, r) in enumerate(puffs):
        c.ellipse(f"dust{i}", x, y, r, r * 0.8)
    rendered = c.render()
    for y in range(TALL):
        for x in range(WIDE):
            ch = rendered[y][x]
            part = c.part[y][x]
            if ch == ".":
                continue
            if part.startswith("dust"):
                g[y][x] = {"X": "9", "S": "8", "H": "6", "O": "7", "M": "8"}.get(ch, "7")
            elif part in ("legG", "tailG"):
                g[y][x] = "X" if ch == "X" else {"H": "h", "O": "o", "M": "n"}.get(ch, "o")
            else:
                g[y][x] = "X" if ch == "X" else {"H": "J", "O": "K", "M": "L"}.get(ch, "K")
    # Both heads poking out of the cloud, so it reads as the two of them: ginger wide-eyed on the left, Catman's mask
    # on the right, each knocked about a pixel or two every frame.
    dx, dy = round(2 * math.sin(frame * 2.3)), round(math.cos(frame * 1.9))
    ginger = ginger_side(prowl_spec(0, eyes=(WIDE_NEAR, WIDE_FAR), raised=True))
    stamp(g, [row[15:32] for row in ginger[11:27]], 8 + dx, 8 + dy)
    stamp(g, [row[22:43] for row in catman_sit()[9:31]], 31 - dx, 1 - dy)
    # Paws: cream on his, claws on Catman's.
    for x, y in ((8, 18), (9, 18), (8, 17)):
        flood(g, x + round(3 * math.sin(frame * 2.1)), y + round(4 * math.cos(frame * 1.7)) - 18 + 18, "C")
    # The corner of the cape, whipping out of the top right.
    for y in range(TALL):
        for x in range(WIDE):
            u = (x - 38) / 22
            middle = 9 + 4 * math.sin(frame * 1.9 + u * 6) * u
            if 0 <= u <= 1 and abs(y - middle) <= 1.2 + 2.6 * u and g[y][x] in ".9":
                g[y][x] = "2" if abs(y - middle) < 1.2 + 1.8 * u else "3"
    # Rings of ginger stripes on the tail.
    for x in range(12, 28, 3):
        for y in range(36, 45):
            if g[y][x] in "ohn":
                g[y][x] = "n"
    return g


# MARK: - Close-ups

# Drawn far bigger than the cats, to fill the frame. Fur is shaded and striped by formula rather than built from
# body parts.
CLOSE = dict(PALETTE) | {
    "0": (198, 204, 216, 255),  # claw shadow
    "<": (206, 192, 168, 255),  # teeth: ivory
    ">": (138, 124, 110, 255),  # teeth: shadow
    "+": (196, 246, 150, 255),  # iris: light green
    "=": (40, 104, 52, 255),  # iris: deep green
    "~": (46, 40, 48, 255),  # inside the mouth
}

GINGER_FUR = ("h", "o", "n")


def fur(x, y, w, h, colours=GINGER_FUR, stripes=True, seed=0.0):
    """Fur lit from the top left, with tabby stripes in broken arcs round the middle of the frame."""
    light, mid, dark = colours
    u, v = x / w, y / h
    shade = 0.55 - 0.45 * u - 0.6 * v + 0.12 * math.sin(x * 0.9 + y * 0.4 + seed)
    if stripes:
        dx, dy = (x - w * 0.5) / w, (y - h * 0.55) / h
        r = math.hypot(dx * 1.6, dy)
        angle = math.atan2(dy, dx)
        band = math.sin(r * 34 + 1.4 * math.sin(angle * 3 + seed) + seed)
        broken = math.sin(angle * 11 + r * 9 + seed) > -0.35
        if band > 0.78 and broken and r > 0.36:
            return dark
    return light if shade > 0.25 else mid if shade > -0.25 else dark


def lids(x, cx, cy, a, top, bottom, openness):
    """The upper and lower lid lines at column x of an almond eye, or None outside its corners."""
    d = (x - cx) / a
    if abs(d) >= 1:
        return None
    curve = 1 - d * d
    return cy - top * openness * curve ** 0.85, cy + bottom * max(openness, 0.12) * curve


def draw_eye(g, cx, cy, a, top, bottom, openness, pupil, iris_r, skin=None):
    """An eye into g: lids open to `openness`, a slit pupil `pupil` wide, or round when `pupil` is negative. With
    openness 0 it is shut, and the lid line curves down like a sleeping cat's."""
    h, w = len(g), len(g[0])
    for x in range(w):
        lid = lids(x + .5, cx, cy, a, top, bottom, openness)
        if lid is None:
            continue
        upper, lower = lid
        for y in range(h):
            yc = y + .5
            if openness <= 0.02:
                line = cy - 1 + 5 * (1 - ((x + .5 - cx) / a) ** 2)
                if abs(yc - line) <= 1.1:
                    g[y][x] = "X"
                elif skin and line + 1 < yc < line + 2.2:
                    g[y][x] = skin
                continue
            if upper - 2.0 <= yc < upper:
                g[y][x] = "X"
            elif lower < yc <= lower + 1.0:
                g[y][x] = "X"
            elif upper <= yc <= lower:
                dx, dy = x + .5 - cx, yc - (cy + 0.5)
                r = math.hypot(dx, dy)
                if pupil < 0:
                    inside = r <= -pupil
                else:
                    inside = abs(dx) <= pupil * max(0, 1 - (dy / iris_r) ** 2) ** 0.5
                if inside:
                    g[y][x] = "k"
                elif yc < upper + 1.6:
                    g[y][x] = "="
                elif yc < upper + 3.2 or r > iris_r * 0.92:
                    g[y][x] = "g"
                elif dy > iris_r * 0.25:
                    g[y][x] = "+"
                else:
                    g[y][x] = "G"
    # The glint: a block and a dot, up and to the left of the pupil.
    if openness > 0.3:
        gx, gy = int(cx - iris_r * 0.45), int(cy - top * openness * 0.45)
        for x, y in ((gx, gy), (gx + 1, gy), (gx, gy + 1), (gx + 1, gy + 1), (gx + 3, gy + 3)):
            if 0 <= y < h and 0 <= x < w and g[y][x] in "Gg=+":
                g[y][x] = "W"


def ginger_eye(openness=1.0, pupil=1.6):
    """One of ginger's eyes, filling the frame. Its middle is where the video puts the reflection."""
    w, h = 54, 52
    g = [[fur(x, y, w, h) for x in range(w)] for y in range(h)]
    draw_eye(g, 27, 26, 20, 11, 8, openness, pupil, 12)
    return g


def ginger_eyes(openness, pupil):
    """Both of ginger's eyes, close."""
    w, h = 64, 78
    g = [[fur(x, y, w, h) for x in range(w)] for y in range(h)]
    for cx in (16, 48):
        draw_eye(g, cx, 39, 12, 9, 6, openness, pupil, 8)
    # The bridge of the nose between them, a shade darker.
    for y in range(43, 78):
        for x in range(26, 38):
            if abs(x + .5 - 32) < (y - 41) * 0.4 and g[y][x] == "h":
                g[y][x] = "o"
    return g


def calico_eye():
    """One of the calico's eyes, shut, framed like ginger's: orange above, white below."""
    w, h = 54, 52
    g = []
    for y in range(h):
        row = []
        for x in range(w):
            if y < 22.5 + 5 * math.sin(x * 0.11 + 0.6):
                row.append(fur(x, y, w, h, ("H", "O", "M"), seed=1))
            else:
                row.append(fur(x, y, w, h, ("C", "C", "c"), stripes=False, seed=2))
        g.append(row)
    draw_eye(g, 27, 26, 20, 11, 8, 0, 0, 12, skin="c")
    return g


def paw(claws):
    """Ginger's front paw from the front, toes down, with `claws` of its 4 claws out: a fraction slides the next
    one part way."""
    w, h = 48, 44
    g = blank(w, h)
    toes = [(13.0, 30.0), (20.6, 32.0), (27.4, 32.0), (35.0, 30.0)]
    c = Canvas(w, h)
    c.capsule("leg", [(24, -4), (24, 16)], [10.5, 11.5])
    c.ellipse("pad", 24, 24, 15.5, 8.5, ramp="cream")
    for i, (x, y) in enumerate(toes):
        c.ellipse(f"toe{i}", x, y, 4.4, 4.6, ramp="cream")
    rendered = c.render()
    for y in range(h):
        for x in range(w):
            ch = rendered[y][x]
            if ch == ".":
                continue
            if c.part[y][x] == "leg" and ch != "X":
                ring = (y + int(abs(x - 24) * 0.25)) % 6 < 2 and y < 15
                shade = "h" if x < 20 else "o" if x < 30 else "n"
                g[y][x] = "n" if ring else shade
            else:
                g[y][x] = ch
    for i, (x, y) in enumerate(toes):
        out = clamp01(claws - i)
        if out <= 0:
            continue
        length = 10 * out
        lean = (i - 1.5) * 0.35
        top = y + 3
        for yy in range(int(top), min(h, int(top + length) + 1)):
            u = (yy - top) / max(1, length)
            half = 1.9 * (1 - u) + 0.4
            middle = x + lean * (yy - top) - 1.2 * u * u
            for xx in range(w):
                d = xx + .5 - middle
                if abs(d) <= half:
                    g[yy][xx] = "W" if d < 0.3 else "0"
    return g


def clamp01(v):
    return max(0.0, min(1.0, v))


def teeth():
    """Ginger's open mouth from the front: the lip, fangs catching the light, the tongue."""
    w, h = 54, 32
    g = [[fur(x, y, w, h) for x in range(w)] for y in range(h)]
    cx, cy, rx, ry = 27, 18.5, 18.5, 10.5
    for y in range(h):
        for x in range(w):
            e = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2
            lip = y + .5 < cy - ry * 0.35
            if e <= 1 and not lip:
                g[y][x] = "P" if y + .5 > cy + ry * 0.45 else "~"
            elif e <= 1.22 and not lip:
                g[y][x] = "X"
            elif ((x + .5 - cx) / 15) ** 2 + ((y + .5 - (cy - ry * 0.6)) / 6.5) ** 2 <= 1:
                g[y][x] = "X" if y + .5 > cy - ry * 0.35 - 1.2 else "C" if x > cx - 9 else "c"
    # The nose, above the lip.
    for y in range(0, 5):
        for x in range(cx - 5 + y, cx + 5 - y):
            g[y][x] = "P" if y < 3 else "p"
    # Two long fangs down from the lip, two short ones up from below, small teeth between.
    top = int(cy - ry * 0.35)

    def fang(fx, y0, length, down, half0):
        for i in range(length):
            half = half0 * (1 - i / length) + 0.35
            y = y0 + i if down else y0 - i
            for x in range(w):
                d = x + .5 - (fx + (0.04 * i * i if fx < cx else -0.04 * i * i))
                if abs(d) <= half and 0 <= y < h:
                    g[y][x] = "<" if d < 0.5 else ">"

    fang(17.5, top, 12, True, 2.8)
    fang(36.5, top, 12, True, 2.8)
    fang(21.5, int(cy + ry * 0.62), 6, False, 2.0)
    fang(32.5, int(cy + ry * 0.62), 6, False, 2.0)
    for fx in (23.5, 26.5, 29.5):
        fang(fx, top, 3, True, 1.0)
    return g


def signal():
    """His masked head as one dark shape, tall ears and all, for the cat signal."""
    g = catman_sit()
    head = [row[:] for row in g[: PAD_Y + 20]]
    return [["5" if ch != "." else "." for ch in row] for row in head]


def sprites():
    out = {}
    for frame in range(4):
        spec = prowl_spec(frame)
        g = ginger_side(spec)
        out[f"catman-ginger-prowl-{frame}"] = g
        out[f"catman-ginger-prowl-{frame}-glow"] = glow(g)
    for name, eyes, grin in (
        ("freeze", (WIDE_NEAR, WIDE_FAR), None),
        ("freeze-away", (AWAY_NEAR, AWAY_FAR), None),
        ("freeze-back", (NARROW_NEAR, NARROW_FAR), None),
        ("grin-1", (NARROW_NEAR, NARROW_FAR), 1),
        ("grin-2", (NARROW_NEAR, NARROW_FAR), 2),
        ("grin-3", (NARROW_NEAR, NARROW_FAR), 3),
    ):
        g = ginger_side(prowl_spec(0, eyes=eyes, raised=True), grin=grin)
        out[f"catman-ginger-{name}"] = g
        out[f"catman-ginger-{name}-glow"] = glow(g)
    out["catman-ginger-squashed"] = ginger_squashed()
    rear = coats.eye_colours(sitting.swat("right", 1, "ginger"), "ginger")
    out["catman-ginger-rear"] = rear
    out["catman-ginger-rear-glow"] = glow(rear)
    out["catman-calico-twitch"] = calico_twitch()

    out["catman-sit"] = catman_sit()
    out["catman-back"] = catman_back()
    out["catman-back-yawn"] = catman_back(yawn=True)
    out["catman-freeze"] = catman_side(WALK_FREEZE)
    out["catman-tackle"] = catman_tackle()
    for name in ("catman-sit", "catman-back", "catman-back-yawn", "catman-freeze", "catman-tackle"):
        out[f"{name}-eyes"] = eyes_only(out[name])
    for frame in range(4):
        phase = frame * math.pi / 2
        out[f"catman-cape-front-{frame}"] = front_cape(phase)
        out[f"catman-cape-side-{frame}"] = side_cape(phase)
        out[f"catman-cape-fly-{frame}"] = side_cape(phase, flying=True)
        out[f"catman-cape-back-{frame}"] = back_cape(phase)
        out[f"catman-fight-{frame}"] = fight(frame)
    out["catman-eye-open"] = ginger_eye()
    out["catman-eye-half"] = ginger_eye(0.45)
    out["catman-eye-shut"] = ginger_eye(0)
    out["catman-eye-narrow"] = ginger_eye(0.55, pupil=1.0)
    out["catman-eye-wide"] = ginger_eye(1.0, pupil=-9)
    out["catman-eyes-narrow"] = ginger_eyes(0.5, 1.2)
    out["catman-eyes-wide"] = ginger_eyes(1.0, -6.5)
    for name in ("open", "half", "narrow", "wide"):
        out[f"catman-eye-{name}-glow"] = glow(out[f"catman-eye-{name}"])
    for name in ("narrow", "wide"):
        out[f"catman-eyes-{name}-glow"] = glow(out[f"catman-eyes-{name}"])
    out["catman-eye-calico"] = calico_eye()
    out["catman-signal"] = signal()
    out["catman-teeth"] = teeth()
    for claws in range(5):
        out[f"catman-claws-{claws}"] = paw(claws)
    for half in (0.5, 1.5, 2.5, 3.5):
        out[f"catman-claws-{half}"] = paw(half)
    return out


LIT_SPRITES = ("catman-sit", "catman-back", "catman-freeze")


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = {}
    for name, g in sprites().items():
        drawn[name] = to_rgba(g, CLOSE)
        if name in LIT_SPRITES:
            drawn[f"{name}-lit"] = to_rgba(g, LIT)
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        preview(list(drawn.values()), Path(sys.argv[2]))


def preview(frames, path, scale=6, columns=8):
    """Every sprite on a grey ground, in rows."""
    cell_w = max(len(f[0]) for f in frames) + 2
    cell_h = max(len(f) for f in frames) + 2
    rows = (len(frames) + columns - 1) // columns
    back = (96, 100, 116, 255)
    image = [[back] * (cell_w * columns * scale) for _ in range(cell_h * rows * scale)]
    for i, frame in enumerate(frames):
        left = (i % columns) * cell_w * scale
        top = (i // columns) * cell_h * scale
        for y in range(len(frame) * scale):
            for x in range(len(frame[0]) * scale):
                px = frame[y // scale][x // scale]
                if px[3]:
                    image[top + y][left + x] = px
    path.write_bytes(png_bytes(image))


if __name__ == "__main__":
    main()
