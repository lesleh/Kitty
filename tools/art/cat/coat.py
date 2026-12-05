"""Coats: recolouring the ginger fur into other patterns, one body part and patch at a time.

The poses draw ginger fur ("H", "O" and "M", light to dark). A coat maps those letters to other
colours. Patches are ellipses tied to a body part, so they stay in place as the cat moves.
"""

COATS = ["ginger", "calico", "black", "brown-tabby", "sphynx"]

# Tabby stripes get their own letter, so a coat can colour them apart from the fur's shadow.
STRIPE = "T"

ORANGE = {}  # ginger fur, unchanged
LIGHT_GINGER = {"H": "h", "O": "o", "M": "n", "T": "n"}  # a paler, softer ginger
WHITE = {"H": "C", "O": "C", "M": "c", "T": "c"}
WHITE_SHADED = {"H": "C", "O": "c", "M": "c", "T": "c"}  # far-side legs, which sit in shadow
BLACK = {"H": "E", "O": "D", "M": "F", "T": "F"}
# A black cat all over: rusty black fur with a cool sheen, ghost stripes a deeper black, and the cream
# muzzle, chest and paws black too.
BLACK_CAT = {"H": "J", "O": "K", "M": "L", "T": "U", "S": "L", "C": "K", "c": "L"}
# A brown tabby all over: tawny fur with bold near-black stripes, and a buff muzzle, chest and paws.
BROWN_TABBY = {"H": "A", "O": "B", "M": "N", "T": "Y", "S": "V", "C": "a", "c": "b"}
# A hairless Sphynx: pink skin, with wrinkles where the other coats have stripes, and a pale muzzle.
SPHYNX = {"H": "j", "O": "s", "M": "d", "T": "u", "S": "v", "C": "l", "c": "j"}
# Coats that repaint the whole pet, muzzle included, rather than recolouring patches of fur.
REPAINTS = {"black": BLACK_CAT, "brown-tabby": BROWN_TABBY, "sphynx": SPHYNX}
# Each coat's iris colours, in place of the green the poses draw ("G", and "g" in shadow).
EYES = {
    "ginger": {},  # green
    "calico": {"G": "I", "g": "i"},  # amber
    "black": {"G": "Q", "g": "q"},  # yellow-gold
    "brown-tabby": {"G": "e", "g": "f"},  # hazel
    "sphynx": {"G": "t", "g": "y"},  # aqua
}
# Closed eyes drawn in a coat's own colour, where the outline colour would vanish into the fur.
CLOSED_EYES = {"black": "J"}
# Coats with a cat of a different shape: how much bigger the ears are, and how thick the tail is.
SHAPES = {"sphynx": {"ears": 1.25, "tail": 0.65}}


def ear(triangle, coat):
    """An ear triangle for one coat, its tip in the middle. Bigger ears grow out from the middle of their
    base, but the tip stays inside the frame."""
    grow = SHAPES.get(coat, {}).get("ears", 1)
    (ax, ay), (_, top), (cx, cy) = triangle
    mx, my = (ax + cx) / 2, (ay + cy) / 2
    near, (tx, ty), far = [(mx + (x - mx) * grow, my + (y - my) * grow) for x, y in triangle]
    return [near, (tx, max(ty, min(top, 0.6))), far]


def big_ears(coat):
    """Whether a coat's ears are too big for the hand-placed pink inside the usual ears."""
    return SHAPES.get(coat, {}).get("ears", 1) != 1


def tail(radii, coat):
    """A tail's radii for one coat."""
    thick = SHAPES.get(coat, {}).get("tail", 1)
    return [r * thick for r in radii]


def eye_colours(g, coat):
    """Recolours the irises in a grid for one coat, in place, and returns the grid."""
    colours = EYES.get(coat, {})
    for row in g:
        for x, ch in enumerate(row):
            row[x] = colours.get(ch, ch)
    return g


def patch(part, cx, cy, rx, ry, colours):
    """An elliptical patch on one body part. part=None matches any part."""
    return (part, cx, cy, rx, ry, colours)


def whole(part, colours):
    return patch(part, 0, 0, 999, 999, colours)


def tabby_stripes(part, x, y, front):
    """Bold tabby stripes: bars down the body (across the flanks from the front), and rings round the tail and legs."""
    if part in ("body", "haunch"):
        return y % 3 == 0 if front else (x + y // 3) % 4 == 0
    if part == "tail":
        return (x + y) % 3 == 0
    # The right legs' bars sit a row lower, so the bars on side-by-side legs do not join up.
    return part in LEGS and (y + (part in RIGHT_LEGS)) % 3 == 0


LEGS = {"legL", "legR", "legBL", "legBR", "swatleg", "nearfront", "nearback", "farfront", "farback"}
RIGHT_LEGS = {"legR", "legBR", "nearback", "farback"}
# Coats with more stripes than the poses draw, as a test of body part and position.
STRIPES = {"brown-tabby": tabby_stripes}


def repaint(g, parts, coat, front=False):
    """Repaints every pixel of the pet for one of the REPAINTS coats, whatever its colour, adding any STRIPES.
    `front` is for poses that face the viewer."""
    stripes = STRIPES.get(coat)
    colours = REPAINTS[coat]
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if not parts[y][x]:
                continue
            if stripes and ch in "HOM" and stripes(parts[y][x], x, y, front):
                ch = STRIPE
            g[y][x] = colours.get(ch, ch)


def recolour(g, parts, patches, base=WHITE):
    """Recolours fur pixels: the first patch containing a pixel wins, and any other fur gets `base`."""
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch not in "HOM" + STRIPE:
                continue
            colours = base
            for part, cx, cy, rx, ry, patch_colours in patches:
                if (part is None or part == parts[y][x]) and ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                    colours = patch_colours
                    break
            g[y][x] = colours.get(ch, ch)
