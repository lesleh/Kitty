"""The cat curled up asleep in a ring, facing left with its chin on its tail, in two breathing frames."""
from cat import coat as coats
from cat.sitting import inner_ears
from pixels import ground_shadow
from shapes import Canvas

CLOSED_EYES = [(6, 22), (9, 22), (7, 23), (8, 23), (13, 22), (16, 22), (14, 23), (15, 23)]
MUZZLE = {
    (10, 24): "P", (11, 24): "P",
    (8, 25): "C", (9, 25): "C", (10, 25): "p", (11, 25): "p", (12, 25): "C", (13, 25): "C",
    (9, 26): "C", (10, 26): "c", (11, 26): "c", (12, 26): "C",
}
# Stripes across the back and the haunch, drawn one row higher on the out-breath.
BACK_STRIPES = [(19, 18), (20, 18), (23, 17), (24, 17), (27, 19), (27, 20)]
TAIL_RINGS = [9, 10, 16, 17, 23, 24]
EARS = [[(4.2, 21.2), (4.0, 13.8), (9.6, 17.6)], [(12.6, 17.0), (17.6, 13.6), (18.6, 20.2)]]
TAIL = [(29.6, 24.0), (29.0, 28.4), (21, 29.6), (12, 29.6), (5.0, 28.8), (2.6, 26.2)]
TAIL_RADII = [1.7, 1.9, 2.0, 2.0, 1.8, 1.5]

# Ginger and white: a white muzzle and chin, and a white tip to the tail by the nose.
GINGER_PATCHES = [
    coats.patch("head", 11, 26.2, 4.2, 2.4, coats.WHITE),
    coats.patch("tail", 3.5, 26.5, 2.2, 2.2, coats.WHITE),
]

CALICO_PATCHES = [
    coats.patch("head", 6.5, 17, 4.5, 4.5, coats.ORANGE),
    coats.patch("head", 16, 17, 4.0, 4.0, coats.BLACK),
    coats.patch("body", 21, 19, 6.0, 3.5, coats.BLACK),
    coats.whole("haunch", coats.ORANGE),
    coats.whole("tail", coats.BLACK),
]


def moved(patches, head):
    """The patches, with the head's moved by `head`."""
    return [(part, cx + head[0], cy + head[1], *rest) if part == "head" else (part, cx, cy, *rest)
            for part, cx, cy, *rest in patches]


def sleeping(breath, coat="ginger", head=(0, 0)):
    """breath is 0 (in) or 1 (out): the back and haunch rise a pixel on the out-breath. `head` is how far the head
    is from where it rests, in whole pixels."""
    hx, hy = head
    c = Canvas(32, 32)
    c.ellipse("body", 19, 23.6 - breath / 2, 10.8, 6.6 + breath / 2)
    c.ellipse("body", 22, 25.5, 8.5, 4.6)
    c.ellipse("haunch", 24.2, 24.6 - breath / 2, 5.6, 5.0 + breath / 2)
    c.ellipse("paw", 16.4, 28.2, 2.6, 1.6, ramp="cream")
    c.ellipse("head", 11.2 + hx, 22.8 + hy, 8.2, 6.4)
    ears = [coats.ear([(x + hx, y + hy) for x, y in triangle], coat) for triangle in EARS]
    for ear in ears:
        c.poly("head", ear)
    c.capsule("tail", TAIL, coats.tail(TAIL_RADII, coat))
    g = c.render()
    inner_ears(c, g, ears)
    for (x, y), ch in MUZZLE.items():
        g[y + hy][x + hx] = ch
    for x, y in CLOSED_EYES:
        g[y + hy][x + hx] = coats.CLOSED_EYES.get(coat, "X")
    for x, y in BACK_STRIPES:
        if g[y - breath][x] in "HOM":
            g[y - breath][x] = coats.STRIPE
    for x in TAIL_RINGS:
        for y in (28, 29, 30):
            if c.part[y][x] == "tail" and g[y][x] in "HOM":
                g[y][x] = coats.STRIPE
    if coat == "calico":
        coats.recolour(g, c.part, moved(CALICO_PATCHES, head))
    elif coat == "ginger":
        coats.recolour(g, c.part, moved(GINGER_PATCHES, head), base=coats.LIGHT_GINGER)
    elif coat in coats.REPAINTS:
        coats.repaint(g, c.part, coat)
    ground_shadow(g, 2, 31)
    return g


def frames(coat="ginger"):
    return [sleeping(0, coat), sleeping(1, coat)]


def lying_down(coat="ginger"):
    """Curling up: already in a ring, with the head still up."""
    return sleeping(0, coat, head=(2, -4))
