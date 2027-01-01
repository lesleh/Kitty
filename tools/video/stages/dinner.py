#!/usr/bin/env python3
"""Draws Benjie, the dinner and everything in his way for the Dinner video.

    python3 tools/video/stages/dinner.py <out-dir>

Each sprite is dinner-<name>.png on the same canvas: WIDTH by HEIGHT, with x = 0 at LEFT and the ground under row GROUND.
He is made only from the parts in tools/art/cat, so he looks as he does in the app.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from cat import benjie as B, benjie_side as S  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from pixels import write_png  # noqa: E402

WIDTH, HEIGHT, LEFT, GROUND = 110, 80, 25, 60

COLOURS = dict(COLOURS) | {
    "O": (232, 145, 52, 255), "M": (180, 95, 40, 255), "*": (253, 216, 115, 255),  # the drumstick
    "!": (255, 255, 255, 255), "@": (206, 208, 222, 255),  # the plate and the window
    "w": (120, 200, 255, 255), "W": (225, 245, 255, 255),  # sweat
    "1r": (255, 95, 87, 255), "1y": (254, 188, 46, 255), "1g": (40, 200, 64, 255),  # a window's buttons
    "b0": (255, 70, 70, 255), "b1": (255, 160, 40, 255), "b2": (255, 225, 60, 255), "b3": (70, 205, 90, 255),
    "b4": (60, 150, 255, 255), "b5": (175, 90, 230, 255),  # the beach ball
}

# One golden drumstick, the whole dinner.
DRUMSTICK = S.read("""
..................XXX.....
.................XCCCX....
................XCCCCXXXX.
................XCCCCXCCCX
................XCCCCCCCCX
.................XCCCCCccX
.................XCCCccccX
................XCCCccccX.
...............XCCCccXXX..
............XXXXCCCcX.....
.........XXXOOOOXCccX.....
.......XXOOOOOOOOXcX......
.....XXOOOOOOOOOOOXX......
....XOO****OOOOOOOMX......
...XOO****OOOOOOOOMX......
...XO*****OOOOOOOOMMX.....
..XO****OOOOOOOOOOMMX.....
..XO***OOOOOOOOOOMMMX.....
.XOO***OOOOOOOOOOMMX......
.XOO**OOOOOOOOOOMMMX......
XOOOOOOOOOOOOOOOMMMX......
XOOOOOOOOOOOOOOMMMMX......
XOOOOOOOOOOOOMMMMMX.......
XOOOOOOOOOOOMMMMMMX.......
.XOOOOOOOOOOMMMMMMX.......
.XOOOOOOMMMMMMMMMX........
.XMOOOOOMMMMMMMMMX........
..XMMMMMMMMMMMMMX.........
...XMMMMMMMMMMMX..........
....XXMMMMMMXXX...........
......XXXXXX..............
""")

DROP = S.read("""
...X...
..XwX..
..XwX..
.XwwwX.
XwWwwwX
XwWwwwX
XwwwwwX
.XwwwX.
..XXX..
""")
BONE = S.read("""
.XXX..........XXX.
XCCCX........XCCCX
XCCCCXXXXXXXXCCCCX
.XCCCCCCCCCCCCCCX.
XCCCCXXXXXXXXCCCcX
XcccX........XcccX
.XXX..........XXX.
""")
FROWN = B.grid("""
...PP...
..5555..
.5....5.
""")


def save(name, g, down=0):
    """Writes a drawing whose ground is under row -1 once it is moved down."""
    rows = [[(0, 0, 0, 0)] * WIDTH for _ in range(HEIGHT)]
    for (x, y), ch in g.items():
        x, y = x + LEFT, y + GROUND + down
        if 0 <= x < WIDTH and 0 <= y < HEIGHT:
            rows[y][x] = COLOURS[ch]
    write_png(out / f"dinner-{name}.png", rows)


def plate():
    """Side on, 36 wide."""
    g = {}
    for y, (inset, ch) in enumerate(((0, "X"), (0, "!"), (2, "!"), (5, "@"), (9, "X"))):
        for x in range(inset, 36 - inset):
            g[(x, y - 5)] = "X" if x in (inset, 35 - inset) else ch
    return g


def reaching():
    """Standing at the plate with a paw out, looking like he always does."""
    hunting, S.HUNTING_HEAD = S.HUNTING_HEAD, S.HEAD
    try:
        return S.gallop(((-1, 25.3), (2, 25.3), (10, 19), (1, 25.3), 0, 0, 0, 0, 0, 0))
    finally:
        S.HUNTING_HEAD = hunting


def slamming_paw():
    """1 front leg, huge, straight down from above the frame."""
    g = {}
    S.limb(g, [(12, -40), (12, -18), (13, -6)], radii=(6, 5.6, 6.2), white=13, join=0)
    # outlined_shape stops 40 pixels up, so the rest of the leg is its own fur carried on.
    for (x, y), ch in list(g.items()):
        if y == -30:
            g |= {(x, up): ch for up in range(-60, -30)}
    for x in (10, 15):
        for y in (-4, -3, -2):
            g[(x, y)] = "c"
    return {(x, y): ch for (x, y), ch in g.items() if y < 0}


def hanging(reach=False, caught=False):
    """Flat out on a wire, as in the heist films. reach puts a paw down for it, and caught turns his head to us."""
    hunting = S.HUNTING_HEAD
    if caught:
        S.HUNTING_HEAD = {}
    try:
        g = S.gallop(((-9, 22.4), (-7, 23.6), (1, 31) if reach else (9, 21.8), (8, 23), -2, -.4, 4, 0, 0, 0))
    finally:
        S.HUNTING_HEAD = hunting
    for (x, y), ch in list(g.items()):
        if x in (12, 13) and y < 23 and ch != "X":
            g[(x, y)] = "X"  # his harness
    if caught:
        g |= {(x + 12, y - 1): ch for (x, y), ch in B.face(B.WIDE, mouth=B.DASH, ears="half").items()
              if y < 18 and x < 24 and (x, y) not in B.BODY}
    return g


def catching_paw():
    """A front leg shot in from the left, paw up."""
    g = {}
    S.limb(g, [(-40, 2), (-12, 1), (6, 0)], radii=(5.5, 5, 5.6), white=13, join=0)
    return g


def shooing(reach):
    """Eyes shut, still smiling, and 1 front paw out to see something off."""
    g = B.without_paw(B.face(B.HAPPY, tail="down"), "right")
    S.limb(g, [(14, 22.5), (14 + reach / 2, 21), (14 + reach, 17.5)])
    return g


def window():
    """A Mac window as a slab: title bar, 3 buttons and nothing in it."""
    g = {}
    for x in range(-20, 50):
        for y in range(-52, 0):
            edge = x in (-20, 49) or y in (-52, -1)
            g[(x, y)] = "X" if edge or y == -42 else "@" if y < -42 else "!"
    for x0, ch in ((-16, "1r"), (-8, "1y"), (0, "1g")):
        for x in range(5):
            for y in range(5):
                if not (x in (0, 4) and y in (0, 4)):
                    g[(x0 + x, y - 49)] = ch
    return g


def beach_ball(turn):
    """The Mac's wait cursor, a boulder now. 60 across, on the ground, with its middle at column 5."""
    g = {}
    for x in range(-25, 35):
        for y in range(-60, 0):
            dx, dy = x + .5 - 5, y + .5 + 30
            r = math.hypot(dx, dy)
            if r < 30:
                a = (math.atan2(dy, dx) - turn + r * .018) % (2 * math.pi)
                g[(x, y)] = "X" if r > 28.6 else f"b{int(a / (math.pi / 3)) % 6}"
    return g


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for i in range(S.STEPS):
    save(f"walk-{i}", S.walk(i), -28)
save("stand", S.STANDING, -28)
save("reach", reaching(), -28)
for i, stride in enumerate(S.GALLOP):
    save(f"run-{i}", S.gallop(stride), -28)
save("leap", S.gallop(S.LEAP), -28)
save("slide", S.crouch(1), -28)
save("sit", B.face(), -30)
save("sit-lidded", B.face(B.LIDDED, mouth=B.DASH), -30)
save("sit-hunting", B.face(B.HUNTING, mouth=B.DASH, ears="back"), -30)
save("sit-sad", B.face(B.HUNTING, mouth=FROWN, ears="half"), -30)
save("sit-sad-0", B.face(B.HUNTING, mouth=B.DASH), -30)
save("sit-sad-2", B.face(B.HUNTING, mouth=FROWN, ears="half", drop=2), -30)
save("sit-looking", B.face(B.EYES[(1, 1)], ears="perked"), -30)
save("sit-happy", B.laughing(), -30)
save("sit-content", B.face(B.HAPPY), -30)
# For the close-up, without the tip of his tail, which would be a stray block at the edge of the frame.
for i, sad in enumerate((dict(mouth=B.DASH), dict(mouth=FROWN, ears="half"), dict(mouth=FROWN, ears="half", drop=2))):
    save(f"close-{i}", {(x, y): ch for (x, y), ch in B.face(B.HUNTING, **sad).items() if x < 24 or y > 23}, -30)
save("shoo-0", shooing(10), -30)
save("shoo-1", shooing(17), -30)
save("hang", hanging(), -28)
save("hang-reach", hanging(reach=True), -28)
save("hang-caught", hanging(reach=True, caught=True), -28)
save("catch", catching_paw(), -6)
save("drop", DROP, -9)
save("bone", BONE, -7)
save("paw", slamming_paw())
save("drumstick", DRUMSTICK, -31)
save("plate", plate())
save("window", window())
for i in range(24):
    save(f"ball-{i}", beach_ball(i * math.pi / 12))
