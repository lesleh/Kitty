"""The cat curled up asleep, facing left, in two breathing frames."""
from cat import coat as coats
from cat.sitting import inner_ears
from pixels import ground_shadow
from shapes import Canvas

EARS_INNER = [((4, 19), "P"), ((4, 20), "p"), ((5, 20), "P"), ((12, 19), "P"), ((13, 19), "p"), ((12, 20), "p")]
FACE = {
    # closed eyes
    (5, 24): "X", (6, 25): "X", (7, 25): "X", (8, 24): "X",
    (11, 24): "X", (12, 25): "X", (13, 25): "X", (14, 24): "X",
    # nose and muzzle
    (9, 26): "P", (10, 26): "P", (9, 27): "p",
    (8, 27): "C", (10, 27): "C", (7, 27): "C", (11, 27): "C", (8, 28): "C", (9, 28): "c", (10, 28): "C",
    (7, 28): "c", (11, 28): "c",
}
BACK_STRIPES = [(18, 21), (18, 22), (21, 20), (21, 21), (24, 20), (24, 21), (27, 22), (27, 23)]
TAIL_RINGS = [16, 17, 21, 22, 26, 27]


# Ginger and white: a white muzzle and chin, and a white belly showing along the bottom of the curl.
GINGER_PATCHES = [
    coats.patch("head", 9.5, 28.2, 3.8, 2.2, coats.WHITE),
    coats.patch("body", 19.5, 30.4, 9.0, 1.8, coats.WHITE),
]

CALICO_PATCHES = [
    coats.patch("head", 7, 20.5, 4.0, 3.2, coats.ORANGE),
    coats.patch("head", 13, 20, 2.8, 3.0, coats.BLACK),
    coats.patch("body", 22, 21.5, 5.5, 3.0, coats.BLACK),
    coats.patch("body", 28, 25.5, 3.0, 3.2, coats.ORANGE),
    coats.whole("tail", coats.BLACK),
]


def sleeping(breath, coat="ginger"):
    """breath is 0 (in) or 1 (out): the back rises a little on the out-breath."""
    c = Canvas(32, 32)
    b = breath * 0.6
    c.ellipse("body", 19.5, 26 - b / 2, 9, 4.5 + b / 2)
    c.ellipse("body", 21.5, 25 - b / 2, 6.5, 5 + b / 2)
    c.ellipse("paw", 9.5, 29, 3, 1.6, ramp="cream")
    c.capsule("tail", [(31, 27.5), (27.5, 29.4), (18, 29.6), (12, 29.2)], coats.tail([1.5, 1.8, 1.8, 1.5], coat))
    c.ellipse("head", 9.5, 24.6, 6.6, 5.2)
    ears = [coats.ear([(3.4, 22.2), (3.9, 16.7), (8.7, 20.2)], coat),
            coats.ear([(9.7, 19.7), (13.5, 16.2), (14.8, 21.6)], coat)]
    for ear in ears:
        c.poly("head", ear)
    g = c.render()
    if coats.big_ears(coat):
        inner_ears(c, g, ears)
    for (x, y), ch in (list(FACE.items()) if coats.big_ears(coat) else EARS_INNER + list(FACE.items())):
        g[y][x] = ch
    for x, y in BACK_STRIPES:
        if g[y - breath][x] in "HOM":
            g[y - breath][x] = coats.STRIPE
    for x in TAIL_RINGS:
        for y in (28, 29):
            if g[y][x] in "HOM":
                g[y][x] = coats.STRIPE
    if coat == "calico":
        coats.recolour(g, c.part, CALICO_PATCHES)
    elif coat == "ginger":
        coats.recolour(g, c.part, GINGER_PATCHES, base=coats.LIGHT_GINGER)
    elif coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat)
    ground_shadow(g, 5, 30)
    return g


def frames(coat="ginger"):
    return [sleeping(0, coat), sleeping(1, coat)]
