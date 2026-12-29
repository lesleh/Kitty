"""The app icon: Benjie, mid-hunt, caught with the cursor's arrow in its mouth, as an Icon Composer document.

macOS 26 and later draw it with Liquid Glass. For older versions of macOS, Xcode flattens it into images.
"""
import json

from cat import benjie
from cat.palette import COLOURS
from pixels import blank, outlined, stamp

# The icon is a grid of GRID x GRID pixels on a 1024-point canvas, so each pixel is about 30 points.
GRID = 34
CANVAS = 1024

PALETTE = dict(COLOURS)
PALETTE.update({"!": (214, 222, 236, 255)})  # arrow shade; the arrow itself is white, "W"

# The ginger coat's pale fur swapped for the app's full orange, so the cat stands out at small sizes.
FULL_ORANGE = {"h": "H", "o": "O", "n": "M"}

# The background, top to bottom, in the default and the dark appearance.
BACKGROUND = [(59, 115, 158), (28, 56, 97)]
BACKGROUND_DARK = [(31, 51, 77), (10, 18, 33)]

# Where the sitting cat's sprite goes on the icon's grid. The tail sticks out to the right, so this
# centres the cat's body rather than the whole sprite.
CAT_AT = (1, 1)
# Where the arrow goes on the sitting cat's sprite: its shaft through the mouth, its head past the cheek.
ARROW_AT = (12, 15)


def arrow(head=3, shaft=1, length=7):
    """A chunky arrow pointing right: a triangle head on a short shaft three pixels thick. It is
    symmetric, so it does not copy the system pointer."""
    g = blank(head + 1 + length, head * 2 + 1)
    for y in range(head * 2 + 1):
        for x in range(length):
            if abs(y - head) <= shaft:
                g[y][x] = "W"
        for x in range(head + 1):
            if abs(y - head) <= x:
                g[y][length + head - x] = "W"
    # shade the lower edge, away from the light
    for y in range(len(g)):
        for x in range(len(g[0])):
            if g[y][x] == "W" and (y + 1 == len(g) or g[y + 1][x] == "."):
                g[y][x] = "!"
    return outlined(g)


def layers():
    """The icon's layers as grids, front first: the corners of the mouth, the arrow and the cat."""
    # Only his nose shows above the arrow, so he has no mouth.
    cat = benjie.front({"tail": "up", "ears_back": True}, benjie.HUNTING, benjie.rows("...PP..."))
    cat = [["." if c == "_" else FULL_ORANGE.get(c, c) for c in row] for row in cat]
    cx, cy = CAT_AT
    cat_layer = stamp(blank(GRID, GRID), cat, cx, cy)
    arrow_layer = stamp(blank(GRID, GRID), arrow(), ARROW_AT[0] + cx, ARROW_AT[1] + cy)
    # The corners of the mouth close over the shaft, so it sits in the mouth rather than in front of it.
    lips = blank(GRID, GRID)
    for y in (17, 18, 19):
        lips[y + cy][11 + cx] = "X"
        lips[y + cy][12 + cx] = "C"
    return [("lips", lips), ("arrow", arrow_layer), ("cat", cat_layer)]


def svg(g):
    """A grid as an SVG with square pixels: one path per colour, made of horizontal runs."""
    paths = {}
    for y, row in enumerate(g):
        x = 0
        while x < len(row):
            end = x
            while end < len(row) and row[end] == row[x]:
                end += 1
            if row[x] != ".":
                paths.setdefault(row[x], []).append(f"M{x} {y}h{end - x}v1h{x - end}z")
            x = end
    body = "".join(f'<path fill="#{r:02x}{gr:02x}{b:02x}" d="{"".join(d)}"/>'
                   for c, d in paths.items() for r, gr, b, _ in [PALETTE[c]])
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" '
            f'viewBox="0 0 {GRID} {GRID}" shape-rendering="crispEdges">{body}</svg>\n')


def colour(rgb):
    return "srgb:" + ",".join(f"{v / 255:.5f}" for v in rgb) + ",1.00000"


def icon_document():
    """The files of the Icon Composer document, by path inside it."""
    groups = []
    for name, g in layers():
        groups.append({
            "layers": [{"glass": True, "image-name": f"{name}.svg", "name": name}],
            "name": name.capitalize(),
            # The corners of the mouth sit on the cat's face, so they cast no shadow of their own.
            "shadow": {"kind": "none" if name == "lips" else "neutral", "opacity": 0.5},
            "specular": True,
            "translucency": {"enabled": name == "arrow", "value": 0.25},
        })
    icon = {
        "fill-specializations": [
            {"value": {"linear-gradient": [colour(c) for c in BACKGROUND]}},
            {"appearance": "dark", "value": {"linear-gradient": [colour(c) for c in BACKGROUND_DARK]}},
        ],
        "groups": groups,
        "supported-platforms": {"squares": ["macOS"]},
    }
    files = {"icon.json": (json.dumps(icon, indent=2, sort_keys=True) + "\n").encode()}
    for name, g in layers():
        files[f"Assets/{name}.svg"] = svg(g).encode()
    return files
