"""A ball of yarn, with frames for rolling: the wraps of thread shift a pixel each frame."""
from pixels import grid

# The ball's outline. Each "." inside it is filled with yarn.
SHAPE = grid("""
...XXXX...
.XX....XX.
.X......X.
X........X
X........X
X........X
X........X
.X......X.
.XX....XX.
...XXXX...
""")
# Frames in one turn of the wraps. The app steps through them as the ball rolls.
FRAMES = 4


def inside(x, y):
    """Whether pixel (x, y) is yarn: a "." with outline somewhere to its left and right."""
    row = SHAPE[y]
    return row[x] == "." and "X" in row[:x] and "X" in row[x + 1:]


def frame(step):
    """The ball rolled `step` pixels: lit from the top-left, wrapped in threads 2 ways."""
    g = [row[:] for row in SHAPE]
    for y, row in enumerate(g):
        for x in range(len(row)):
            if not inside(x, y):
                continue
            light = x + y
            colour = "L" if light <= 5 else "Y" if light <= 11 else "D"
            # One set of wraps crosses the top-right of the ball, the other the rest.
            band = (x + y + step) if x - y >= 3 else (x - y + step + 8)
            if band % FRAMES == 0:
                colour = "T"
            g[y][x] = colour
    g[2][3] = "W"
    return g


def frames():
    return [frame(step) for step in range(FRAMES)]
