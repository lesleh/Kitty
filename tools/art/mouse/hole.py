"""The mouse hole: a dark arch standing on the ground, with a sliver of inner wall to give it depth."""
from pixels import blank

WIDTH, HEIGHT = 12, 11
CENTRE = WIDTH / 2
# (half width, height of the straight sides) for each frame of the hole opening. The last is fully open.
OPENING = [(1.5, 1.0), (3.0, 2.5), (4.5, 4.0), (5.0, 5.0)]


def hole(half, straight):
    """The hole at one size, centred on the bottom of a fixed canvas so every frame lines up."""
    g = blank(WIDTH, HEIGHT)
    top_of_sides = HEIGHT - straight

    def inside(x, y):
        px, py = x + 0.5, y + 0.5
        if not CENTRE - half <= px <= CENTRE + half:
            return False
        return py >= top_of_sides or (px - CENTRE) ** 2 + (py - top_of_sides) ** 2 <= half ** 2

    cells = {(x, y) for y in range(HEIGHT) for x in range(WIDTH) if inside(x, y)}
    for x, y in cells:
        # The inner wall shows down the far (right) side and under the right half of the arch.
        wall = (x + 1, y) not in cells or ((x, y - 1) not in cells and x >= CENTRE - 1)
        g[y][x] = "%" if wall else "#"
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if (x, y) not in cells and any((x + dx, y + dy) in cells for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                g[y][x] = "X"
    return g


def frames():
    return [hole(half, straight) for half, straight in OPENING]
