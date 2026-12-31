#!/usr/bin/env python3
"""Draws what the broccoli video needs that the app does not have: the broccoli on its plate, the bag of cheese puffs, a
puff, Benjie eating them and diving into the bag, and Hazel's cushion, and
Hazel with 1 eye open.

    python3 tools/video/stages/broccoli.py <out-dir>
"""
import math
import sys
from pathlib import Path

VIDEO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(VIDEO.parent / "art"))
sys.path.insert(0, str(VIDEO / "faces"))

from cat import benjie_side, hazel  # noqa: E402
from cat.benjie import EYES, HAPPY, SCARED, SHUT, WIDE, face, framed  # noqa: E402
from cat.palette import COLOURS  # noqa: E402
from faces import FACES  # noqa: E402
from pixels import blank, grid, png_bytes, stamp, to_rgba  # noqa: E402

PALETTE = COLOURS | {
    "0": (24, 58, 38, 255),  # broccoli outline
    "3": (46, 112, 58, 255),  # broccoli shadow
    "6": (74, 156, 70, 255),  # broccoli
    "7": (128, 202, 92, 255),  # broccoli in the light
    "8": (186, 220, 132, 255),  # stalk
    "9": (142, 184, 96, 255),  # stalk shadow
    "+": (255, 214, 64, 255),  # cheese puff
    "=": (240, 160, 30, 255),  # cheese puff shadow
    "(": (206, 40, 70, 255),  # bag
    ")": (150, 24, 58, 255),  # bag shadow
    "/": (244, 92, 104, 255),  # bag in the light
    "%": (222, 224, 236, 255),  # foil and plate shadow
    "&": (90, 14, 40, 255),  # inside the bag
    "[": (92, 122, 214, 255),  # cushion
    "]": (62, 82, 164, 255),  # cushion shadow
    "|": (138, 166, 240, 255),  # cushion in the light
}

PUFF = grid("""
..XXXX..
.X++++X.
X+W++++X
X+++++=X
X+++++=X
X=+++==X
.X====X.
..XXXX..
""")

# Mouths, each with the nose where his and hers go.
PUFF_IN_MOUTH = grid("""
...PP...
..XXXX..
.X++++X.
.X+++=X.
..X==X..
...XX...
""")
OPEN_WIDE = grid("""
...PP...
.mmmmmm.
.mmmmmm.
.mmPPmm.
..mPPm..
...mm...
""")
CHEW = grid("""
...PP...
........
..5555..
.+....=.
""")
CHEW_OPEN = grid("""
...PP...
..mmmm..
..m++m..
...55...
.+....+.
""")
GREENS = grid("""
...PP...
.7....6.
..5555..
.6..7.6.
""")
GLUM = grid("""
...PP...
........
..5555..
""")
FULL = grid("""
...PP...
........
...55...
.+..=.+.
""")


def rotated_down(g):
    """A side-on drawing turned to face the ground."""
    left, bottom = min(x for x, _ in g), max(y for _, y in g)
    return {(bottom - y, x - left): ch for (x, y), ch in g.items()}


def trimmed(g):
    """A drawing as a grid with nothing round it."""
    xs, ys = [x for x, _ in g], [y for _, y in g]
    out = blank(max(xs) - min(xs) + 1, max(ys) - min(ys) + 1)
    for (x, y), ch in g.items():
        out[y - min(ys)][x - min(xs)] = ch
    return out


def diving(i):
    """His back half, head first down the bag, with his back legs and tail in the air: the back of his gallop."""
    stride = benjie_side.GALLOP[0]
    if i:
        stride = ((-5, 20.5), (-8, 25.5), *stride[2:-1], 3)
    half = {(x, y): ch for (x, y), ch in benjie_side.gallop(stride).items() if x <= 14}
    # The cut leaves a bit of his front leg behind. Keep only what joins his body.
    joined, edge = set(), [next(at for at in half if at[0] == 14)]
    while edge:
        x, y = edge.pop()
        if (x, y) in half and (x, y) not in joined:
            joined.add((x, y))
            edge += [(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]
    return trimmed(rotated_down({at: half[at] for at in joined}))


def leaping():
    """Side on in the air, facing left, for his jump into the bag."""
    g = trimmed(benjie_side.gallop(benjie_side.LEAP))
    return [row[::-1] for row in g]


def shadow(g):
    """The shape of a drawing with no holes, at twice the detail, so it can be drawn huge without huge pixels."""
    shape = []
    for y, row in enumerate(g):
        on = [x for x, ch in enumerate(row) if ch != "."]
        # Between her ears is sky, not a hole.
        ears = y < hazel.EYES_AT[1]
        shape.append([row[x] != "." if ears else bool(on) and on[0] <= x <= on[-1] for x in range(len(row))])
    for _ in range(2):
        h, w = len(shape), len(shape[0])
        at = lambda x, y: 0 <= x < w and 0 <= y < h and shape[y][x]
        big = [[False] * (2 * w) for _ in range(2 * h)]
        for y in range(h):
            for x in range(w):
                up, down, left, right = at(x, y - 1), at(x, y + 1), at(x - 1, y), at(x + 1, y)
                corners = [shape[y][x]] * 4
                if up != down and left != right:
                    corners = [left if left == up else corners[0], right if up == right else corners[1],
                               left if left == down else corners[2], right if down == right else corners[3]]
                for i, on in enumerate(corners):
                    big[2 * y + i // 2][2 * x + i % 2] = on
        shape = big
    return [["X" if on else "." for on in row] for row in shape]


def licking(out):
    """Side on, with his tongue out as far as it goes."""
    g = dict(benjie_side.STANDING)
    if out:
        g |= benjie_side.read(["PPPP.", ".pPPP"], 31, 15)
        for x, y in ((31, 14), (32, 14), (33, 14), (34, 14), (35, 15), (32, 17), (33, 17), (34, 17), (35, 17), (36, 16)):
            g.setdefault((x, y), "X")
    return framed({(x, y - 1): ch for (x, y), ch in g.items()}, "walk")


def broccoli():
    """A piece of broccoli as big as he is, on a plate."""
    w, h = 32, 29
    out = blank(w, h)
    part = {}
    for y in range(h):  # the stalk, and 2 branches
        for x in range(w):
            cx, cy = x + .5, y + .5
            stalk = 13 <= cy <= 25.5 and abs(cx - 16) <= 3.4 + max(0, 17 - cy) * .55
            if stalk:
                part[(x, y)] = "9" if cx > 17.5 or cy < 16 else "8"
    bumps = [(7, 12, 5), (25, 12, 5), (11, 7.4, 5.2), (21, 7.2, 5.2), (16, 5.8, 5), (16, 11.4, 5.4), (10.6, 13.4, 4),
             (21.6, 13.4, 4)]
    for cx, cy, r in bumps:
        for y in range(h):
            for x in range(w):
                dx, dy = x + .5 - cx, y + .5 - cy
                d = math.hypot(dx, dy)
                if d <= r:
                    light = (-dx - dy * 1.3) / r
                    ch = "7" if light > .75 else "3" if light < -.75 or d > r - .7 and light < .1 else "6"
                    if (x * 7 + y * 5) % 11 == 0:  # the bobbles
                        ch = {"7": "6", "6": "7", "3": "6"}[ch]
                    part[(x, y)] = ch
    for (x, y), ch in part.items():
        out[y][x] = ch
    for x, y in list(part):
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if (nx, ny) not in part and 0 <= nx < w and 0 <= ny < h:
                out[ny][nx] = "0"
    plate = grid("""
XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
XWWWWWWWWWWWWWWWWWWWWWWWWWWWWW%X
.XX%%%%%%%%%%%%%%%%%%%%%%%%%%XX.
...XXXXXXXXXXXXXXXXXXXXXXXXXX...
""")
    return stamp(out, plate, 0, h - 4)


def cushion():
    """Hazel's cushion, with a dent where she lies."""
    return grid("""
..XXXX............................XXXX..
.X|||[XXXX....................XXXX[[[]X.
X||[[[[[[[XXXXXXXXXXXXXXXXXXXX[[[[[[[]XX
X|[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[]XX
.X]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]X.
..XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX..
""")


LETTERS = {
    "P": ["####", "#..#", "####", "#...", "#..."], "U": ["#..#", "#..#", "#..#", "#..#", "####"],
    "F": ["####", "#...", "###.", "#...", "#..."], "S": ["####", "#...", "####", "...#", "####"],
}


def bag():
    """A bag of cheese puffs, bigger than he is, open at the top."""
    w, h = 32, 42
    out = blank(w, h)
    for y in range(4, h):
        bulge = 1.6 * math.sin(math.pi * (y - 4) / (h - 5))
        left, right = round(2.4 - bulge), round(29.6 + bulge)
        for x in range(left, right + 1):
            edge = x in (left, right) or y == h - 1
            ch = "/" if x - left in (2, 3) and y < h - 6 else ")" if right - x < 4 or y > h - 5 else "("
            out[y][x] = "X" if edge else ch
    for y in range(4):  # the torn, zigzag top with the foil showing
        for x in range(3, 30):
            tooth = abs((x - 3) % 6 - 3)
            if y > tooth:
                out[y][x] = "%"
            elif y == tooth:
                out[y][x] = "X"
    for x in range(3, 30):
        out[4][x] = "&"
        out[5][x] = "%"
    x = 5
    for letter in "PUFFS":
        for y, row in enumerate(LETTERS[letter]):
            for i, ch in enumerate(row):
                if ch == "#":
                    out[10 + y][x + i] = "W"
                    if out[11 + y][x + i + 1] in "()/":
                        out[11 + y][x + i + 1] = "&"
        x += 5
    for cx, cy, r in ((11.5, 29.5, 5), (21, 31, 4.6), (16.5, 24, 4.8)):  # the picture: 3 puffs
        for y in range(h):
            for x in range(w):
                d = math.hypot(x + .5 - cx, y + .5 - cy)
                if d <= r + 1:
                    light = (x + .5 - cx) + (y + .5 - cy)
                    out[y][x] = "X" if d > r else "=" if light > r * .7 else "W" if light < -r * 1.1 else "+"
    return out


def one_eye_open(open_wide):
    """Hazel asleep, with the eye nearer the middle open."""
    g = hazel.asleep(0)
    for y in range(24, 28):
        for x in range(13, 19):
            g[y][x] = "C"
    eye = hazel.rows("XXXXX. XWkkX. XkkWX. .I2I..") if open_wide else hazel.rows("XXXXX. XkkkX. .I2I..")
    return stamp(g, eye, 13, 24 if open_wide else 25)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    right, up = EYES[(1, 0)], EYES[(0, -1)]
    dinner = broccoli()
    drawings = {
        "floret": dinner[:-4], "dish": dinner[-4:], "cushion": cushion(),
        "greens": framed(face(mouth=GREENS, ears="half")),
        "plate": dinner, "bag": bag(), "puff": PUFF,
        "lick-0": licking(False), "lick-1": licking(True),
        "leap": leaping(), "dive-0": diving(0), "dive-1": diving(1),
        "beside": framed(face(right, mouth=GLUM, ears="half")),
        "aside": framed(face(right, mouth=FULL)),
        "hold": framed(face(WIDE, mouth=PUFF_IN_MOUTH)),
        "open": framed(face(WIDE, mouth=OPEN_WIDE, jaw=2, ears="perked")),
        "crunch": framed(face(HAPPY, mouth=CHEW, ears="half", drop=1)),
        "chew-0": framed(face(HAPPY, mouth=CHEW)),
        "chew-1": framed(face(HAPPY, mouth=CHEW_OPEN, jaw=1)),
        "caught": framed(face(SCARED, mouth=PUFF_IN_MOUTH, ears="back", tail="half")),
        "caught-aside": framed(face(right, mouth=PUFF_IN_MOUTH, ears="back", tail="half")),
        "looking-up": framed(face(up, mouth=GREENS, drop=-1)),
        "startled": FACES["startled-stretch"], "startled-land": FACES["startled-land"],
        "shake-left": FACES["shake-left"], "shake-right": FACES["shake-right"], "yuck": FACES["sneeze-choo"],
        "hazel-eye-half": hazel.framed(one_eye_open(False), hazel.ASLEEP_X),
        "hazel-eye-open": hazel.framed(one_eye_open(True), hazel.ASLEEP_X),
    }
    for name, g in {
        "hazel-glance": hazel.front(hazel.GLANCING, hazel.FLAT),
        "hazel-blink": hazel.front(hazel.SHUT, hazel.FLAT),
        "hazel-reach": hazel.front(hazel.GLANCING, hazel.FLAT, lean=1, drop=-1, paw=[(8.6, 19), (5.4, 13)]),
    }.items():
        drawings[name] = hazel.framed(g, hazel.FACING_X)
    # Only her eyes, to shine in her shadow.
    glance = drawings["hazel-glance"]
    (left, top), (wide, tall) = hazel.EYES_AT, hazel.EYES_SIZE
    eyes = blank(len(glance[0]), len(glance))
    for y in range(top, top + tall):
        for x in range(left, left + wide):
            if glance[y][x] in "WkIi2":
                eyes[y][x] = glance[y][x]
    drawings["hazel-eyes"] = eyes
    drawings["hazel-shadow"] = shadow(glance)
    for name, g in drawings.items():
        (out / f"broccoli-{name}.png").write_bytes(png_bytes(to_rgba(g, PALETTE)))


if __name__ == "__main__":
    main()
