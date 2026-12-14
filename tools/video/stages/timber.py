#!/usr/bin/env python3
"""Draws the sprites for the timber video: a Christmas tree tall enough for a cat to climb, its baubles and star, a
Santa hat for ginger and reindeer antlers for the calico.

    python3 tools/video/stages/timber.py <out-dir> [preview.png]

Writes the sprites to out-dir. They are only for the video, so they stay out of the app's asset catalog. With a
second path, it also writes every sprite side by side, scaled up, for checking by eye.

The light comes from the upper left, as on the cats.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "art"))

from pixels import png_bytes, sheet  # noqa: E402

CLEAR = (0, 0, 0, 0)
PLUM = (59, 31, 43, 255)
"""The cats' outline colour, for the shadowed side of every outline."""

# Each ramp runs from shadow to highlight. The shadows lean blue and the highlights yellow, so the shading reads as
# light rather than as darker paint.
NEEDLES = [(20, 52, 50), (28, 76, 60), (38, 104, 68), (54, 134, 74), (88, 168, 82), (146, 202, 100)]
NEEDLE_RIM = (22, 64, 48, 255)
SNOW = [(178, 200, 228), (222, 236, 250), (250, 252, 255)]
BARK = [(64, 38, 34), (98, 60, 44), (134, 88, 58)]
POT = [(96, 24, 34), (148, 36, 42), (196, 58, 54), (232, 104, 84)]
GOLD = [(150, 98, 30), (220, 166, 50), (255, 226, 130)]
RED = [(92, 20, 34), (142, 30, 42), (190, 44, 50), (226, 78, 70), (248, 132, 110)]
FUR = [(160, 162, 186), (206, 208, 222), (236, 238, 246), (255, 255, 255)]
ANTLER = [(112, 72, 48), (164, 114, 72), (210, 158, 100), (238, 200, 144)]


def opaque(colour):
    return (*colour[:3], 255)


def pick(ramp, light):
    """The ramp colour for a light level from 0 to 1."""
    return opaque(ramp[max(0, min(len(ramp) - 1, int(light * len(ramp))))])


def noise(x, y, seed=0):
    """A repeatable number from 0 to 1 for a pixel."""
    n = (x * 374_761_393 + y * 668_265_263 + seed * 1_442_695_041) & 0xFFFF_FFFF
    n = ((n ^ (n >> 13)) * 1_274_126_177) & 0xFFFF_FFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF


def blank(width, height, fill=None):
    return [[fill] * width for _ in range(height)]


# MARK: - The tree

# 64 pixels wide and 80 tall: 5 tiers of drooping branches, a trunk and a pot. timber.swift places the baubles, the
# lights and ginger's perches by these numbers, so change them together.
WIDTH = 64
HEIGHT = 80
MIDDLE = 32
# Each tier's top row, the row its skirt hangs from, and its half-width at each.
TIERS = [(1, 14, 1, 10), (10, 27, 3, 16), (22, 40, 5, 22), (35, 53, 7, 27), (48, 64, 9, 31)]
TRUNK_TOP = 64
POT_TOP = 70


def tier_half(tier, row):
    """How far the tier reaches either side of the middle on a row, with its branch tips sticking out."""
    top, bottom, top_half, bottom_half = TIERS[tier]
    u = max(0.0, min(1.0, (row - top) / (bottom - top)))
    # Each tier stays narrow under the skirt above it, then flares, so the tiers step out.
    tips = (0, 0, 0, 1, 1)[(row + tier * 2) % 5] if u > 0.4 else 0
    return int(top_half + (bottom_half - top_half) * u**1.35) + tips


def skirt_depth(tier, dx):
    """How many rows the tier's skirt hangs below its bottom row at `dx`: a scallop of branch tips every 6 pixels,
    deepest at the tier's ends, where the branches droop most."""
    bottom_half = TIERS[tier][3]
    scallop = (0, 1, 2, 2, 2, 1)[(dx + bottom_half + tier) % 6]
    droop = 1 if abs(dx) > bottom_half - 4 else 0
    return scallop + droop


def tier_of():
    """Which tier owns each pixel, the upper tier where two overlap, or None."""
    owner = blank(WIDTH, HEIGHT)
    for tier in reversed(range(len(TIERS))):
        top, bottom, _, bottom_half = TIERS[tier]
        for row in range(top, bottom + 4):
            for dx in range(-31, 32):
                x = MIDDLE + dx
                inside = (
                    abs(dx) <= tier_half(tier, row)
                    if row <= bottom
                    else abs(dx) <= bottom_half and row - bottom <= skirt_depth(tier, dx)
                )
                if inside and 0 <= x < WIDTH:
                    owner[row][x] = tier
    owner[0][MIDDLE] = 0
    return owner


def tree():
    owner = tier_of()
    px = blank(WIDTH, HEIGHT, CLEAR)
    for row in range(HEIGHT):
        for x in range(WIDTH):
            tier = owner[row][x]
            if tier is None:
                continue
            dx = x - MIDDLE
            half = max(1, tier_half(tier, min(row, TIERS[tier][1])))
            side = dx / half
            light = 0.66 - 0.36 * side
            # The tier above throws a shadow on the top of this one.
            for gap in (1, 2, 3):
                above = owner[row - gap][x] if row - gap >= 0 else None
                if above is not None and above < tier:
                    light -= 0.42 * (4 - gap) / 3
                    break
            if row > TIERS[tier][1]:
                light -= 0.12
            # Needles: short strokes that point out and down from the middle, lighter in clumps.
            stroke = (x + row * (1 if dx < 0 else -1)) % 3 == 0
            if stroke and noise(x // 4, row // 3, tier) > 0.45:
                light += 0.2
            light += (noise(x, row, 3) - 0.5) * 0.16
            px[row][x] = pick(NEEDLES, light)
    # A dark line under each skirt where it hangs over the tier below, and the outline round the outside.
    for row in range(HEIGHT):
        for x in range(WIDTH):
            tier = owner[row][x]
            if tier is None:
                continue
            below = owner[row + 1][x] if row + 1 < HEIGHT else None
            if below is not None and below > tier:
                px[row][x] = opaque(NEEDLES[0])
            empty = [
                (dx, dy)
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1))
                if not (0 <= x + dx < WIDTH and 0 <= row + dy < HEIGHT) or owner[row + dy][x + dx] is None
            ]
            if empty:
                lit = all(dy < 0 or dx < 0 for dx, dy in empty)
                px[row][x] = NEEDLE_RIM if lit else PLUM
    # Snow lying on each ledge where a tier steps out from under the one above, on the lit side, and on the tip.
    def faces_up(x, row):
        return 0 <= x < WIDTH and owner[row][x] is not None and (row == 0 or owner[row - 1][x] is None)

    for row in range(1, HEIGHT):
        for x in range(WIDTH):
            ledge = faces_up(x, row) and faces_up(x - 1, row) + faces_up(x + 1, row) >= 1
            if not ledge or x - MIDDLE > 4:
                continue
            px[row][x] = opaque(SNOW[2] if x - MIDDLE < -2 else SNOW[1])
            if owner[row + 1][x] is not None and noise(x, row, 6) > 0.45:
                px[row + 1][x] = opaque(SNOW[0])
            px[row - 1][x] = NEEDLE_RIM
    # The trunk, under the bottom skirt.
    for row in range(TRUNK_TOP, POT_TOP):
        for dx in range(-3, 4):
            if px[row][MIDDLE + dx] != CLEAR:
                continue
            edge = abs(dx) == 3
            px[row][MIDDLE + dx] = PLUM if edge else opaque(BARK[2 if dx < -1 else 1 if dx < 2 else 0])
    # The pot: a rim, a body that narrows, and a gold band.
    for row in range(POT_TOP, HEIGHT):
        half = 10 if row < POT_TOP + 3 else 9 - (row - POT_TOP - 3) // 3
        for dx in range(-half, half + 1):
            x = MIDDLE + dx
            if abs(dx) == half or row in (POT_TOP, HEIGHT - 1) or row == POT_TOP + 3 and abs(dx) <= 9:
                px[row][x] = PLUM
                continue
            light = 0.82 - 0.6 * (dx + half) / (2 * half)
            ramp = GOLD if row in (POT_TOP + 5, POT_TOP + 6) else POT
            px[row][x] = pick(ramp, light + (0.3 if row == POT_TOP + 1 else 0))
    return px


# MARK: - The hat and the antlers


def shaded(art, ramps, shade):
    """Pixels for a map of region letters. `ramps` gives each letter its colours, and `shade(letter, x, y, filled)`
    the light from 0 to 1 at a pixel. Pads by one pixel and outlines the whole shape: plum where the light does not
    reach, the region's darkest colour where it does."""
    rows = [r for r in art.strip("\n").split("\n")]
    widths = {len(r) for r in rows}
    assert len(widths) == 1, f"the rows differ in width: {widths}"
    h, w = len(rows), len(rows[0])

    def filled(x, y):
        return 0 <= x < w and 0 <= y < h and rows[y][x] != "."

    px = blank(w + 2, h + 2, CLEAR)
    for y in range(h):
        for x in range(w):
            letter = rows[y][x]
            if letter != ".":
                px[y + 1][x + 1] = pick(ramps[letter], shade(letter, x, y, filled))
    for y in range(-1, h + 1):
        for x in range(-1, w + 1):
            if filled(x, y):
                continue
            near = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if filled(x + dx, y + dy)]
            if near:
                # A ring pixel lit from the upper left, where the shape lies below or right of it.
                lit = all(dx >= 0 and dy >= 0 for dx, dy in near)
                letter = rows[y + near[0][1]][x + near[0][0]]
                px[y + 1][x + 1] = opaque(ramps[letter][0]) if lit else PLUM
    return px


# The cone rises, curls over to the right and hangs its bobble beside it, with a gap under the curl. Counted with the
# outline, the brim's middle is column 9 and its middle row 12, which sit across the top of the cat's head.
HAT = """
..........cccc........
........cccccccc......
.......cccccccccc.....
......ccccccc..cccc...
......cccccc.....ccc..
.....cccccc......ccc..
.....ccccccc.....pppp.
....ccccccccc...pppppp
...cccccccccc...pppppp
...ccccccccccc...pppp.
bbbbbbbbbbbbbbbb......
bbbbbbbbbbbbbbbbb.....
.bbbbbbbbbbbbbbbb.....
"""


def hat_shade(letter, x, y, filled):
    if letter == "c":
        light = 1.0 - 0.055 * x + 0.01 * y
        # The curl is lit on top and in shadow underneath.
        if x >= 12 and not filled(x, y + 1):
            light -= 0.35
        if not filled(x, y - 1):
            light += 0.2
        if y == 9:
            light -= 0.2
        return light
    if letter == "p":
        return 1.0 - 0.17 * (x - 16) - 0.15 * (y - 6)
    # The fur: lit along the top and shadowed underneath.
    light = 1.0 - 0.25 * (y - 10) - 0.012 * x
    if y == 12 and noise(x, y, 11) > 0.6:
        light -= 0.25
    return light


HAT_PIXELS = lambda: shaded(HAT, {"c": RED, "p": FUR, "b": FUR}, hat_shade)  # noqa: E731

# Two branching antlers that grow from the top of the head, inside the ears, each a mirror of the other. Counted
# with the outline, their middle is column 8.5 and their bottom row 8, which sits on the top of the cat's head.
ANTLERS = """
a..a........a..a
a..a..a..a..a..a
aa.aaa....aaa.aa
.aaa........aaa.
..aa........aa..
..aa........aa..
...aa......aa...
...aa......aa...
"""


def antler_shade(letter, x, y, filled):
    # Each stem and tine is lit on its left side.
    return 0.9 if not filled(x - 1, y) else 0.45 - 0.03 * y


ANTLER_PIXELS = lambda: shaded(ANTLERS, {"a": ANTLER}, antler_shade)  # noqa: E731


# MARK: - Baubles and the star

BAUBLE_RAMPS = {
    "red": [(92, 18, 34), (150, 28, 42), (204, 46, 52), (236, 96, 84), (255, 170, 150)],
    "gold": [(120, 72, 24), (184, 124, 34), (232, 180, 56), (252, 220, 110), (255, 248, 200)],
    "blue": [(24, 40, 110), (40, 80, 170), (70, 130, 226), (130, 186, 250), (210, 236, 255)],
    "purple": [(60, 24, 96), (100, 44, 150), (150, 84, 206), (196, 140, 240), (236, 210, 255)],
    "silver": [(84, 90, 116), (132, 140, 166), (184, 192, 214), (224, 230, 242), (255, 255, 255)],
}
HOOK = (110, 74, 40)

# A glass ball 7 pixels across under a gold cap and a hook. Counted with the outline, the hook's top is the middle of
# the top row, column 4, where the bauble hangs from the tree.
BAUBLE = """
...k...
..ggg..
..bbb..
.bbbbb.
bbbbbbb
bbbbbbb
bbbbbbb
.bbbbb.
..bbb..
"""


def bauble(colour):
    import math

    ramp = BAUBLE_RAMPS[colour]
    light_dir = (-0.5, -0.6, 0.62)
    norm = math.sqrt(sum(c * c for c in light_dir))

    def shade(letter, x, y, filled):
        if letter == "k":
            return 0.5
        if letter == "g":
            return 0.95 - 0.25 * (x - 2)
        # A sphere lit from the upper left, with a bright spot, and a rim of reflected light at the lower right.
        nx, ny = (x + 0.5 - 3.5) / 3.6, (y + 0.5 - 5.5) / 3.6
        nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
        light = (nx * light_dir[0] + ny * light_dir[1] + nz * light_dir[2]) / norm
        light = 0.12 + 0.8 * max(0.0, light)
        if (x, y) in ((2, 4), (2, 3)):
            return 1.0
        edge = not filled(x + 1, y) or not filled(x, y + 1)
        if edge and nx + ny > 0.6:
            light += 0.22
        return light

    return shaded(BAUBLE, {"k": [HOOK] * 2, "g": GOLD, "b": ramp}, shade)


STAR_GOLD = [(150, 92, 24), (214, 152, 40), (246, 200, 70), (255, 232, 140), (255, 252, 220)]


def star():
    """A five-pointed star 13 pixels across, each point bevelled into a lit half and a shadowed half, with a glint."""
    import math

    size, middle, outer, inner = 13, 6, 6.4, 2.7
    corners = []
    for i in range(10):
        angle = -math.pi / 2 + i * math.pi / 5
        radius = outer if i % 2 == 0 else inner
        corners.append((middle + radius * math.cos(angle), middle + 0.5 + radius * math.sin(angle)))

    def inside(px, py):
        crossings = False
        for (ax, ay), (bx, by) in zip(corners, corners[1:] + corners[:1]):
            if (ay > py) != (by > py) and px < ax + (py - ay) * (bx - ax) / (by - ay):
                crossings = not crossings
        return crossings

    rows = []
    for y in range(size):
        rows.append("".join("s" if inside(x + 0.5, y + 0.5) else "." for x in range(size)))
    art = "\n".join(rows)

    def shade(letter, x, y, filled):
        dx, dy = x + 0.5 - middle, y + 0.5 - (middle + 0.5)
        # The nearest point's direction, and which side of that point's ridge this pixel is on.
        angle = math.atan2(dy, dx)
        point = round((angle + math.pi / 2) / (2 * math.pi / 5)) * (2 * math.pi / 5) - math.pi / 2
        side = math.sin(angle - point)
        ridge_faces = math.cos(point + (math.pi / 2 if side > 0 else -math.pi / 2) - (-3 * math.pi / 4))
        light = 0.55 + 0.4 * ridge_faces - 0.04 * math.hypot(dx, dy)
        if (x, y) in ((5, 3), (5, 4), (4, 5)):
            light = 1.0
        return light

    return shaded(art, {"s": STAR_GOLD}, shade)


def sprites():
    drawn = {"timber-tree": tree(), "timber-hat": HAT_PIXELS(), "timber-antlers": ANTLER_PIXELS(), "timber-star": star()}
    for colour in BAUBLE_RAMPS:
        drawn[f"timber-bauble-{colour}"] = bauble(colour)
    return drawn


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    drawn = sprites()
    for name, pixels in drawn.items():
        (out / f"{name}.png").write_bytes(png_bytes(pixels))
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_bytes(png_bytes(sheet(list(drawn.values()), scale=8, gap=4)))


if __name__ == "__main__":
    main()
