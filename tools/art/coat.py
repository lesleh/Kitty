"""Coats: recolouring the ginger fur into other patterns, one body part and patch at a time.

The poses draw ginger fur ("H", "O" and "M", light to dark). A coat maps those letters to other
colours. Patches are ellipses tied to a body part, so they stay in place as the cat moves.
"""

COATS = ["ginger", "calico", "black"]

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


def patch(part, cx, cy, rx, ry, colours):
    """An elliptical patch on one body part. part=None matches any part."""
    return (part, cx, cy, rx, ry, colours)


def whole(part, colours):
    return patch(part, 0, 0, 999, 999, colours)


def repaint(g, parts, colours):
    """Swaps letters on every pixel of the pet, whatever its colour: for coats that change more than the fur."""
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if parts[y][x] and ch in colours:
                g[y][x] = colours[ch]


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
